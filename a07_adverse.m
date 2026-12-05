%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Escenario Adverso (EA) - CNBV: deterioro del entorno economico
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Requiere correr antes a05_forecast.m (guarda results/forecast_base.mat).
%
% Metodo: el modelo es lineal, asi que
%     adverso = base + efecto de los choques adversos
% El efecto se calcula simulando SOLO los choques adversos en desviaciones
% (condiciones iniciales en cero). Los choques son sorpresas (no anticipados),
% como es estandar en pruebas de estres. Banxico y la Fed responden con sus
% reglas del modelo: no se les impone ninguna trayectoria.
%
% Calibracion de los choques (episodios de la muestra, choques filtrados del
% kalm_his base; ver bitacora F.2-F.4). Version moderada (v2):
%   Narrativa CNBV                           Choque              Episodio
%   Depreciacion por incertidumbre comercial SHK_L_S             2016T3-2017T2
%   Mayor inflacion (traspaso cambiario)     SHK_DLA_CPI         2016T3-2017T2 (mismo episodio)
%   Menor inversion y actividad              SHK_L_GDP_GAP       2016T3-2017T2
%   Fragmentacion: recesion moderada EE.UU.  SHK_L_GDP_RW_GAP    2008T3-2009T2 x 50%
%   Fragmentacion: aranceles/inflacion EUA   SHK_DLA_CPI_RW      2021T4-2022T2 x 50%
%   Fed restrictiva                          endogena (regla Fed responde a inflacion EUA)
%   Politica monetaria restrictiva Banxico   endogena (regla de Taylor)
% Nota: el episodio 2016-17 se replica completo (choques cambiario, de costos
% y de demanda) para que el traspaso del modelo reproduzca la inflacion
% observada; los costos de 2008 (v1) se retiraron por duplicar la inflacion.
% Nota: la "reduccion en margen entre tasas" de la narrativa CNBV se interpreta
% como detonante de la depreciacion; en el escenario el diferencial se amplia
% porque Banxico responde con politica restrictiva.

%% Housekeeping
clearvars
close all
addpath utils

%% Modelo y pronostico base
[m, p, mss] = readmodel();
m = assign(m, p);
m = solve(m);

load('results/forecast_base.mat', 's', 'startfcast', 'endfcast');
base       = s.mean;
fcastrange = startfcast:endfcast;
t0         = qq(2027,1);          % inicio del escenario (horizonte CNBV 2027-2028)

%% Choques adversos (en unidades del modelo, por trimestre desde t0)
% Version moderada: episodio 2016-17 replicado completo (incluye sus choques
% de costos), sin costos de 2008, inflacion EUA al 50% (arancel < pandemia).
adv = struct();
adv.SHK_L_S          = [5.11 7.81 7.28 -0.39];              % 2016T3-2017T2
adv.SHK_DLA_CPI      = [-1.85 -2.60 0.72 -0.50];            % 2016T3-2017T2 (mismo episodio)
adv.SHK_L_GDP_GAP    = [-1.25 0.06 -0.45 -0.54];           % 2016T3-2017T2
adv.SHK_L_GDP_RW_GAP = 0.5*[-0.87 -2.72 -2.13 -1.44];       % 2008T3-2009T2, 50%
adv.SHK_DLA_CPI_RW   = 0.5*[3.16 1.41 1.93];                % 2021T4-2022T2, 50%

%% Efecto de los choques: simulacion en desviaciones desde cero
simrng = startfcast:endfcast;
z = zerodb(m, simrng(1)-4:endfcast);
shk = fieldnames(adv);
disp('Choques adversos (max |choque| / std):');
for i = 1:numel(shk)
    v   = adv.(shk{i});
    rng = t0 : t0 + numel(v) - 1;
    z.(shk{i})(rng) = v(:);
    fprintf('  %-18s %6.2f\n', shk{i}, max(abs(v))/p.(['std_' shk{i}]));
end
e = simulate(m, z, simrng, 'deviation', true, 'anticipate', false);

%% Adverso = base + efecto
a = base;
vars = fieldnames(e);
for i = 1:numel(vars)
    if isfield(base, vars{i}) && isa(base.(vars{i}), 'tseries') && isa(e.(vars{i}), 'tseries')
        a.(vars{i})(simrng) = base.(vars{i})(simrng) + e.(vars{i})(simrng);
    end
end

dbsave(a, 'results/adverso.csv');
save('results/forecast_adverso.mat', 'a', 'base', 'adv', 'startfcast', 'endfcast');

%% Reporte: base vs adverso
pct_a = @(L) 100*(exp((L - L{-4})/100) - 1);   % variacion anual simple
Tablerng = startfcast-3:endfcast;
Plotrng  = startfcast-5:endfcast;

x = Report.new('Escenario Adverso vs Base');
x.isLegacy = true;

sty = struct();
sty.line.linewidth = 1.5;
sty.line.linestyle = {'-';'--'};
sty.axes.box = 'off';
sty.legend.location = 'Best';
sty.legend.Box = 'off';

x.figure('Base vs Adverso', 'subplot', [3,2], 'style', sty, 'range', Plotrng, 'dateformat', 'YYYY:P');
x.graph('Inflacion a/a, %', 'legend', true);
  x.series('Base', base.D4L_CPI);  x.series('Adverso', a.D4L_CPI);  x.vline('', startfcast-1);
x.graph('Tasa de politica, %', 'legend', false);
  x.series('Base', base.RS);       x.series('Adverso', a.RS);       x.vline('', startfcast-1);
x.graph('PIB real a/a, %', 'legend', false);
  x.series('Base', pct_a(base.L_GDP)); x.series('Adverso', pct_a(a.L_GDP)); x.vline('', startfcast-1);
x.graph('Tipo de cambio MXN/USD', 'legend', false);
  x.series('Base', exp(base.L_S/100)); x.series('Adverso', exp(a.L_S/100)); x.vline('', startfcast-1);
x.graph('Brecha del producto, %', 'legend', false, 'zeroline', true);
  x.series('Base', base.L_GDP_GAP); x.series('Adverso', a.L_GDP_GAP); x.vline('', startfcast-1);
x.graph('Tasa Fed y diferencial, %', 'legend', true);
  x.series('Fed base', base.RS_RW); x.series('Fed adverso', a.RS_RW);
  x.series('Diferencial adverso', a.RS - a.RS_RW); x.vline('', startfcast-1);

x.pagebreak();
TableOptions = {'range', Tablerng, 'vline', startfcast-1, 'decimal', 1, 'dateformat', 'YYYY:P', ...
    'long', true, 'longfoot', '---continued', 'longfootposition', 'right'};
x.table('Base vs Adverso', TableOptions{:});
x.subheading('Inflacion (INPC, a/a %)');
  x.series('Base', pct_a(base.L_CPI), 'units', '%');
  x.series('Adverso', pct_a(a.L_CPI), 'units', '%');
x.subheading('PIB real (a/a %)');
  x.series('Base', pct_a(base.L_GDP), 'units', '%');
  x.series('Adverso', pct_a(a.L_GDP), 'units', '%');
x.subheading('Tasa de politica (% anual)');
  x.series('Base', base.RS, 'units', '%');
  x.series('Adverso', a.RS, 'units', '%');
x.subheading('Tipo de cambio (MXN/USD)');
  x.series('Base', exp(base.L_S/100), 'units', 'nivel');
  x.series('Adverso', exp(a.L_S/100), 'units', 'nivel');
x.subheading('Brecha del producto (%)');
  x.series('Base', base.L_GDP_GAP, 'units', '%');
  x.series('Adverso', a.L_GDP_GAP, 'units', '%');
x.subheading('Estados Unidos');
  x.series('Brecha EUA adverso', a.L_GDP_RW_GAP, 'units', '%');
  x.series('Inflacion EUA a/a adverso', pct_a(a.L_CPI_RW), 'units', '%');
  x.series('Fed adverso', a.RS_RW, 'units', '%');
  x.series('Diferencial Banxico-Fed adverso', a.RS - a.RS_RW, 'units', 'p.p.');

x.publish('results/Forecast_Adverso', 'display', false);
disp('Listo: results/Forecast_Adverso.pdf, results/adverso.csv');