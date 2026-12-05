"""Base-scenario forecast of real GFCF from the satellite equation (F.1).
Inputs: QPM base forecast paths (rounded, from Forecast_AR_A3.pdf p.4/p.6).
Replace with exact paths from the a05 forecast database when available."""
import numpy as np, pandas as pd
c, b, d = -0.1959, 1.4889, -0.0830
q = ['2026Q4','2027Q1','2027Q2','2027Q3','2027Q4','2028Q1','2028Q2','2028Q3','2028Q4']
dla_gdp = [1.7,0.9,0.9,0.8,0.9,1.1,1.3,1.5,1.6]
zgap = [-8.4,0.7,-0.7,-1.4,-1.6,-1.4,-1.1,-0.9,-0.6,-0.5]          # 2026Q3..2028Q4
zbar = [-0.3,-0.3,-0.2,-0.2,-0.1,-0.1,-0.1,-0.1,-0.1]
dla_z = [4*(zgap[i+1]-zgap[i]) + zbar[i] for i in range(9)]
hist = pd.read_csv('/mnt/user-data/uploads/5c11cbd6-data.csv', encoding='latin-1')
hist = hist[hist.iloc[:,0].astype(str).str.match(r'^\d{4}Q\d')].set_index(hist.columns[0])
L = list(100*np.log(hist['I'].astype(float).loc['2025Q4':'2026Q3']))
rows = []
for i,t in enumerate(q):
    g = c + b*dla_gdp[i] + d*dla_z[i]
    L.append(L[-1] + g/4)
    rows.append((t, dla_gdp[i], round(dla_z[i],1), round(g,1), round(100*(np.exp((L[-1]-L[-2])/100)-1),1), round(100*(np.exp((L[-1]-L[-5])/100)-1),1)))
out = pd.DataFrame(rows, columns=['Trim','PIB t/t anual.','DLA_Z','IFB t/t anual.','IFB t/t %','IFB a/a %'])
print(out.to_string(index=False))
lvl = np.exp(np.array(L)/100)
print('Promedio anual a/a 2027: %.1f  2028: %.1f' % (out['IFB a/a %'][1:5].mean(), out['IFB a/a %'][5:9].mean()))
print('IFB 2026Q3 a/a hist: %.1f' % (100*(hist['I'].astype(float)['2026Q3']/hist['I'].astype(float)['2025Q3']-1)))
