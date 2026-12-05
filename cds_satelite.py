"""CDS 1Y (Mexico sovereign, CMEX1U1 CBIN, PX_LAST) satellite equation.
log(CDS) = c + rho*log(CDS{-1}) + b1*DLA_S + b2*L_GDP_RW_GAP + b3*D4L_CPI + e
OLS with HAC errors, quarterly averages, 2003Q2-2026Q3 excluding 2020Q2-2020Q3.
Forecast conditional on QPM scenario paths (baseline.csv / adverso.csv).
Usage: python cds_satelite.py CDS1y.xlsx baseline.csv adverso.csv"""
import sys, numpy as np, pandas as pd, statsmodels.api as sm

def load_cds(path):
    d = pd.read_excel(path, header=None, skiprows=7); d.columns = ['f', 'last', 'bid']
    d['f'] = pd.to_datetime(d.f, format='%m/%d/%Y', errors='coerce')
    d = d.dropna(subset=['f']).set_index('f').sort_index().apply(pd.to_numeric, errors='coerce')
    q = d['last'].resample('QE').mean(); q.index = [f'{i.year}Q{i.quarter}' for i in q.index]
    return q

def load_iris(path):
    k = pd.read_csv(path, encoding='latin-1')
    k = k[k.iloc[:, 0].astype(str).str.match(r'^\d{4}Q\d')].copy(); k.index = k.iloc[:, 0]
    return k.drop(columns=k.columns[0]).apply(pd.to_numeric, errors='coerce')

X = ['y1', 'DLA_S', 'L_GDP_RW_GAP', 'D4L_CPI']
Q = ['2026Q4', '2027Q1', '2027Q2', '2027Q3', '2027Q4', '2028Q1', '2028Q2', '2028Q3', '2028Q4']

def estimate(cds, hist, drop=()):
    df = pd.DataFrame({'y': np.log(cds)}).join(hist, how='inner').loc['2003Q1':'2026Q3']
    df['y1'] = df.y.shift(1)
    s = df[['y'] + X[1:] + ['y1']].dropna()
    s = s.drop([i for i in s.index if '2020Q2' <= i <= '2020Q3' or i in drop])
    return sm.OLS(s.y, sm.add_constant(s[X])).fit(cov_type='HAC', cov_kwds={'maxlags': 4})

def forecast(r, cds, scen):
    y = np.log(cds['2026Q3']); out = []
    for t in Q:
        y = r.params['const'] + r.params['y1'] * y + sum(r.params[v] * scen.loc[t, v] for v in X[1:])
        out.append(np.exp(y))
    return pd.Series(out, index=Q)

if __name__ == '__main__':
    cds = load_cds(sys.argv[1]); b = load_iris(sys.argv[2]); a = load_iris(sys.argv[3])
    r = estimate(cds, b)
    print(r.summary().tables[1]); print('R2 %.2f n %d resid ac %.2f' % (r.rsquared, r.nobs, pd.Series(r.resid).autocorr()))
    r2 = estimate(cds, b, drop=('2008Q4', '2009Q1', '2009Q2'))
    print('Robustez sin 2008T4-2009T2:', ' '.join(f'{k} {v:.3f}' for k, v in r2.params.items()))
    fb, fa = forecast(r, cds, b), forecast(r, cds, a)
    t = pd.DataFrame({'Base': fb, 'Adverso': fa}); print(t.round(1).T.to_string())
    t.to_csv('cds_escenarios.csv')
