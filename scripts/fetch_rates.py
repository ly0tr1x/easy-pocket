#!/usr/bin/env python3
"""Fetch BCV USD/EUR and Binance P2P USDT/VES rates into docs/rates.json.

Zero external dependencies (stdlib only) so it runs in GitHub Actions at $0 cost.
"""
from __future__ import annotations

import json
import statistics
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "docs" / "rates.json"
UA = "EasyPocketRatesBot/1.0 (+https://github.com/ly0tr1x/easy-pocket)"


def fetch_json(url: str, data: bytes | None = None, headers: dict[str, str] | None = None):
    req_headers = {"User-Agent": UA, "Accept": "application/json"}
    if headers:
        req_headers.update(headers)
    req = urllib.request.Request(url, data=data, headers=req_headers)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def get_dolarapi_rates() -> dict[str, float]:
    out: dict[str, float] = {}
    dolares = fetch_json("https://ve.dolarapi.com/v1/dolares")
    for item in dolares:
        fuente = (item.get("fuente") or "").lower()
        val = item.get("promedio")
        if val is None:
            continue
        if fuente == "oficial":
            out["bcv_usd"] = float(val)
        elif fuente == "paralelo":
            out["parallel_usd"] = float(val)
    try:
        euros = fetch_json("https://ve.dolarapi.com/v1/euros")
        for item in euros:
            if (item.get("fuente") or "").lower() == "oficial" and item.get("promedio"):
                out["bcv_eur"] = float(item["promedio"])
                break
    except Exception:
        pass
    return out


def get_binance_p2p_median() -> float | None:
    payload = json.dumps(
        {
            "fiat": "VES",
            "page": 1,
            "rows": 10,
            "tradeType": "BUY",
            "asset": "USDT",
            "countries": [],
            "proMerchantAds": False,
            "shieldMerchantAds": False,
            "publisherType": "merchant",
            "payTypes": [],
        }
    ).encode("utf-8")
    data = fetch_json(
        "https://p2p.binance.com/bapi/c2c/v2/friendly/c2c/adv/search",
        data=payload,
        headers={"Content-Type": "application/json"},
    )
    prices = [
        float(ad["adv"]["price"])
        for ad in (data.get("data") or [])
        if ad.get("adv", {}).get("price")
    ]
    if not prices:
        return None
    return round(statistics.median(prices), 4)


def main() -> None:
    existing = {}
    if OUTPUT.exists():
        try:
            existing = json.loads(OUTPUT.read_text(encoding="utf-8"))
        except Exception:
            existing = {}

    rates = dict(existing.get("rates") or {})
    try:
        api_rates = get_dolarapi_rates()
        rates.update(api_rates)
    except Exception as exc:
        print(f"Warning: DolarApi fetch failed: {exc}")

    try:
        p2p = get_binance_p2p_median()
        if p2p:
            rates["usdt_p2p"] = p2p
    except Exception as exc:
        print(f"Warning: Binance P2P fetch failed: {exc}")

    if "bcv_eur" not in rates and "bcv_usd" in rates:
        rates["bcv_eur"] = round(rates["bcv_usd"] * 1.07, 4)
    if "usdt_p2p" not in rates:
        rates["usdt_p2p"] = rates.get("parallel_usd") or rates.get("bcv_usd", 0.0)

    now = datetime.now(timezone.utc)
    today = now.strftime("%Y-%m-%d")

    history: list[dict] = list(existing.get("history") or [])
    if rates.get("bcv_usd"):
        entry = {
            "date": today,
            "bcv_usd": round(rates["bcv_usd"], 4),
            "bcv_eur": round(rates.get("bcv_eur", rates["bcv_usd"]), 4),
            "usdt_p2p": round(rates.get("usdt_p2p", rates["bcv_usd"]), 4),
        }
        if history and history[-1].get("date") == today:
            history[-1] = entry
        else:
            history.append(entry)
        history = history[-365:]

    payload = {
        "updated_at": now.isoformat(),
        "source": "ve.dolarapi.com + binance_p2p",
        "rates": {k: round(v, 4) for k, v in rates.items()},
        "history": history,
    }
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Wrote {OUTPUT} at {payload['updated_at']}: {payload['rates']}")


if __name__ == "__main__":
    main()
