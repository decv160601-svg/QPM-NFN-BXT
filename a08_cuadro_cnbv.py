"""Fill the CNBV macro-scenario table (CuadroPronosticos.xlsx) from the QPM.

Usage:
  python a08_cuadro_cnbv.py CuadroPronosticos.xlsx baseline.csv adverso.csv \
         data.csv tiie.xlsx sofr.xlsx CDS1y.xlsx salida.xlsx

Mapping (D.24, see bitacora):
  PIB real, cambio anual      100*(exp((L_GDP - L_GDP{-4})/100) - 1)
  Inflacion anual             same on L_CPI
  TIIE Fondeo 1 dia           RS + mean(TIIE - Banxico target), 2023Q1-2026Q3
  SOFR                        RS_RW + mean(SOFR - EFFR), 2023Q1-2026Q3
  Tipo de cambio              exp(L_S/100), quarterly average
  Inversion fija bruta        annual % change, satellite equation F.1
  CDS 1Y                      satellite cds_satelite.py (2026Q4 = last observed month)
All values are quarterly averages; columns Dec-26 ... Dec-28 = 2026Q4 ... 2028Q4.
Rates and % changes are written as fractions (cells formatted 0.00%).
"""
import sys
import numpy as np
import pandas as pd
import openpyxl
from openpyxl.comments import Comment

tmpl, f_base, f_adv, f_data, f_tiie, f_sofr, f_cds, f_out = sys.argv[1:9]
Q = ['2026Q4', '2027Q1', '2027Q2', '2027Q3', '2027Q4',
     '2028Q1', '2028Q2', '2028Q3', '2028Q4']
SPREAD_RNG = ('2023Q1', '2026Q3')
C_I, B_I, D_I = -0.1959, 1.4889, -0.0830          # satellite F.1


def load_iris(path):
    d = pd.read_csv(path, encoding='latin-1')
    d = d[d.iloc[:, 0].astype(str).str.match(r'^\d{4}Q\d')].copy()
    d.index = d.iloc[:, 0]
    return d.drop(columns=d.columns[0]).apply(pd.to_numeric, errors='coerce')


def qlabel(idx):
    return [f'{i.year}Q{i.quarter}' for i in idx]


# --- spreads -------------------------------------------------------------
sofr = pd.read_excel(f_sofr, header=0)
sofr.columns = ['f', 'v']
sofr = sofr.assign(f=pd.to_datetime(sofr.f, format='%m/%d/%Y')).set_index('f').v.astype(float)
tiie = pd.read_excel(f_tiie, header=None, skiprows=18)
tiie.columns = ['f', 'v']
tiie = tiie.assign(f=pd.to_datetime(tiie.f, errors='coerce')).dropna().set_index('f')
tiie = pd.to_numeric(tiie.v, errors='coerce').dropna()
sq, tq = sofr.resample('QE').mean(), tiie.resample('QE').mean()
sq.index, tq.index = qlabel(sq.index), qlabel(tq.index)
data = load_iris(f_data)
spr_tiie = (tq - data.RS).loc[SPREAD_RNG[0]:SPREAD_RNG[1]].mean()
spr_sofr = (sq - data.RS_RW).loc[SPREAD_RNG[0]:SPREAD_RNG[1]].mean()


# --- scenario values -----------------------------------------------------
def pct_a(L):
    return 100 * (np.exp((L - L.shift(4)) / 100) - 1)


def ifb_log(s):
    lv = list(100 * np.log(data.I.loc['2025Q4':'2026Q3']))
    for t in Q:
        lv.append(lv[-1] + (C_I + B_I * s.loc[t, 'DLA_GDP'] + D_I * s.loc[t, 'DLA_Z']) / 4)
    return pd.Series(lv, index=['2025Q4', '2026Q1', '2026Q2', '2026Q3'] + Q)


def ifb_growth(s):
    return pct_a(ifb_log(s))


def ifb_level(s):
    return np.exp(ifb_log(s) / 100)


def scenario(path):
    s = load_iris(path)
    return pd.DataFrame({
        7: pct_a(s.L_GDP),
        8: pct_a(s.L_CPI),
        9: s.RS + spr_tiie,
        10: s.RS_RW + spr_sofr,
        12: np.exp(s.L_S / 100),
        13: ifb_growth(s),
        14: ifb_level(s),
    }).loc[Q]


base, adv = scenario(f_base), scenario(f_adv)

# --- CDS 1Y satellite (cds_satelite.py), 2026Q4 conditioned on last observed month
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cds_satelite as cs
cds_q = cs.load_cds(f_cds)
_raw = pd.read_excel(f_cds, header=None, skiprows=7)
cds_last_obs = float(pd.to_numeric(_raw.iloc[0, 1]))          # most recent month, PX_LAST
cds_last_date = str(_raw.iloc[0, 0])
_r = cs.estimate(cds_q, load_iris(f_base))


def cds_path(path):
    sc = load_iris(path); y = np.log(cds_last_obs); out = [cds_last_obs]
    for t in Q[1:]:
        y = _r.params['const'] + _r.params['y1'] * y + sum(_r.params[v] * sc.loc[t, v] for v in cs.X[1:])
        out.append(np.exp(y))
    return pd.Series(out, index=Q)


base[11], adv[11] = cds_path(f_base), cds_path(f_adv)

# --- write ---------------------------------------------------------------
wb = openpyxl.load_workbook(tmpl)
ws = wb['Supuestos Macroeconómicos']

# Extra row 14: GFCF level (template allows adding rows). Copy row-13 styles.
from copy import copy
for c in range(2, 23):
    src, dst = ws.cell(13, c), ws.cell(14, c)
    dst.font, dst.border, dst.fill = copy(src.font), copy(src.border), copy(src.fill)
    dst.alignment, dst.protection = copy(src.alignment), copy(src.protection)
ws['B14'] = ws['B13'].value
ws['C14'] = 'Inversión Fija Bruta (millones de pesos de 2018)'
LEVEL_FMT = '#,##0'
cols_base = [openpyxl.utils.get_column_letter(c) for c in range(4, 13)]   # D..L
cols_adv = [openpyxl.utils.get_column_letter(c) for c in range(14, 23)]   # N..V
for df, cols in ((base, cols_base), (adv, cols_adv)):
    for row in df.columns:
        for q, col in zip(Q, cols):
            v = float(df.loc[q, row])
            ws[f'{col}{row}'] = v if row in (11, 12, 14) else v / 100
            if row == 11:
                ws[f'{col}{row}'].number_format = '0.00'
            if row == 13:
                ws[f'{col}{row}'].number_format = '0.00%'
            if row == 14:
                ws[f'{col}{row}'].number_format = LEVEL_FMT

notes = {
    7: 'QPM (IRIS). Variacion anual del promedio trimestral, serie desestacionalizada.',
    8: 'QPM (IRIS). Variacion anual del INPC desestacionalizado (promedio trimestral).',
    9: f'QPM: tasa objetivo Banxico (prom. trimestral) + diferencial TIIE Fondeo - objetivo '
       f'{spr_tiie:.3f} pp (prom. {SPREAD_RNG[0]}-{SPREAD_RNG[1]}). Fuente TIIE: Banxico SF331451.',
    10: f'QPM: fondos federales efectiva (prom. trimestral) + diferencial SOFR - EFFR '
        f'{spr_sofr:.3f} pp (prom. {SPREAD_RNG[0]}-{SPREAD_RNG[1]}). Fuente SOFR: NY Fed.',
    11: f'Ecuacion satelite (cds_satelite.py): log CDS = c + 0.72*log CDS(-1) + 0.013*DLA_S '
        f'- 0.035*brecha EUA + 0.065*inflacion a/a (MCO-HAC 2003-2026). Serie CMEX1U1 CBIN PX_LAST, '
        f'pb, promedio trimestral. Dic-26 = ultimo dato observado ({cds_last_date}).',
    12: 'QPM (IRIS). Promedio trimestral MXN/USD.',
    13: 'Ecuacion satelite: DLA_I = -0.20 + 1.49*DLA_GDP - 0.083*DLA_Z (MCO-HAC, '
        '2003-2026 sin COVID). Variacion anual, FBCF desestacionalizada INEGI.',
    14: 'Nivel de la FBCF, serie desestacionalizada INEGI (OyD, base 2018), millones de '
        'pesos de 2018 expresados a tasa anual (como los publica INEGI). Misma ecuacion '
        'satelite que la fila anterior; historia observada hasta 2026T3 (2026T3 estimado con IMFBCF).',
}
for row, txt in notes.items():
    ws[f'C{row}'].comment = Comment(txt, 'DEE Bancomext')

wb.save(f_out)
print(f'Diferencial TIIE-objetivo {spr_tiie:.4f} pp; SOFR-EFFR {spr_sofr:.4f} pp')
pd.set_option('display.width', 200)
names = {7: 'PIB a/a', 8: 'Inflacion', 9: 'TIIE F', 10: 'SOFR', 11: 'CDS 1Y', 12: 'MXN/USD', 13: 'IFB a/a',
         14: 'IFB nivel'}
print('BASE\n', base.rename(columns=names).T.round(2).to_string())
print('ADVERSO\n', adv.rename(columns=names).T.round(2).to_string())
