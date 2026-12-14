#!/usr/bin/env python3
"""Tenta estender assets/issuer_map.json com FIIs listados.

O catálogo de companhias da B3 que o mapa de ações usa não devolve ticker
de FII. O cadastro da CVM não tem coluna de ticker. Nome parecido não escolhe
CNPJ. Este script não grava um palpite: se não houver um casamento único de
ticker, o mapa fica como está e o app menciona o ticker no status.
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAP = ROOT / "assets" / "issuer_map.json"
SNAPSHOT = ROOT / "assets" / "initial_snapshot.json"


def main() -> None:
    snapshot = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    tickers = sorted(
        {
            row["ticker"]
            for row in snapshot["positions"]
            if row.get("assetClass") == "fiis"
        }
    )
    current = json.loads(MAP.read_text(encoding="utf-8"))
    known = {row["ticker"] for row in current.get("issuers", [])}
    missing = [ticker for ticker in tickers if ticker not in known]
    print(
        "FIIs da demo sem CNPJ no mapa:",
        ", ".join(missing) if missing else "nenhum",
    )
    print(
        "Sem fonte pública que una ticker e CNPJ de forma única neste ambiente. "
        "O mapa não foi alterado. O app cita esses tickers no status."
    )


if __name__ == "__main__":
    main()
