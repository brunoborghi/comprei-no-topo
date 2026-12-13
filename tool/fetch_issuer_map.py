#!/usr/bin/env python3
"""Gera assets/issuer_map.json.

Casa o catálogo público de companhias listadas da B3 com o cadastro de
companhias abertas da CVM. O arquivo não leva quantidade, preço nem meta.
Os tickers padrão são as ações BR do snapshot demo, só para saber quais
raízes resolver — o mapa em si é dado público de emissor.
"""

from __future__ import annotations

import argparse
import base64
import csv
import json
import re
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT / "assets" / "initial_snapshot.json"
OUT = ROOT / "assets" / "issuer_map.json"
CVM_URL = "https://dados.cvm.gov.br/dados/CIA_ABERTA/CAD/DADOS/cad_cia_aberta.csv"
B3 = "https://sistemaswebb3-listados.b3.com.br/listedCompaniesProxy/CompanyCall/GetInitialCompanies"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131 Safari/537.36"
GENERIC = {
    "BRASIL",
    "BANCO",
    "CIA",
    "S.A.",
    "SA",
    "S/A",
}


def digits(value: object) -> str:
    return re.sub(r"\D", "", str(value or ""))


def pad_cnpj(value: object) -> str:
    raw = digits(value)
    return raw.zfill(14) if raw else ""


def ticker_root(ticker: str) -> str:
    return re.sub(r"\d+$", "", ticker.strip().upper())


def get_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "*/*"})
    with urllib.request.urlopen(req, timeout=60) as response:
        return response.read()


def b3_search(company: str) -> list[dict]:
    payload = json.dumps(
        {"language": "pt-br", "pageNumber": 1, "pageSize": 20, "company": company},
        separators=(",", ":"),
    ).encode()
    token = base64.b64encode(payload).decode()
    body = get_bytes(f"{B3}/{token}")
    data = json.loads(body.decode())
    results = data.get("results") or []
    return [r for r in results if isinstance(r, dict)]


def resolve_b3(ticker: str) -> dict:
    root = ticker_root(ticker)
    for query in (ticker, root):
        results = b3_search(query)
        hits = [row for row in results if str(row.get("issuingCompany") or "") == root]
        if len(hits) == 1:
            return hits[0]
        if len(results) == 1 and str(results[0].get("issuingCompany") or "") == root:
            return results[0]
        time.sleep(0.15)
    raise SystemExit(f"B3 não devolveu um emissor único para {ticker} (raiz {root}).")


def load_cvm(path: Path) -> dict[str, dict[str, str]]:
    by_cnpj: dict[str, dict[str, str]] = {}
    with path.open(encoding="latin-1", newline="") as handle:
        reader = csv.DictReader(handle, delimiter=";")
        for rec in reader:
            cnpj = pad_cnpj(rec.get("CNPJ_CIA"))
            if not cnpj:
                continue
            sit = (rec.get("SIT") or "").upper()
            prev = by_cnpj.get(cnpj)
            if prev is None or ("ATIVO" in sit and "ATIVO" not in (prev.get("SIT") or "").upper()):
                by_cnpj[cnpj] = rec
    return by_cnpj


_PARTICLES = {"DE", "DO", "DA", "DOS", "DAS", "E"}


def prettify(name: str) -> str:
    name = " ".join(name.split())
    if not name or not name.isupper():
        return name
    parts = []
    for index, word in enumerate(name.split()):
        if index > 0 and word in _PARTICLES:
            parts.append(word.lower())
        elif word.isalpha() and len(word) <= 3:
            parts.append(word)
        else:
            parts.append(word.capitalize())
    return " ".join(parts)


def strip_legal(name: str) -> str:
    text = " ".join((name or "").split())
    changed = True
    while changed and text:
        changed = False
        upper = text.upper()
        for suffix in (
            " S.A.",
            " S/A",
            " SA",
            " PARTICIPAÇÕES",
            " PARTICIPACOES",
            " - EM RECUPERACAO JUDICIAL",
            " - EM RECUPERAÇÃO JUDICIAL",
        ):
            if upper.endswith(suffix):
                text = text[: -len(suffix)].strip(" -")
                changed = True
                break
    return text.strip(" -")


def shorten(text: str) -> str:
    words = text.split()
    if not words:
        return text
    if words[0].upper() == "BANCO":
        return " ".join(words[:3])
    if len(text) > 12:
        if len(words[0]) < 4 and len(words) > 1:
            return " ".join(words[:2])
        return words[0]
    return text


def short_name(trading: str, comercial: str, social: str) -> str:
    trade = (trading or "").strip()
    smashed = " " not in trade and len(trade) > 8
    candidates = (comercial, social, trading) if smashed else (comercial, trading, social)
    for candidate in candidates:
        text = shorten(strip_legal(candidate or ""))
        token = re.sub(r"[^0-9A-Za-zÀ-ÿ]", "", text).upper()
        if text and token not in GENERIC and len(token) >= 2:
            pretty = prettify(text)
            if pretty.upper() in GENERIC or pretty.upper() == "BRASIL":
                continue
            return pretty
    if "BANCO DO BRASIL" in (social or "").upper():
        return "Banco do Brasil"
    return prettify(strip_legal(trading or social))


def demo_equity_tickers() -> list[str]:
    snap = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    tickers = []
    for position in snap.get("positions") or []:
        if position.get("assetClass") == "acoes_br":
            ticker = str(position.get("ticker") or "").strip().upper()
            if ticker and ticker not in tickers:
                tickers.append(ticker)
    return tickers


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ticker", action="append", dest="tickers", help="Ticker extra, repetível.")
    args = parser.parse_args()
    tickers = demo_equity_tickers()
    for extra in args.tickers or []:
        ticker = extra.strip().upper()
        if ticker and ticker not in tickers:
            tickers.append(ticker)
    if not tickers:
        raise SystemExit("Nenhuma ação BR para resolver.")

    cvm_path = Path("/tmp/cad_cia_aberta.csv")
    if not cvm_path.exists() or cvm_path.stat().st_size < 1000:
        cvm_path.write_bytes(get_bytes(CVM_URL))
    cvm = load_cvm(cvm_path)

    issuers = []
    for ticker in tickers:
        row = resolve_b3(ticker)
        cnpj = pad_cnpj(row.get("cnpj"))
        cad = cvm.get(cnpj)
        if cad is None:
            raise SystemExit(f"CNPJ {cnpj} de {ticker} não está no cadastro CVM.")
        cvm_code = str(cad.get("CD_CVM") or row.get("codeCVM") or "").strip()
        b3_code = str(row.get("codeCVM") or "").strip()
        if b3_code and cvm_code and b3_code != cvm_code:
            raise SystemExit(f"{ticker}: CVM {cvm_code} não bate com a B3 {b3_code}.")
        issuers.append(
            {
                "ticker": ticker,
                "root": ticker_root(ticker),
                "cnpj": cnpj,
                "cvmCode": cvm_code,
                "shortName": short_name(
                    str(row.get("tradingName") or ""),
                    str(cad.get("DENOM_COMERC") or ""),
                    str(cad.get("DENOM_SOCIAL") or ""),
                ),
            }
        )
        time.sleep(0.15)

    payload = {
        "note": "Mapa público de emissores. Sem quantidade, preço ou meta.",
        "sources": ["cad_cia_aberta.csv", "b3-listed-companies"],
        "issuers": issuers,
    }
    OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(issuers)} emissores em {OUT}")
    for item in issuers:
        print(f"{item['ticker']:8} {item['root']:6} {item['cnpj']} {item['cvmCode']:>6} {item['shortName']}")


if __name__ == "__main__":
    main()
