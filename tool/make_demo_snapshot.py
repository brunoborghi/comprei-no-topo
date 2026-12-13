#!/usr/bin/env python3
"""Write assets/initial_snapshot.json — a fictional demo portfolio.

Every figure here is invented. Do not replace this file with a real
Investidor 10 / Status Invest / broker export. Real snapshots stay on the
device and are loaded at runtime from Config.
"""
import json
import os
from datetime import date

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "initial_snapshot.json")
FX = 5.45

# (ticker, name, class, qty, avg, px, note, currency, indexer, institution, premium, day)
QUOTED = [
    ("PETR4", "Petrobras PN", "acoes_br", 480, 32.10, 38.42, 9, "BRL", None, None, 6.0, 0.84),
    ("VALE3", "Vale ON", "acoes_br", 260, 61.40, 67.85, 8, "BRL", None, None, 5.5, -0.42),
    ("ITSA4", "Itaúsa PN", "acoes_br", 1900, 9.35, 11.08, 9, "BRL", None, None, 7.0, 0.31),
    ("BBAS3", "Banco do Brasil ON", "acoes_br", 650, 23.70, 28.15, 8, "BRL", None, None, 8.0, 0.56),
    ("BBSE3", "BB Seguridade ON", "acoes_br", 380, 33.80, 36.95, 8, "BRL", None, None, 6.5, 0.18),
    ("B3SA3", "B3 ON", "acoes_br", 850, 11.20, 13.15, 8, "BRL", None, None, 4.0, -0.22),
    ("KLBN4", "Klabin PN", "acoes_br", 1400, 4.15, 4.86, 7, "BRL", None, None, 5.0, 0.12),
    ("KLBN11", "Klabin UNT", "acoes_br", 420, 21.40, 23.70, 7, "BRL", None, None, 5.0, 0.27),
    ("UNIP6", "Unipar PNB", "acoes_br", 160, 76.20, 84.50, 7, "BRL", None, None, 3.5, -0.63),
    ("VAMO3", "Vamos ON", "acoes_br", 1000, 7.05, 8.12, 7, "BRL", None, None, 2.0, 1.05),
    ("AURE3", "Auren ON", "acoes_br", 750, 10.90, 12.35, 7, "BRL", None, None, 3.0, 0.44),
    ("HGRU11", "CSHG Renda Urbana", "fiis", 110, 118.40, 127.90, 9, "BRL", None, None, 14.0, 0.22),
    ("BTLG11", "BTG Pactual Logística", "fiis", 100, 98.20, 104.60, 8, "BRL", None, None, 13.0, -0.15),
    ("XPLG11", "XP Log", "fiis", 120, 99.50, 106.30, 8, "BRL", None, None, 13.5, 0.38),
    ("VISC11", "Vinci Shopping Centers", "fiis", 75, 108.00, 115.40, 8, "BRL", None, None, 12.0, 0.11),
    ("MCCI11", "Mauá Capital Recebíveis", "fiis", 90, 88.70, 94.20, 8, "BRL", None, None, 15.0, 0.06),
    ("RECR11", "REC Recebíveis Imobiliários", "fiis", 85, 93.40, 99.80, 7, "BRL", None, None, 14.5, -0.28),
    ("GARE11", "Guardian Real Estate", "fiis", 420, 9.10, 9.85, 7, "BRL", None, None, 12.5, 0.19),
    ("TRXF11", "TRX Real Estate", "fiis", 65, 101.20, 107.40, 7, "BRL", None, None, 13.0, 0.33),
    ("VGIP11", "Valora RE III", "fiis", 70, 94.80, 98.60, 7, "BRL", None, None, 13.5, -0.09),
    ("PMLL11", "FII PMLL11", "fiis", 55, 91.50, 96.40, 7, "BRL", None, None, 12.0, 0.14),
    ("GOOG", "Alphabet Class C", "stocks_eua", 7, 162.00, 186.40, 9, "USD", None, None, 1.0, 0.72),
    ("NVDA", "NVIDIA", "stocks_eua", 11, 108.00, 142.50, 9, "USD", None, None, 0.5, 1.46),
    ("META", "Meta Platforms", "stocks_eua", 5, 510.00, 628.00, 8, "USD", None, None, 0.8, -0.54),
    ("BRK-B", "Berkshire Hathaway B", "stocks_eua", 4, 445.00, 512.00, 9, "USD", None, None, 0.4, 0.21),
    ("CROX", "Crocs", "stocks_eua", 18, 102.00, 118.40, 6, "USD", None, None, 1.2, -1.12),
    ("AMR", "Alpha Metallurgical", "stocks_eua", 6, 225.00, 261.00, 6, "USD", None, None, 2.0, 0.88),
    ("VNOM", "Viper Energy", "stocks_eua", 30, 44.50, 53.20, 7, "USD", None, None, 3.5, 0.41),
    ("PAM", "Pampa Energía", "stocks_eua", 25, 68.00, 74.50, 6, "USD", None, None, 2.5, -0.17),
    ("SIRI", "Sirius XM", "stocks_eua", 40, 22.40, 24.80, 6, "USD", None, None, 1.5, 0.09),
    ("TESOURO-SELIC-2029", "Tesouro Selic 2029", "tesouro", 2.15, 14820.00, 16480.00, 9, "BRL", "Selic", "Tesouro Nacional", 1.5, 0.02),
    ("TESOURO-IPCA-2035", "Tesouro IPCA+ 2035", "tesouro", 7.40, 3620.00, 4185.00, 8, "BRL", "IPCA+", "Tesouro Nacional", 2.5, -0.08),
    ("BTC", "Bitcoin", "cripto", 0.0215, 412000.00, 538000.00, 7, "BRL", None, None, 0.0, 1.85),
    ("ROXO34", "Nu Holdings BDR", "bdrs", 220, 11.40, 13.25, 8, "BRL", None, None, 1.5, 0.63),
]

BALANCED = [
    # ticker, name, class, balance, note, variation%, indexer, institution
    ("RDB-NU-2027", "RDB Nubank 110% CDI", "renda_fixa", 34500.00, 9, 12.80, "110% CDI", "Nubank"),
    ("RDB-NU-2029", "RDB Nubank 105% CDI", "renda_fixa", 19800.00, 8, 11.40, "105% CDI", "Nubank"),
    ("PREV-ICATU-MOD", "Previdência Icatu Moderado", "previdencia", 46200.00, 8, 9.60, "IPCA+4,5% a.a.", "Icatu"),
]

# Tickers the demo rebalance should flag as "buy" (ideal above current weight).
BOOST = {
    "PETR4": 1.45,
    "ITSA4": 1.25,
    "HGRU11": 1.50,
    "XPLG11": 1.30,
    "NVDA": 1.55,
    "TESOURO-SELIC-2029": 1.35,
    "BTC": 1.40,
    "BBAS3": 1.15,
}

CLASS_TARGETS = [
    ("fiis", 24, "FIIs"),
    ("acoes_br", 32, "Ações BR"),
    ("renda_fixa", 12, "Renda Fixa"),
    ("previdencia", 8, "Previdência"),
    ("stocks_eua", 14, "Stocks EUA"),
    ("tesouro", 6, "Tesouro Direto"),
    ("bdrs", 2, "BDRs"),
    ("cripto", 2, "Cripto"),
]

SRC_LABEL = {
    "acoes_br": "Ações",
    "fiis": "FIIs",
    "stocks_eua": "Stocks",
    "renda_fixa": "Renda Fixa",
    "previdencia": "Outros",
    "tesouro": "Tesouro Direto",
    "bdrs": "BDRs",
    "cripto": "Criptomoedas",
}

FII_PAYERS = [
    "HGRU11", "BTLG11", "XPLG11", "VISC11", "MCCI11",
    "RECR11", "GARE11", "TRXF11", "VGIP11", "PMLL11",
]
STOCK_PAYERS = [
    ("PETR4", "dividendo", "Dividendo", 1.0),
    ("VALE3", "dividendo", "Dividendo", 1.0),
    ("ITSA4", "jcp", "JCP", 0.85),
    ("BBAS3", "jcp", "JCP", 0.85),
    ("BBSE3", "dividendo", "Dividendo", 1.0),
    ("KLBN11", "dividendo", "Dividendo", 1.0),
]


def money(v):
    return round(float(v) + 0.0, 2)


def brl_value(p):
    if "balance" in p:
        return p["balance"]
    native = p["quantity"] * p["currentPrice"]
    return native * FX if p["currency"] == "USD" else native


def cost_brl(p):
    if "balance" in p:
        vp = p["variationPercent"]
        return p["balance"] / (1 + vp / 100)
    native = p["quantity"] * p["averagePrice"]
    return native * FX if p["currency"] == "USD" else native


def build_positions():
    rows = []
    for t, name, cls, qty, avg, px, note, cur, indexer, inst, premium, day in QUOTED:
        var = (px / avg - 1) * 100
        row = {
            "ticker": t,
            "name": name,
            "assetClass": cls,
            "currency": cur,
            "quantity": qty,
            "averagePrice": money(avg),
            "currentPrice": money(px),
            "refPrice": money(px),
            "marketValue": money(qty * px),
            "note": note,
            "idealPercent": 0,
            "variationPercent": round(var, 2),
            "returnPercent": round(var + premium, 2),
            "dayChangePct": day,
        }
        if indexer:
            row["indexer"] = indexer
        if inst:
            row["institution"] = inst
        rows.append(row)
    for t, name, cls, bal, note, var, indexer, inst in BALANCED:
        rows.append({
            "ticker": t,
            "name": name,
            "assetClass": cls,
            "currency": "BRL",
            "balance": money(bal),
            "note": note,
            "idealPercent": 0,
            "variationPercent": var,
            "returnPercent": var,
            "indexer": indexer,
            "institution": inst,
        })
    return rows


def assign_ideals(rows):
    total = sum(brl_value(p) for p in rows)
    raw = []
    for p in rows:
        w = brl_value(p) / total * 100
        raw.append(w * BOOST.get(p["ticker"], 0.92))
    scale = 100 / sum(raw)
    ideals = [round(x * scale, 2) for x in raw]
    ideals[-1] = round(ideals[-1] + (100 - sum(ideals)), 2)
    for p, ideal in zip(rows, ideals):
        p["idealPercent"] = ideal


def class_sources(rows):
    total_by = {}
    cost_by = {}
    ret_by = {}
    for p in rows:
        c = p["assetClass"]
        v = brl_value(p)
        cost = cost_brl(p)
        total_by[c] = total_by.get(c, 0) + v
        cost_by[c] = cost_by.get(c, 0) + cost
        ret_by[c] = ret_by.get(c, 0) + cost * p["returnPercent"]
    out = []
    for key, _pct, _label in CLASS_TARGETS:
        cost = cost_by.get(key, 0)
        total = total_by.get(key, 0)
        var = (total / cost - 1) * 100 if cost else 0
        ret = ret_by.get(key, 0) / cost if cost else 0
        out.append({
            "assetClass": SRC_LABEL[key],
            "totalValue": money(total),
            "returnPercent": round(ret, 2),
            "variationPercent": round(var, 2),
        })
    return out


def transactions(rows):
    # Opening buys that reconstruct today's cost, spread from 2022 to 2026,
    # plus one closed round-trip so the Lançamentos tab has a venda.
    tx = [{
        "date": "2023-02-10",
        "ticker": "WEGE3",
        "assetClass": "acoes_br",
        "type": "compra",
        "quantity": 80,
        "unitPrice": 38.90,
        "totalAmount": money(80 * 38.90),
        "currency": "BRL",
        "source": "Snapshot demo",
        "notes": "Posição exemplo, depois encerrada",
    }, {
        "date": "2024-08-15",
        "ticker": "WEGE3",
        "assetClass": "acoes_br",
        "type": "venda",
        "quantity": 80,
        "unitPrice": 52.50,
        "totalAmount": money(80 * 52.50),
        "currency": "BRL",
        "source": "Snapshot demo",
        "notes": "Venda exemplo — ativo não está mais na carteira",
    }]
    anchors = [
        "2022-04-12", "2022-08-18", "2022-11-07", "2023-03-22", "2023-06-14",
        "2023-09-05", "2023-12-11", "2024-02-20", "2024-05-16", "2024-07-09",
        "2024-10-03", "2025-01-15", "2025-03-27", "2025-06-04", "2025-08-19",
        "2025-11-06", "2026-01-21", "2026-04-08", "2026-06-17", "2026-09-02",
    ]
    ordered = sorted(rows, key=lambda p: p["ticker"])
    for i, p in enumerate(ordered):
        if "balance" in p:
            qty, px, total = 1, p["balance"], p["balance"]
        else:
            qty, px = p["quantity"], p["averagePrice"]
            total = money(qty * px)
        tx.append({
            "date": anchors[i % len(anchors)],
            "ticker": p["ticker"],
            "assetClass": p["assetClass"],
            "type": "compra",
            "quantity": qty,
            "unitPrice": money(px),
            "totalAmount": total,
            "currency": p["currency"],
            "source": "Snapshot demo",
            "notes": "Aporte da carteira demo",
        })
    tx.sort(key=lambda t: t["date"])
    return tx


def by_ticker(rows):
    return {p["ticker"]: p for p in rows}


def dividends(rows):
    """Itemized 2026 proventos. December has one unpaid line so the filter works."""
    idx = by_ticker(rows)
    items = []
    for month in range(1, 13):
        pay = date(2026, month, 14 if month != 12 else 15)
        ex = date(2026, month, 7 if month != 12 else 8)
        status = "Pago" if month < 12 else "A receber"
        # FIIs: ~0.85% of position value per month, a bit higher later in the year.
        season = 1 + (month - 1) * 0.012
        for t in FII_PAYERS:
            p = idx[t]
            gross = money(p["quantity"] * p["currentPrice"] * 0.012 * season)
            unit = money(gross / p["quantity"])
            items.append({
                "ticker": t,
                "assetClass": "fiis",
                "exDate": ex.isoformat(),
                "payDate": pay.isoformat(),
                "type": "rendimento",
                "typeLabel": "Rendimento",
                "status": status if month == 12 else "Pago",
                "quantity": p["quantity"],
                "unitAmount": unit,
                "grossAmount": gross,
                "netAmount": gross,
                "currency": "BRL",
            })
        if month in (3, 6, 9, 12):
            for t, kind, label, net_ratio in STOCK_PAYERS:
                p = idx[t]
                # ~8% annual, paid quarterly.
                gross = money(p["quantity"] * p["currentPrice"] * 0.032)
                unit = money(gross / p["quantity"])
                net = money(gross * net_ratio)
                st = "A receber" if month == 12 and t in ("ITSA4", "BBAS3") else "Pago"
                items.append({
                    "ticker": t,
                    "assetClass": "acoes_br",
                    "exDate": ex.isoformat(),
                    "payDate": pay.isoformat(),
                    "type": kind,
                    "typeLabel": label,
                    "status": st,
                    "quantity": p["quantity"],
                    "unitAmount": unit,
                    "grossAmount": gross,
                    "netAmount": net,
                    "currency": "BRL",
                })
    return items


def monthly_history(divs):
    """2026 matches the itemized net amounts. Earlier years reuse that seasonality, scaled down."""
    buckets = {m: 0.0 for m in range(1, 13)}
    for d in divs:
        pay = date.fromisoformat(d["payDate"])
        if pay.year == 2026:
            buckets[pay.month] += d["netAmount"]
    shape = [buckets[m] for m in range(1, 13)]
    hist = []
    for year, scale in ((2022, 0.48), (2023, 0.64), (2024, 0.78), (2025, 0.90), (2026, 1.0)):
        for month, base in enumerate(shape, 1):
            hist.append({"year": year, "month": month, "total": money(base * scale)})
    return hist


def main():
    rows = build_positions()
    assign_ideals(rows)
    classes = class_sources(rows)
    usd_native = sum(p["quantity"] * p["currentPrice"] for p in rows if p.get("currency") == "USD")
    for c in classes:
        if c["assetClass"] == "Stocks":
            # AppState derives USD/BRL from this BRL total ÷ the USD market value.
            c["totalValue"] = money(usd_native * FX)
    divs = dividends(rows)
    monthly = monthly_history(divs)
    snap = {
        "clearExisting": True,
        "portfolio": {
            "name": "Comprei no Topo (demo)",
            "targetPatrimony": 1000000,
            "targetMonthlyDividends": 4500,
            "monthlyContribution": 4000,
        },
        "classTargets": [
            {"assetClass": k, "targetPercent": pct, "label": label}
            for k, pct, label in CLASS_TARGETS
        ],
        "positions": rows,
        "transactions": transactions(rows),
        "dividends": divs,
        "monthlyDividendsHistory": monthly,
        "source": {
            "kind": "demo",
            "label": "Carteira de demonstração",
            "disclaimer": (
                "Dados fictícios para abrir o app. Não é recomendação de investimento "
                "e não representa uma carteira real. Importe o seu snapshot em Config — "
                "ele fica só neste navegador ou aparelho."
            ),
            "fxAssumption": FX,
            "monthlyHistoryNote": "2026 fecha com os proventos itemizados. 2022–2025 repetem a sazonalidade, em escala menor, só para o gráfico.",
            "classes": classes,
            "exportedSummary": {"estimatedCompletion": "2032 · projeção da carteira demo"},
        },
    }
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(snap, f, ensure_ascii=False, indent=2)
        f.write("\n")
    total = sum(brl_value(p) for p in rows)
    y2026 = [m["total"] for m in monthly if m["year"] == 2026]
    print(f"wrote {OUT}")
    print(f"positions={len(rows)} total_brl={total:.2f} fx={FX}")
    print(f"div_2026_sum={sum(y2026):.2f} avg={sum(y2026)/12:.2f}")
    print(f"tx={len(snap['transactions'])} divs={len(divs)} months={len(monthly)}")
    print("ideals", round(sum(p["idealPercent"] for p in rows), 2))
    for c in classes:
        print(f"  {c['assetClass']}: {c['totalValue']} var {c['variationPercent']} ret {c['returnPercent']}")


if __name__ == "__main__":
    main()
