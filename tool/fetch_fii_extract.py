#!/usr/bin/env python3
"""Gera o extrato público de documentos de FII.

Lê o CSV de eventuais, o ZIP mensal e o ZIP trimestral da CVM e grava um
módulo JS que o Worker serve em GET /v1/fii-extract. Não leva quantidade,
preço nem a carteira. Linhas reais não entram no Git: o workflow gera o
arquivo na hora do deploy.

Uso local com arquivos já baixados:

  python3 tool/fetch_fii_extract.py --year 2026 \\
      --eventual /tmp/eventual_fi_2026.csv \\
      --mensal /tmp/inf_mensal_fii_2026.zip \\
      --trimestral /tmp/inf_trimestral_fii_2026.zip \\
      --out worker/src/fii-extract.js
"""

from __future__ import annotations

import argparse
import csv
import io
import json
import zipfile
from pathlib import Path
from urllib.request import Request, urlopen

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131 Safari/537.36"
KEEP = {"FATO RELEV", "RELAT GERENCIAL", "AGO", "EDITAL AGO"}


def digits(value: object) -> str:
    return "".join(ch for ch in str(value or "") if ch.isdigit())


def cnpj(value: object) -> str:
    raw = digits(value)
    return raw.zfill(14) if raw else ""


def number(value: object):
    text = str(value or "").strip()
    if not text or text in {"-", "—"}:
        return None
    if "," in text and "." in text:
        text = text.replace(".", "").replace(",", ".")
    elif "," in text:
        text = text.replace(",", ".")
    try:
        return float(text)
    except ValueError:
        return None


def quarter_key(iso: str):
    if len(iso) < 7:
        return None
    year = int(iso[0:4])
    month = int(iso[5:7])
    return year * 10 + ((month - 1) // 3) + 1


def quarter_label(iso: str) -> str:
    key = quarter_key(iso)
    if key is None:
        return ""
    return f"{key % 10}º trimestre/{key // 10}"


def read_csv_bytes(payload: bytes) -> list[dict]:
    text = payload.decode("latin-1")
    return list(csv.DictReader(io.StringIO(text), delimiter=";"))


def zip_csv(blob: bytes, needle: str) -> list[dict]:
    with zipfile.ZipFile(io.BytesIO(blob)) as archive:
        for name in archive.namelist():
            if needle in name.lower() and name.lower().endswith(".csv"):
                return read_csv_bytes(archive.read(name))
    return []


def download(url: str) -> bytes:
    request = Request(url, headers={"User-Agent": UA, "Accept": "*/*"})
    with urlopen(request, timeout=120) as response:
        return response.read()


def build_extract(eventual_rows, mensal_rows, resultado_rows, imovel_rows, year: int, trimestral: bool) -> dict:
    documents = []
    for row in eventual_rows:
        if str(row.get("TP_FUNDO_CLASSE") or "").strip().upper() != "FII":
            continue
        kind = str(row.get("TP_DOC") or "").strip().upper()
        if kind not in KEEP:
            continue
        documents.append(
            {
                "cnpj": cnpj(row.get("CNPJ_FUNDO_CLASSE")),
                "tpDoc": kind,
                "dtComptc": str(row.get("DT_COMPTC") or "")[:10],
                "dtReceb": str(row.get("DT_RECEB") or "")[:10],
                "link": str(row.get("LINK_ARQ") or ""),
                "denom": str(row.get("DENOM_SOCIAL") or ""),
            }
        )
    resultado = {}
    for row in resultado_rows:
        key = f"{cnpj(row.get('CNPJ_Fundo_Classe'))}|{quarter_key(str(row.get('Data_Referencia') or '')[:10])}"
        resultado[key] = (
            number(row.get("Resultado_Trimestral_Liquido_Financeiro")),
            quarter_label(str(row.get("Data_Referencia") or "")[:10]),
        )
    vacancia = {}
    imoveis = set()
    for row in imovel_rows:
        ident = f"{cnpj(row.get('CNPJ_Fundo_Classe'))}|{quarter_key(str(row.get('Data_Referencia') or '')[:10])}"
        imoveis.add(ident)
        value = number(row.get("Percentual_Vacancia"))
        if value is not None:
            vacancia.setdefault(ident, []).append(value)
    best = {}
    for row in mensal_rows:
        fund = cnpj(row.get("CNPJ_Fundo_Classe"))
        competencia = str(row.get("Data_Referencia") or "")[:10]
        if not fund or len(competencia) < 10:
            continue
        versao = int(str(row.get("Versao") or "0").split(".")[0] or 0)
        slot = f"{fund}|{competencia}"
        if slot in best and versao < best[slot]["versao"]:
            continue
        qk = quarter_key(competencia)
        result = resultado.get(f"{fund}|{qk}")
        vac_key = f"{fund}|{qk}"
        samples = vacancia.get(vac_key, [])
        if not trimestral:
            estado, media = "traco", None
        elif vac_key not in imoveis:
            estado, media = "nao_aplica", None
        elif not samples:
            estado, media = "traco", None
        else:
            estado, media = "numero", sum(samples) / len(samples)
        best[slot] = {
            "cnpj": fund,
            "competencia": competencia,
            "versao": versao,
            "patrimonioLiquido": number(row.get("Patrimonio_Liquido")),
            "resultado": result[0] if trimestral and result else None,
            "resultadoRotulo": result[1] if trimestral and result else "",
            "vacancia": media,
            "vacanciaEstado": estado,
        }
    return {
        "version": 1,
        "year": year,
        "trimestralIncluido": trimestral,
        "documents": documents,
        "informes": list(best.values()),
    }


def write_js(payload: dict, out: Path) -> None:
    body = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    out.write_text(
        "// Extrato público gerado por tool/fetch_fii_extract.py. Sem carteira.\n"
        f"export const bundledExtract = {body};\n",
        encoding="utf-8",
    )


def self_test() -> None:
    eventual = [
        {
            "TP_FUNDO_CLASSE": "FII",
            "CNPJ_FUNDO_CLASSE": "00.000.000/0001-91",
            "TP_DOC": "REGUL FDO",
            "DT_COMPTC": "2026-01-01",
            "DT_RECEB": "2026-01-02",
            "LINK_ARQ": "https://fnet.example/r",
            "DENOM_SOCIAL": "IGNORAR",
        },
        {
            "TP_FUNDO_CLASSE": "FII",
            "CNPJ_FUNDO_CLASSE": "00.000.000/0001-91",
            "TP_DOC": "FATO RELEV",
            "DT_COMPTC": "2026-02-01",
            "DT_RECEB": "2026-02-02",
            "LINK_ARQ": "https://fnet.example/f",
            "DENOM_SOCIAL": "FUNDO",
        },
    ]
    payload = build_extract(eventual, [], [], [], 2026, False)
    kinds = {row["tpDoc"] for row in payload["documents"]}
    assert kinds == {"FATO RELEV"}, kinds
    assert payload["documents"][0]["cnpj"] == "00000000000191"
    print("self-test ok")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--year", type=int, default=2026)
    parser.add_argument("--eventual")
    parser.add_argument("--mensal")
    parser.add_argument("--trimestral")
    parser.add_argument("--out", default="worker/src/fii-extract.js")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--download", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    year = args.year
    if args.download:
        eventual_blob = download(
            f"https://dados.cvm.gov.br/dados/FI/DOC/EVENTUAL/DADOS/eventual_fi_{year}.csv"
        )
        mensal_blob = download(
            f"https://dados.cvm.gov.br/dados/FII/DOC/INF_MENSAL/DADOS/inf_mensal_fii_{year}.zip"
        )
        trimestral_blob = download(
            f"https://dados.cvm.gov.br/dados/FII/DOC/INF_TRIMESTRAL/DADOS/inf_trimestral_fii_{year}.zip"
        )
    else:
        if not args.eventual or not args.mensal:
            raise SystemExit("Informe --eventual e --mensal, ou --download.")
        eventual_blob = Path(args.eventual).read_bytes()
        mensal_blob = Path(args.mensal).read_bytes()
        trimestral_blob = Path(args.trimestral).read_bytes() if args.trimestral else b""
    eventual_rows = read_csv_bytes(eventual_blob)
    mensal_rows = zip_csv(mensal_blob, "complemento")
    resultado_rows = zip_csv(trimestral_blob, "resultado") if trimestral_blob else []
    imovel_rows = zip_csv(trimestral_blob, "imovel") if trimestral_blob else []
    payload = build_extract(
        eventual_rows,
        mensal_rows,
        resultado_rows,
        imovel_rows,
        year,
        bool(trimestral_blob),
    )
    write_js(payload, Path(args.out))
    print(
        f"documentos {len(payload['documents'])} informes {len(payload['informes'])}"
    )


if __name__ == "__main__":
    main()
