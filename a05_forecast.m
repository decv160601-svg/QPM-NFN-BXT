%%%%%%%%%%%%%%%%
%%% Forecast
%%%%%%%%%%%%%%%%

%% Housekeeping
clearvars
close all

addpath utils

%% Read the model
[m, p, mss] = readmodel();

%% Desviaciones estandar: definidas en readmodel.m

%% Load results from Kalman filtration of the data
load('results/kalm_his_g.mat');
h = g;
clear g

%% Define the time frame of the forecast
% Change the time frame depending on you data and forecast period!
startfcast = get(h.mean.L_GDP_GAP, 'last') + 1;
endfcast   = qq(2028,4);
fcastrange = startfcast:endfcast;

%% Plan 
simplan = plan(m, fcastrange); %plan command creates an object with the name simplan (in setting up the use of tunes below)

%% Interruptor del bloque externo
% false = EE.UU. se proyecta con las ecuaciones AR del modelo (model.model).
% true  = EE.UU. se fija con el escenario 'ext' de abajo (exogenize/endogenize).
% Pendiente: revisar tras el FOMC del 8-9 dic 2026 (decision + nuevo dot plot).
usar_escenario_externo = false;

tuned_shk = {};   % choques liberados por condicionamientos (para la verificacion)

%% Escenario externo (EE.UU.) -- solo se usa si usar_escenario_externo = true
% Fuentes (actualizar en cada ronda):
%   RS_RW        : Fed Funds efectiva, promedio trimestral. FOMC SEP sep-2026:
%                  mediana 4.1 al cierre de 2026 y 2027, 3.9 al cierre de 2028.
%                  Rango vigente tras la decision de sep-2026: 3.75-4.00.
%   DLA_CPI_RW   : CPI EE.UU., var. trimestral anualizada (%). 2026T3 estimado con
%                  CPI anual jul-sep (3.4, 3.4, 3.7); 2026T4 en adelante consistente
%                  con PCE general SEP (3.7 en 2026, 2.3 en 2027) + brecha CPI-PCE ~0.3.
%   L_GDP_RW_GAP : brecha EE.UU. (%), empalmada a la historia filtrada (2026T2 = -0.65)
%                  y cerrandose con el crecimiento SEP (2.3/2.4/2.2) vs. tendencia ~2.0.
% Nota: 2026T3 pasa a ser historia cuando se agregue el dato a data.csv (punto A2);
%       el bloque solo usa las fechas dentro de fcastrange.
if usar_escenario_externo
ext_rng = qq(2026,3):qq(2028,4);
ext.RS_RW        = tseries(ext_rng, [ 3.66  3.95  4.13  4.13  4.13  4.13  4.10  4.02  3.95  3.88]);
ext.DLA_CPI_RW   = tseries(ext_rng, [ 1.90  4.50  3.20  2.70  2.40  2.20  2.30  2.20  2.10  2.10]);
ext.L_GDP_RW_GAP = tseries(ext_rng, [-0.58 -0.50 -0.40 -0.30 -0.20 -0.10 -0.05  0.00  0.05  0.10]);

extvars = {'RS_RW', 'DLA_CPI_RW', 'L_GDP_RW_GAP'};
extshk  = {'SHK_RS_RW', 'SHK_DLA_CPI_RW', 'SHK_L_GDP_RW_GAP'};

for i = 1:numel(extvars)
    vals = ext.(extvars{i})(fcastrange);
    if any(isnan(vals))
        error('El escenario externo de %s no cubre todo el horizonte del pronostico.', extvars{i});
    end
    h.mean.(extvars{i})(fcastrange) = vals;
end

simplan = exogenize(simplan, fcastrange, extvars);
simplan = endogenize(simplan, fcastrange, extshk);
tuned_shk = [tuned_shk, extshk];
modo = 'EXT';
disp('Bloque externo: escenario ext (exogenizado).');
else
modo = 'AR';
disp('Bloque externo: ecuaciones AR del modelo.');
end

%% Pronostico de corto plazo (A3) -- condicionamientos domesticos del primer trimestre
% Solo informacion dura del trimestre en curso. NaN = no condicionar esa variable.
% Cada variable fijada libera el choque de su propia ecuacion.
ntf_rng = startfcast;
ntf.L_S     = 18.77;  % FIX promedio del trimestre (MXN/USD, nivel)
ntf.DLA_CPI = 4.4;  % INPC: var. t/t anualizada del trimestre (quincenas publicadas + supuesto)
ntf.DLA_GDP = NaN;  % PIB: var. t/t anualizada (IGAE + IOAE)
ntf.RS      = 6.25;  % Tasa objetivo Banxico, promedio del trimestre (% anual)
ntf.RS_RW   = 3.88;  % Fed funds efectiva (EFFR), promedio del trimestre (% anual)
ntfmap = {'L_S',     'SHK_L_S'; ...
          'DLA_CPI', 'SHK_DLA_CPI'; ...
          'DLA_GDP', 'SHK_L_GDP_GAP'; ...
          'RS',      'SHK_RS'; ...
          'RS_RW',   'SHK_RS_RW'};

for i = 1:size(ntfmap,1)
    v   = ntfmap{i,1};
    val = ntf.(v);
    if isnan(val)
        continue
    end
    if strcmp(v,'L_S')
        val = 100*log(val);   % el modelo trabaja en 100*log
    end
    h.mean.(v)(ntf_rng) = val;
    simplan   = exogenize(simplan, ntf_rng, {v});
    simplan   = endogenize(simplan, ntf_rng, ntfmap(i,2));
    tuned_shk = [tuned_shk, ntfmap(i,2)]; %#ok<AGROW>
end
if any(~isnan([ntf.L_S, ntf.DLA_CPI, ntf.DLA_GDP, ntf.RS, ntf.RS_RW]))
    modo = [modo '_A3'];   % el PDF indica que hubo condicionamiento de corto plazo
end

%% make a forecast
s = jforecast(m, h, fcastrange, 'plan', simplan, 'anticipate', true);

%% Verificacion: choques implicitos por los condicionamientos
% Un valor mayor a ~2 desviaciones estandar indica un supuesto dificil de
% reconciliar con el modelo: revisar el dato o el supuesto antes de publicar.
disp('Choques implicitos por condicionamientos (max |choque| / std):');
if isempty(tuned_shk)
    disp('  (ninguno: pronostico sin condicionamientos)');
end
for i = 1:numel(tuned_shk)
    e = s.mean.(tuned_shk{i})(fcastrange);
    fprintf('  %-18s %6.2f\n', tuned_shk{i}, max(abs(e))/p.(['std_' tuned_shk{i}]));
end

s.mean = dbextend(h.mean, s.mean);
s.std = dbextend(h.std, s.std);

%%
dbsave(s.mean,'results/baseline.csv');
save('results/forecast_base.mat', 's', 'startfcast', 'endfcast');

%% Graphs and Tables
Tablerng = startfcast-3:startfcast+11;
Plotrng = startfcast-5:startfcast+11;
Histrng = startfcast-5:startfcast-1;

% Specify country and units for exchange rate
country = 'Baseline';
exchange = 'MXN/USD';

% Report
x = Report.new('Baseline');
x.isLegacy = true;

% Figures
sty = struct();
sty.line.linewidth = 1.5;
sty.line.linestyle = {'-';'--';':'};
sty.axes.box = 'off';
sty.legend.location = 'Best';
sty.legend.Box = 'off';

band_probs = [0.9 0.6 0.3];
x.figure('Forecast - Main Indicators', 'subplot', [3,2], 'style', sty, 'range', Plotrng, 'dateformat', 'YYYY:P');
x.graph('Inflation, yoy in %');
x.fanchart('', s.mean.D4L_CPI, s.std.D4L_CPI, band_probs);
% x.highlight('', Histrng);
x.graph('Nominal interest rate, %');
x.fanchart('', s.mean.RS , s.std.RS, band_probs);
x.graph('Real GDP, yoy in %');
x.fanchart('', s.mean.D4L_GDP, s.std.D4L_GDP, band_probs);
x.graph('Nominal exchange rate depreciation, yoy %');
x.fanchart('', s.mean.D4L_S, s.std.D4L_S, band_probs);


x.figure('Forecast - Main Indicators', 'subplot', [3,2], 'style', sty, 'range', Plotrng, 'dateformat', 'YYYY:P');

x.graph('Inflation, %', 'legend', true);
x.series('q-o-q', s.mean.DLA_CPI);
x.series('y-o-y', s.mean.D4L_CPI);
x.series('Target', s.mean.D4L_CPI_TAR);
x.vline('', startfcast-1);

x.graph('Nominal Interest Rate, % p.a.', 'legend', false);
x.series('', s.mean.RS);
x.vline('', startfcast-1);

x.graph('Nominal Exchange Rate Deprec., %', 'legend', true);
x.series('q-o-q', s.mean.DLA_S);
x.series('y-o-y', (s.mean.L_S - s.mean.L_S{-4}));
x.vline('', startfcast-1);

x.graph('Real exchange rate gap, %', 'legend', false);
x.series('', s.mean.L_Z_GAP);
x.vline('', startfcast-1);

x.graph('Output Gap, %', 'legend', false, 'zeroline', true);
x.series('', s.mean.L_GDP_GAP);
x.vline('', startfcast-1);

x.graph('Monetary Conditions, %', 'legend', true, 'zeroline', true);
x.series('MCI', s.mean.MCI);
x.series('RIR gap', s.mean.RR_GAP );
x.series('RER gap', s.mean.L_Z_GAP);
x.vline('', startfcast-1);

% x.graph(['Nominal Exchange Rate - ' exchange], 'legend', false);
% x.series('', exp(s.mean.L_S/100));
% x.vline('', startfcast-1);
% 
x.pagebreak();

% Tables
TableOptions = {'range', Tablerng, 'vline', startfcast-1, 'decimal', 1, 'dateformat', 'YYYY:P',...
    'long', true, 'longfoot', '---continued', 'longfootposition', 'right'};

x.table('Forecast - Main Indicators', TableOptions{:});

x.subheading('');
  x.series('CPI ', s.mean.D4L_CPI, 'units', '% (y-o-y)');
  x.series('', s.mean.DLA_CPI, 'units', '% (q-o-q)');
  x.series('Target', s.mean.D4L_CPI_TAR, 'units', '%');
x.subheading('');  
  x.series('Exchange Rate', exp(s.mean.L_S/100), 'units', exchange);
  x.series('', (s.mean.L_S-s.mean.L_S{-4}), 'units', '% (y-o-y)');
x.subheading('');
  x.series('GDP', s.mean.D4L_GDP, 'units', '% (y-o-y)');
x.subheading('');
  x.series('Interest Rate', s.mean.RS, 'units', '% p.a.');

x.subheading('');
x.subheading('Real Economy');
  x.series('Output Gap', s.mean.L_GDP_GAP, 'units', '%');
  x.series('GDP', s.mean.DLA_GDP, 'units', '% (q-o-q)');
  x.series('Potential GDP', s.mean.DLA_GDP_BAR, 'units', '% (q-o-q)');
  
x.subheading('');
x.subheading('Monetary Conditions');
  x.series('Monetary Conditions', s.mean.MCI, 'units', '%');
  x.series('Real Interest Rate Gap', s.mean.RR_GAP, 'units', 'p.p.');
  x.series('Real Exchange Rate Gap', s.mean.L_Z_GAP, 'units', '%');

%% Tabla adicional: variaciones porcentuales simples, no anualizadas
% Comparables con lo que publican INEGI y Banxico.
%   trimestral: 100*(exp((L_t - L_{t-1})/100) - 1)
%   anual:      100*(exp((L_t - L_{t-4})/100) - 1)
% Nota: el INPC del modelo esta desestacionalizado; la variacion anual es
% practicamente igual a la de la serie original.
pct_t = @(L) 100*(exp((L - L{-1})/100) - 1);   % variacion trimestral
pct_a = @(L) 100*(exp((L - L{-4})/100) - 1);   % variacion anual

x.pagebreak();
x.table('Indicadores en tasas no anualizadas', TableOptions{:});

x.subheading('Inflacion (INPC)');
  x.series('Trimestral', pct_t(s.mean.L_CPI), 'units', '% t/t');
  x.series('Anual',      pct_a(s.mean.L_CPI), 'units', '% a/a');
x.subheading('PIB real');
  x.series('Trimestral', pct_t(s.mean.L_GDP), 'units', '% t/t');
  x.series('Anual',      pct_a(s.mean.L_GDP), 'units', '% a/a');
x.subheading('Tipo de cambio (MXN/USD)');
  x.series('Trimestral', pct_t(s.mean.L_S), 'units', '% t/t');
  x.series('Anual',      pct_a(s.mean.L_S), 'units', '% a/a');
x.subheading('Inflacion Estados Unidos');
  x.series('Trimestral', pct_t(s.mean.L_CPI_RW), 'units', '% t/t');
  x.series('Anual',      pct_a(s.mean.L_CPI_RW), 'units', '% a/a');

x.pagebreak();
x.table('Forecast - Decompositions', TableOptions{:});

 
x.subheading('');
x.subheading('Headline Inflation');
  x.series('Headline Inflation', s.mean.DLA_CPI, 'units', '%');
  x.series('Lag', s.mean.a1*s.mean.DLA_CPI{-1}, 'units', 'p.p.');
  x.series('Expectations', (1-s.mean.a1)*s.mean.E_DLA_CPI, 'units', 'p.p.');
  x.series('RMC', s.mean.a2*s.mean.RMC, 'units', 'p.p.');
  x.series('RMC - Domestic', s.mean.a2*s.mean.a3*s.mean.L_GDP_GAP, 'units', 'p.p.');
  x.series('RMC - Imported', s.mean.a2*(1-s.mean.a3)*s.mean.L_Z_GAP, 'units', 'p.p.');
  x.series('Shock', s.mean.SHK_DLA_CPI, 'units', 'p.p.');

x.subheading('');
x.subheading('Ouptut Gap Decomposition');
  x.series('Output Gap', s.mean.L_GDP_GAP, 'units', '%');
  x.series('Lag', s.mean.b1*s.mean.L_GDP_GAP{-1}, 'units', 'p.p.');
  x.series('Monetary Conditions', -s.mean.b2*s.mean.MCI, 'units', 'p.p.');
  x.series('Real Interest Rate', -s.mean.b2*s.mean.b4*s.mean.RR_GAP, 'units', 'p.p.');
  x.series('Real Exchange Rate', -s.mean.b2*(1-s.mean.b4)*(-s.mean.L_Z_GAP), 'units', 'p.p.');
  x.series('Foreign Output Gap', s.mean.b3*s.mean.L_GDP_RW_GAP, 'units', 'p.p.');
  x.series('Shock', s.mean.SHK_L_GDP_GAP, 'units', 'p.p.');
  
x.subheading('');
x.subheading('Supply Side Assumptions');
  x.series('Potential Output', s.mean.DLA_GDP_BAR, 'units', '% (q-o-q)');
  x.series('', (s.mean.L_GDP_BAR-s.mean.L_GDP_BAR{-4}), 'units', '% (y-o-y)');
  x.subheading('');
  x.series('Eq. Real Interest Rate', s.mean.RR_BAR, 'units', '%');
  x.subheading('');
  x.series('Eq. Real Exchange Rate', s.mean.DLA_Z_BAR, 'units', '% (q-o-q)');
  x.series('', (s.mean.L_Z_BAR-s.mean.L_Z_BAR{-4}), 'units', '% (y-o-y)'); 
  
x.pagebreak();
x.table('Forecast - Policy Decomposition', TableOptions{:});

x.subheading('Interest Rate Decomposition');
  x.series('Interest Rate', s.mean.RS, 'units', '% p.a.');
  x.series('Lag', s.mean.g1*s.mean.RS{-1}, 'units', 'p.p.');
  x.series('Neutral Rate', (1-s.mean.g1)*s.mean.RSNEUTRAL, 'units', 'p.p.');
  x.series('Expected Inflation DEv.', (1-s.mean.g1)*s.mean.g2*(s.mean.E_DLA_CPI - s.mean.D4L_CPI_TAR{+4}), 'units', 'p.p.');
  x.series('Output Gap', (1-s.mean.g1)*s.mean.g3*s.mean.L_GDP_GAP, 'units', 'p.p.');
  x.series('Residual', s.mean.SHK_RS, 'units', 'p.p.');

x.subheading('');
x.subheading('Monetary Conditions Decomposition');
  x.series('Monetary Conditions', s.mean.MCI, 'units', '%');
  x.series('Real Interest Rate Gap', s.mean.b4*s.mean.RR_GAP, 'units', 'p.p.');
  x.series('Real Exchange Rate Gap', (1-s.mean.b4)*(-s.mean.L_Z_GAP), 'units', 'p.p');
  
x.table('Forecast - Foreign Variables', TableOptions{:});

x.subheading('Estados Unidos');
  x.series('Inflation', s.mean.DLA_CPI_RW, 'units', '% (q-o-q)');
  x.series('Interest Rate', s.mean.RS_RW, 'units', '% p.a.');
  x.series('Output Gap', s.mean.L_GDP_RW_GAP, 'units', '%');

x.pagebreak();
x.table('Structural shocks', TableOptions{:});
x.series('Shock: Output gap (demand)', s.mean.SHK_L_GDP_GAP);
x.series('Shock: CPI inflation (cost-push)', s.mean.SHK_DLA_CPI);
x.series('Shock: Exchange rate (UIP)', s.mean.SHK_L_S);
x.series('Shock: Interest rate (monetary policy)', s.mean.SHK_RS);
x.series('Shock: Inflation target', s.mean.SHK_D4L_CPI_TAR);
x.series('Shock: Real interest rate', s.mean.SHK_RR_BAR);
x.series('Shock: Real exchange rate depreciation', s.mean.SHK_DLA_Z_BAR);
x.series('Shock: Potential GDP growth', s.mean.SHK_DLA_GDP_BAR);
x.series('Shock: Foreign output gap', s.mean.SHK_L_GDP_RW_GAP );
x.series('Shock: Foreign nominal interest rate', s.mean.SHK_RS_RW);
x.series('Shock: Foreign inflation', s.mean.SHK_DLA_CPI_RW);
x.series('Shock: Foreign real interest rate', s.mean.SHK_RR_RW_BAR);

x.publish(['results/Forecast_' modo], 'display', false);
disp('Done!');