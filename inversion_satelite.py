"""Satellite equation for real gross fixed capital formation (F.1).

DLA_I = c + a*DLA_I{-1} + b*DLA_GDP - g*RR_GAP - d*DLA_Z + e
Estimated by OLS with HAC (Newey-West) standard errors, 2003Q2-2026Q3,
excluding 2020Q1-2021Q2. Regressors come from the QPM filtered history.

Usage: python inversion_satelite.py data.csv kalm_his.csv
"""
import sys
import numpy as np
import pandas as pd
import statsmodels.api as sm


def load_kalm(path):
    d = pd.read_csv(path, encoding="latin-1")
    d = d[d.iloc[:, 0].astype(str).str.match(r"^\d{4}Q\d")].copy()
    d.index = d.iloc[:, 0]
    return d.drop(columns=d.columns[0]).apply(pd.to_numeric, errors="coerce")


def load_data(path):
    d = pd.read_csv(path, encoding="latin-1")
    d = d[d.iloc[:, 0].astype(str).str.match(r"^\d{4}Q\d")].copy()
    d.index = d.iloc[:, 0]
    return d.drop(columns=d.columns[0]).apply(pd.to_numeric, errors="coerce")


def build(data_csv, kalm_csv):
    raw, k = load_data(data_csv), load_kalm(kalm_csv)
    df = pd.DataFrame(index=k.index)
    L_I = 100 * np.log(raw["I"]).reindex(k.index)
    df["DLA_I"] = 4 * L_I.diff()
    df["DLA_I_lag"] = df["DLA_I"].shift(1)
    df["DLA_GDP"] = k["DLA_GDP"]
    df["RR_GAP"] = k["RR_GAP"]
    df["DLA_Z"] = k["DLA_Z"]
    df["L_GDP_GAP"] = k["L_GDP_GAP"]
    df["L_Z_GAP"] = k["L_Z_GAP"]
    return df


def sample(df):
    covid = [i for i in df.index if "2020Q1" <= i <= "2021Q2"]
    # drop the quarter right after covid too when it uses a covid lag
    covid += ["2021Q3"]
    return df.drop(index=[i for i in covid if i in df.index]).dropna()


def fit(df, cols):
    s = sample(df[["DLA_I"] + cols])
    X = sm.add_constant(s[cols])
    return sm.OLS(s["DLA_I"], X).fit(cov_type="HAC", cov_kwds={"maxlags": 4})


if __name__ == "__main__":
    df = build(sys.argv[1], sys.argv[2])
    for cols in (["DLA_I_lag", "DLA_GDP", "RR_GAP", "DLA_Z"],
                 ["DLA_I_lag", "DLA_GDP", "RR_GAP"],
                 ["DLA_GDP", "RR_GAP", "DLA_Z"],
                 ["DLA_GDP", "RR_GAP"]):
        r = fit(df, cols)
        print("=" * 70)
        print(r.summary().tables[1])
        print("R2 %.2f  n %d  resid ac1 %.2f" % (r.rsquared, r.nobs,
              pd.Series(r.resid).autocorr()))
