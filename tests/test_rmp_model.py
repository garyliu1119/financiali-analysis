import os
import sys
import pandas as pd
import pytest
from datetime import datetime

# Ensure project root is on sys.path so tests can import rmp_model
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from stock_query import get_etf_price


class DummySeries(pd.Series):
    # make indexing work for our test
    @property
    def _constructor(self):
        return DummySeries


def make_dummy_history():
    # construct a DataFrame with one row and required columns
    idx = [pd.Timestamp(datetime.now())]
    df = pd.DataFrame(
        {
            "Open": [100.0],
            "High": [110.0],
            "Low": [99.0],
            "Close": [105.5],
            "Volume": [123456],
        },
        index=idx,
    )
    return df


def test_get_etf_price_returns_dict(mocker):
    dummy = make_dummy_history()

    class FakeTicker:
        def history(self, period="1d"):
            return dummy

    mocker.patch("rmp_model.yf.Ticker", return_value=FakeTicker())

    result = get_etf_price("TEST")
    assert isinstance(result, dict)
    assert result["symbol"] == "TEST"
    assert result["open"] == 100.0
    assert result["high"] == 110.0
    assert result["low"] == 99.0
    assert result["close"] == 105.5
    assert result["volume"] == 123456.0
