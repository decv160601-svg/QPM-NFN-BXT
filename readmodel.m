function [m,p,mss] = readmodel()
% READMODEL  Parametrize, solve and check the QPM for Mexico.
%
% Calibration: L1 (December 2026).
% Criterion: values supported by published literature for Mexico or by the
% IMF canonical QPM calibration. The original calibration value of each
% changed parameter is shown in brackets [ ].
%
% References:
%   [BIS22]  Aguilar, Cantu and Ramirez (2022), "It takes two: Fiscal and
%            monetary policy in Mexico", BIS Working Paper 1012.
%            Sample 2003Q1-2018Q4.
%   [AAMS21] Andre, Armijo, Medina and Sandoval (2021), "Policy mix in a small
%            open emerging economy with commodity prices", Banco de Mexico;
%            published in Latin American Journal of Central Banking 4(1), 2023.
%   [SRF08]  Sidaoui and Ramos-Francia (2008), as cited in AAMS21.
%   [CM09]   Castillo and Montoro (2009), as cited in AAMS21.
%   [FMI26]  IMF, Technical Notes and Manuals 2026/03, canonical QPM
%            calibration (based on Berg, Karam and Laxton 2006, IMF WP/06/81).
%   [BXN24]  Banco de Mexico, neutral rate range 1.8-3.6 (midpoint 2.7),
%            Quarterly Report Apr-Jun 2024.
%   [BXN26]  Banco de Mexico, Quarterly Report Jul-Sep 2026, Box 5: anchoring
%            regime of inflation expectations.

%% === Steady-state parameters ===

% Potential output growth (% pa). Pending review: BIS22 uses 2.4 for 2003-2018.
p.ss_DLA_GDP_BAR = 1.79;

% Domestic inflation target (% pa). Banco de Mexico permanent target.
p.ss_D4L_CPI_TAR = 3;

% Domestic neutral real interest rate (% pa). Consistent with BXN24 (1.8-3.6).
p.ss_RR_BAR = 2.6;

% Trend real exchange rate change (% pa; negative = real appreciation).
% Pending review (B.10): sample average real depreciation is about +0.2.
p.ss_DLA_Z_BAR = -0;

% Foreign (US) inflation target (% pa).
p.ss_DLA_CPI_RW = 2;

% US neutral real rate (r*) [0.3899, template]. Set to 1.2: FOMC SEP Sep-2026
% longer-run fed funds median 3.2 minus longer-run inflation 2.0. Consistent
% with LW/HLW (~1.0, NY Fed) and FRBSF medium-run r* (~1.5).
% Implied long-run MX risk premium: 2.6 - 1.2 - 0 = 1.4.
% Caveat: model uses US CPI, Fed target is PCE (CPI-PCE wedge ~0.3).
p.ss_RR_RW_BAR = 1.2;

%% === Behavioral parameters: calibration L1 ===

%-------- 1. Aggregate demand (IS curve)
% L_GDP_GAP = b1*L_GDP_GAP{-1} - b2*MCI + b3*L_GDP_RW_GAP + SHK_L_GDP_GAP;
% MCI       = b4*RR_GAP + (1-b4)*(- L_Z_GAP);

% Output gap persistence [0.7322]. Unchanged: total persistence similar to
% AAMS21 estimate (0.37 lagged + 0.32 forward); FMI26: 0.7.
p.b1 = 0.7322;

% Effect of monetary conditions on the output gap [0.3]. FMI26: 0.2.
% Long-run real-rate effect b2*b4/(1-b1) falls from 0.72 to 0.48;
% AAMS21 implies 0.12/(1-0.37-0.32) = 0.39.
p.b2 = 0.2;

% Effect of the US output gap [0.5]. FMI26: 0.3.
% Long-run effect b3/(1-b1) = 1.11, matching AAMS21: 0.35/(1-0.37-0.32) = 1.13.
p.b3 = 0.3;

% Weight of the real interest rate gap in the MCI [0.65]. Unchanged; FMI26: 0.7.
p.b4 = 0.65;

%-------- 2. Inflation (Phillips curve)
% DLA_CPI   = a1*DLA_CPI{-1} + (1-a1)*E_DLA_CPI + a2*RMC + SHK_DLA_CPI;
% E_DLA_CPI = a4*DLA_CPI{+1} + (1-a4)*D4L_CPI_TAR;
% RMC       = a3*L_GDP_GAP + (1-a3)*L_Z_GAP;

% Inflation persistence (backward-looking weight) [0.7614].
% SRF08 (via AAMS21): 0.33; BIS22 estimate: 0.30; FMI26: 0.5.
p.a1 = 0.33;

% Slope of the Phillips curve (pass-through of real marginal cost) [0.2975].
% Unchanged: BIS22 estimates 0.03 on non-annualized quarterly inflation
% (about 0.12 annualized), comparable with a2*a3.
p.a2 = 0.2975;

% Share of domestic costs in real marginal cost; (1-a3) drives exchange rate
% pass-through [0.5]. FMI26: 0.65. Low pass-through since 2001:
% Capistran, Ibarra and Ramos-Francia (2012); Cortes (2013).
p.a3 = 0.65;

% Anchoring of inflation expectations to the target (B.16).
% a4 = 1: no anchor; a4 = 0: expectations equal to the target.
% No published value for Mexico; kept at 1 pending support.
% BXN26 documents anchored long-term expectations since 2002.
p.a4 = 1;

%-------- 3. Monetary policy reaction function (forward-looking Taylor rule)
% RS = g1*RS{-1} + (1-g1)*(RSNEUTRAL + g2*(D4L_CPI{+4} - D4L_CPI_TAR{+4}) + g3*L_GDP_GAP) + SHK_RS;

% Interest rate smoothing [0.8]. CM09 (via AAMS21): 0.70; BIS22 estimate: 0.67.
p.g1 = 0.7;

% Response to expected inflation deviation [0.8]. CM09 (via AAMS21): 1.50;
% consistent with the Taylor principle.
p.g2 = 1.5;

% Response to the output gap [0.2]. BIS22 estimate: 0.34 (2003-2018);
% CM09: 0.10.
p.g3 = 0.34;

%-------- 4. Modified uncovered interest parity (UIP)
% L_S = (1-e1)*L_S{+1} + e1*(L_S{-1} + 2/4*(D4L_CPI_TAR - ss_DLA_CPI_RW + DLA_Z_BAR)) + (- RS + RS_RW + PREM)/4 + SHK_L_S;

% Weight of the backward-looking (adaptive) component [0.4].
% Unchanged: between FMI26 (0.2) and AAMS21 (about 0.49).
p.e1 = 0.4;

%-------- 5. Speed of convergence to steady state (trends and foreign block)
% Template values; pending review.

% Inflation target persistence.
% D4L_CPI_TAR = rho_D4L_CPI_TAR*D4L_CPI_TAR{-1} + (1-rho_D4L_CPI_TAR)*ss_D4L_CPI_TAR + SHK_D4L_CPI_TAR;
p.rho_D4L_CPI_TAR = 0.5;

% Persistence of trend variables (DLA_GDP_BAR, DLA_Z_BAR, RR_BAR, RR_RW_BAR).
% Example: DLA_Z_BAR = rho_DLA_Z_BAR*DLA_Z_BAR{-1} + (1-rho_DLA_Z_BAR)*ss_DLA_Z_BAR + SHK_DLA_Z_BAR;
p.rho_DLA_Z_BAR   = 0.8;
p.rho_DLA_GDP_BAR = 0.8;
p.rho_RR_BAR      = 0.8;
p.rho_RR_RW_BAR   = 0.8;

% US output gap persistence.
% L_GDP_RW_GAP = rho_L_GDP_RW_GAP*L_GDP_RW_GAP{-1} + SHK_L_GDP_RW_GAP;
p.rho_L_GDP_RW_GAP = 0.8;

% US policy rate and inflation persistence.
% RS_RW = rho_RS_RW*RS_RW{-1} + (1-rho_RS_RW)*(RR_RW_BAR + D4L_CPI_RW{+1}) + SHK_RS_RW;
% DLA_CPI_RW = rho_DLA_CPI_RW*DLA_CPI_RW{-1} + (1-rho_DLA_CPI_RW)*ss_DLA_CPI_RW + SHK_DLA_CPI_RW;
p.rho_RS_RW      = 0.8;
p.rho_DLA_CPI_RW = 0.8;

%% === Standard deviations of shocks (single source) ===
% Used by a03 (allocation of surprises in the Kalman filter) and a05
% (forecast uncertainty bands). Behavioral shocks set to filtered std
% (B.11: L1, COVID variance treatment, excl. 2020Q1-2021Q2).
% Trend shocks keep template values (smoothing choice).
p.std_SHK_L_GDP_GAP   = 1.2;   % [1.45] filtered std 1.17
p.std_SHK_DLA_GDP_BAR = 0.3;
p.std_SHK_DLA_CPI     = 1.5;   % [1.5 after B.11 step 1] ratio 1.08
p.std_SHK_D4L_CPI_TAR = 3;
p.std_SHK_L_S         = 3;     % ratio 1.01
p.std_SHK_RS          = 0.65;  % [1] filtered std 0.64
p.std_SHK_RR_BAR      = 0.5;
p.std_SHK_DLA_Z_BAR   = 0.5;
p.std_SHK_L_GDP_RW_GAP = 1;
p.std_SHK_RS_RW        = 1;
p.std_SHK_DLA_CPI_RW   = 2;
p.std_SHK_RR_RW_BAR    = 0.5;

%% === Read and solve the model ===
% 1) Read the equations in 'model.model' and assign all values in p.
m = model('model.model','linear=',true,'assign',p);

% 2) Solve for the reduced form (Blanchard-Kahn conditions are checked here).
m = solve(m);

% 3) Compute the steady state.
m = sstate(m);

%% === Information that can be extracted from the model object ===
% a) Steady-state values (returned as output).
mss = get(m,'sstate');

% b) Descriptions of variables and parameters.
desc = get(m,'desc'); %#ok<NASGU>

% c) Lists of names.
ynames = get(m,'yList'); %#ok<NASGU> % measurement variables
xnames = get(m,'xList'); %#ok<NASGU> % transition variables
enames = get(m,'eList'); %#ok<NASGU> % shocks
pnames = get(m,'pList'); %#ok<NASGU> % parameters

% d) Lists of equations.
yeqtn = get(m,'yEqtn'); %#ok<NASGU> % measurement equations
xeqtn = get(m,'xEqtn'); %#ok<NASGU> % transition equations

% e) Current standard deviations of shocks.
stdlist = get(m,'std'); %#ok<NASGU>

% f) Maximum lead and lag in the model.
maxlead = get(m,'maxLead'); %#ok<NASGU>
maxlag  = get(m,'maxLag'); %#ok<NASGU>

%% === Check the steady state ===
[flag,~,eqtn] = chksstate(m,'error',false);

if ~flag
  error('Equation fails to hold in steady state: "%s"\n', eqtn{:});
end

end