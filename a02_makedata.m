%%%%%%%%
%%% PREPARATION OF THE DATABASE
%%%%%%%%

%% Housekeeping
clearvars
close all

addpath utils

%% If non-existent, create "results" folder where all results will be stored
[~,~,~] = mkdir('results');

%% Load quarterly data
% Command 'dbdload' loads the data from the 'csv' file (save from Excel as
% .csv in the current directory). All the data are now available in the
% database 'd' 
d = dbload('data.csv');

%% Seasonal adjustment

d = dbbatch(d,'$1','x12(d.$0,Inf,''mode'',''m'')','namefilter','(.*)_U','fresh',false);

%% Make log of variables

exceptions = {'RS','RS_RW','D4L_CPI_TAR'};

d = dbbatch(d,'L_$0','100*log(d.$0)','namelist',fieldnames(d)-exceptions,'fresh',false);

%% Define the real exchange rate
d.L_Z = d.L_S + d.L_CPI_RW - d.L_CPI;

%% Growth rate qoq, yoy
d = dbbatch(d,'DLA_$1','4*diff(d.$0)','namefilter','L_(.*)','fresh',false);
d = dbbatch(d,'D4L_$1','diff(d.$0,-4)','namefilter','L_(.*)','fresh',false);

%% Real variables
% Domestic real interest rate
d.RR = d.RS - d.D4L_CPI{+1};

% Foreign real interest rate
d.RR_RW = d.RS_RW - d.D4L_CPI_RW{+1};

%% Trends and Gaps - Hodrick-Prescott filter
list = {'RR','L_Z','RR_RW'};
for i = 1:length(list)
    [d.([list{i} '_BAR']), d.([list{i} '_GAP'])] = hpf(d.(list{i}));
end

d.DLA_Z_BAR = 4*diff(d.L_Z_BAR);

%% Trend and Gap for Output - Band-pass filter
d.L_GDP_GAP = bpass(d.L_GDP,[6,32],inf);
d.L_GDP_BAR = bpass(d.L_GDP,[32,Inf],inf);
d.DLA_GDP_BAR = 4*(d.L_GDP_BAR - d.L_GDP_BAR{-1});

%% Foreign Output gap - CBO potential GDP (B.12)
% Antes: filtro HP con un juicio en 2011-2013 heredado de la plantilla.
% Ahora: brecha = PIB real (GDPC1) contra PIB potencial de la CBO (GDPPOT).
d.L_GDP_RW_BAR = d.L_GDP_RW_POT;
d.L_GDP_RW_GAP = d.L_GDP_RW - d.L_GDP_RW_POT;
%% Save the database
% Database is saved in file 'history.csv'
dbsave(d,'results/history.csv');

%% Report - Stylized Facts
disp('Generating Stylized Facts Report...');
x = Report.new('Stylized Facts report');
x.isLegacy = true;

% Figures
rng = get(d.D4L_CPI,'range');

sty = struct();
sty.line.linewidth = 0.8;
sty.line.linestyle = {'-';'--'};
sty.line.color = {'#0072BD';'#A2142F'};
sty.legend.orientation = 'horizontal';
sty.axes.box = 'off';

x.figure('Nominal Variables','subplot',[3,2],'style',sty,'range',rng,...
  'dateformat','YYFP','legendLocation','SouthOutside');

x.graph('Inflación MEX (%)','legend',false);
x.series('',[d.D4L_CPI]);

x.graph('Inflation USA (%)','legend',false);
x.series('',[d.D4L_CPI_RW]);

x.graph('Tipo de Cambio Nominal: MXN/USD','legend',false);
x.series('',[d.S]);

x.graph('Tipo de cambio nominal (% yoy)','legend',false);
x.series('',[d.D4L_S]);

x.graph('Tasa de Interes Nominal','legend',false);
x.series('',[d.RS]);

x.graph('Tasa de Interes Nominal Foránea','legend',false);
x.series('',[d.RS_RW]);

x.pagebreak();

% New figure
x.figure('Variables Reales','subplot',[3,2],'style',sty,'range',rng,...
  'dateformat','YYFP','legendLocation','SouthOutside');

x.graph('Crecimiento del PIB Growth (%)','legend',false);
x.series('',[d.DLA_GDP d.D4L_GDP],'legendEntry=',{'q-o-q','y-o-y'});

x.graph('PIB(100*log)','legend',true,'legendLocation','bottom');
x.series('',[d.L_GDP d.L_GDP_BAR],'legendEntry=',{'level','trend'});

x.graph('Tasa de interés real','legend',false);
x.series('',[d.RR d.RR_BAR],'legendEntry=',{'level','trend'});

x.graph('Tipo de Cambio Real(100*log)','legend',false);
x.series('',[d.L_Z d.L_Z_BAR],'legendEntry=',{'level','trend'});

x.graph('PIB Foráneo (100*log)','legend',false);
x.series('',[d.L_GDP_RW d.L_GDP_RW_BAR],'legendEntry=',{'level','trend'});

x.graph('Tasa de interés foránea','legend',false);
x.series('',[d.RR_RW d.RR_RW_BAR],'legendEntry=',{'level','trend'});

x.pagebreak();

x.figure('Brechas','subplot',[3,2],'style',sty,'range',rng,'dateformat','YYFP');

x.graph('Brecha del Producto (%)','legend',false);
x.series('',[d.L_GDP_GAP]);

x.graph('Brecha del Producto Foránea (%)','legend',false);
x.series('',[d.L_GDP_RW_GAP]);

x.graph('Brecha de la Tasa de interés real','legend',false);
x.series('',[d.RR_GAP]);

x.graph('Brecha del Tipo de Cambio Real','legend',false);
x.series('',[d.L_Z_GAP]);

x.publish('results/Stylized_facts','display',false);

disp('Done!!!');

rmpath utils