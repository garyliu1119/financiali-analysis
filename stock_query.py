import argparse
from datetime import datetime
import yfinance as yf
import pandas as pd


def get_etf_price(symbol: str = "GLD") -> dict | None:
    """Fetch the latest stock price and related data for a given ETF or stock.

    Returns a dict with keys: symbol, time, open, high, low, close, volume
    or None when data is not available.
    """
    try:
        ticker = yf.Ticker(symbol)
        data = ticker.history(period="1d")  # get today's data

        if data.empty:
            print(f"No data found for symbol: {symbol}")
            return None

        latest = data.iloc[-1]
        result = {
            "symbol": symbol,
            "time": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "open": float(latest["Open"]),
            "high": float(latest["High"]),
            "low": float(latest["Low"]),
            "close": float(latest["Close"]),
            "volume": float(latest["Volume"]),
        }

        print_summary(result)
        return result

    except Exception as e:
        print(f"❌ Error fetching data for {symbol}: {e}")
        return None


def print_summary(data: dict) -> None:
    """Pretty-print a single quote dict (as returned by get_etf_price)."""
    if not data:
        return
    print(f"\n=== {data['symbol']} Quote ({data['time']}) ===")
    print(f"Open:   {data['open']:.2f}")
    print(f"High:   {data['high']:.2f}")
    print(f"Low:    {data['low']:.2f}")
    print(f"Close:  {data['close']:.2f}")
    print(f"Volume: {int(data['volume']):,}")


def save_csv(data: dict, filename: str) -> None:
    """Save single-quote dict to CSV (appends if file exists)."""
    if not data:
        return
    df = pd.DataFrame([data])
    df.to_csv(filename, index=False)


def main(argv: list | None = None) -> int:
    parser = argparse.ArgumentParser(description="Fetch latest ETF/stock quote using yfinance")
    parser.add_argument("symbol", nargs="?", default="GLD", help="Ticker symbol (default GLD)")
    parser.add_argument("--save-csv", "-s", help="Append quote to CSV file")
    args = parser.parse_args(argv)

    data = get_etf_price(args.symbol)
    if data and args.save_csv:
        save_csv(data, args.save_csv)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
