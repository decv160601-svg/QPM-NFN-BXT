%%%%%%%%
%%% FILTRATION
%%%%%%%%

%% Housekeeping
clearvars
close all

addpath utils

%% Read the model
[m,p,mss] = readmodel();

%% Desviaciones estandar: definidas en readmodel.m

%% Create model report 
m=modelreport(m);

%% Data sample
sdate = qq(2003,1);
edate = qq(2026,3);

%% Load data
d = dbload('results/history.csv');

dd.OBS_L_CPI        = d.L_CPI;

dd.OBS_L_GDP        = d.L_GDP;
dd.OBS_L_S          = d.L_S;
dd.OBS_RS           = d.RS;

dd.OBS_RS_RW        = d.RS_RW;

dd.OBS_DLA_CPI_RW   = d.DLA_CPI_RW;
dd.OBS_L_GDP_RW_GAP = d.L_GDP_RW_GAP;
dd.OBS_D4L_CPI_TAR  = d.D4L_CPI_TAR;

%% Filtration
% Input arguments:
%   m - solved model object
%   dd - database with observations for measurement variables
%   sdate:edate - date range to tun the filter
% Some output arguments:
%   m_kf - model object
%   g - output structure with smoother or prediction data
%   v - estimated variance scale factor
%% COVID: larger std for the demand shock in 2020Q2-2020Q4 (B.11, step 2)
% Prevents the pandemic collapse from being read as a normal demand shock
% and from distorting the estimate of potential output.
covid = qq(2020,2):qq(2020,4);
vary = struct();
vary.std_SHK_L_GDP_GAP = tseries(covid, 10*p.std_SHK_L_GDP_GAP);

[m_kf,g,v,delta,pe] = filter(m,dd,sdate:edate,'vary',vary);

h = g.mean;
d = dbextend(d,h);

%% Save the database
% Database is saved in file 'kalm_his.mat'
dbsave(d,'results/kalm_his.csv');
dbsave(d,'results/kalm_his.mat');
save('results/kalm_his_g.mat','g');

%% Report 
% full version
disp('Generating Filtration Report...');
x = Report.new('Filtration report','visible',true);
x.isLegacy = true;

%% Figures
%rng = qq(2021, 1):edate;
rng = sdate:edate;

sty = struct();
sty.line.linewidth = 0.7;
sty.title.fontsize = 6;
sty.axes.fontsize = 6;
sty.line.linestyle = {'-';'--'};
sty.line.color = {'k';'r'};
sty.axes.box = 'off';
sty.legend.location='southwest';
sty.legend.FontSize=3;
x.figure('Observed and Trends','subplot',[2,3],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('PIB','legend',false);
x.series('',[d.L_GDP d.L_GDP_BAR]);

x.graph('Tasa de Interes Real','legend',false);
x.series('',[d.RR d.RR_BAR]);

x.graph('Tasa de Interes Real Foranea','legend',false);
x.series('',[d.RR_RW d.RR_RW_BAR]);

x.graph('Tipo de Cambio Real','legend',false);
x.series('',[d.L_Z d.L_Z_BAR]);

x.graph('Change in Eq. Real Exchange rate','legend',false);
x.series('',[d.DLA_Z_BAR]);

x.graph('Prima de Riesgo','legend',false);
x.series('',[d.PREM]);

x.pagebreak();

x.figure('Gaps','subplot',[3,3],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Inflación','legend',false);
x.series('',[d.DLA_CPI d.D4L_CPI_TAR]);

x.graph('Costo Marginal','legend',false);
x.series('',[d.RMC]);

x.graph('Brecha del Producto','legend',false);
x.series('',[d.L_GDP_GAP]);

x.graph('Condiciones Monetarias','legend',false);
x.series('',[d.MCI]);

x.graph('Brecha de Tasa de Interés Real','legend',false);
x.series('',[d.RR_GAP]);

x.graph('Brecha Tipo de Cambio Real','legend',false);
x.series('',[d.L_Z_GAP]);

x.graph('Brecha del Producto Foranea','legend',false);
x.series('',[d.L_GDP_RW_GAP]);

x.graph('Inflación Foranea','legend',false);
x.series('',[d.DLA_CPI_RW]);

x.graph('Tasa de Interés Foranea','legend',false);
x.series('',[d.RS_RW]);

x.figure('Shocks','subplot',[3,3],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Inflación (cost-push)','legend',false);
x.series('',[d.SHK_DLA_CPI]);

x.graph('Brecha del Producto','legend',false);
x.series('',[d.SHK_L_GDP_GAP]);

x.graph('Tasa de Interes','legend',false);
x.series('',[d.SHK_RS]);

x.graph('Tipo de Cambio','legend',false);
x.series('',[d.SHK_L_S]);

x.graph('Tendencia Tipo de interés real','legend',false);
x.series('',[d.SHK_RR_BAR]);

x.graph('Tendencia del Tipo de Cambio Real','legend',false);
x.series('',[d.SHK_DLA_Z_BAR]);

x.figure('Tasa de Interes y Tipo de Cambio','subplot',[3,3],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Tasa de Interes Nominal','legend',false);
x.series('',[d.RS]);

x.graph('Brecha de la Tasa de Interés Real','legend',false);
x.series('',[d.RR_GAP]);

x.graph('Inflación qoq','legend',false);
x.series('',[d.DLA_CPI]);

x.graph('Tipo de Cambio Nominal','legend',false);
x.series('',[d.S]);

x.graph('Brecha del Tipo de Cambio Real','legend',false);
x.series('',[d.L_Z_GAP]);

x.graph('Depreciación del tipo de cambio nominal','legend',true);
x.series('',[d.DLA_S d.D4L_S], 'legendEntry=',{'qoq','yoy'});

x.graph('Diferencial de Inflación','legend',true);
x.series('',[d.DLA_CPI d.DLA_CPI_RW], 'legendEntry=', {'domestic inflation','foreign inflation'});

x.graph('Diferencial de Tasa de Interés','legend',true);
x.series('',[d.RS d.RS_RW], 'legendEntry=', {'Doméstica TI','Foranéa TI'});

x.graph('Choque de tipo de cambio','legend',false);
x.series('',[d.SHK_L_S]);

x.figure('Inflación','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Inflación qoq, percent','legend',true);
x.series('',[d.DLA_CPI d.DLA_CPI-d.SHK_DLA_CPI], 'legendEntry=', {'Actual','Predicted'});

x.figure('Inflación and RMC','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Inflación and RMC, percent','legend',true);
x.series('',[d.DLA_CPI-d.D4L_CPI_TAR d.RMC],'legendEntry=', {'Inflación (Desviación del objetivo)','RMC'});

x.figure('Descomposición del Costo Marginal Real','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Descomposición del Costo Marginal Real, pp','legend',true);
x.series('',[d.a3*d.L_GDP_GAP (1-d.a3)*d.L_Z_GAP],'legendEntry=',{'Brecha de Producción','Brecha del Tipo de Cambio Real'},'plotfunc',@barcon);
x.series('',d.RMC,'legendEntry=',{'RMC'});

x.figure('Brecha del Producto','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Brecha del Producto, percent','legend',true);
x.series('',[d.L_GDP_GAP d.L_GDP_GAP-d.SHK_L_GDP_GAP],'legendEntry=',{'Actual','Predicted'});

x.figure('Descomposición del Brecha del Producto','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Descomposición del Brecha del Producto, pp','legend',true);
x.series('',[d.b1*d.L_GDP_GAP{-1} -d.b2*d.b4*d.RR_GAP d.b2*(1-d.b4)*d.L_Z_GAP d.b3*d.L_GDP_RW_GAP d.SHK_L_GDP_GAP],...
'legendEntry=',{'Lag','Brecha Tasa de Interés Real','Brecha del Tipo de Cambio Real','Brecha del Producto Foránea','Choque de demanda'},'plotfunc',@barcon);
x.series('',d.L_GDP_GAP,'legendEntry=',{'PIB'})

x.figure('MCI','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Descomposición del MCI, pp','legend',true);
x.series('',[d.b4*d.RR_GAP  (1-d.b4)*(-d.L_Z_GAP)],'legendEntry=',{'RIR Gap','RER Gap'},'plotfunc',@barcon);
x.series('',d.MCI,'legendEntry=',{'MCI'});

x.figure('Inflacion desomposion','subplot',[1,1],'style',sty,'range',rng,'dateformat','YY:P');

x.graph('Descomposición del Inflación, pp','legend',true);
x.series('',[d.a1*d.DLA_CPI{-1}  (1-d.a1)*d.E_DLA_CPI  d.a2*d.a3*d.L_GDP_GAP  d.a2*(1-d.a3)*d.L_Z_GAP d.SHK_DLA_CPI],'legendEntry=',{'Persistencia de la Inflación','Expectativas' 'Brecha del Producto' 'Brecha del Tipo de Cambio Real' 'Choque de Costos Inflacionarios'},'plotfunc',@barcon);
x.series('',d.DLA_CPI,'legendEntry=',{'CPI'});



x.publish('results/Filtration','display',false);
disp('Done!!!');

rmpath utils