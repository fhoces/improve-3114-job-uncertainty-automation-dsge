function p = params()
% Printed parameter values of Leduc and Liu (2020), FRBSF WP 2020-19, with their place in the paper.
% Only values the paper prints are typed here. Values the paper derives (mu, chi, G_bar) are computed in steady_state.m.

% Table 1 (page 25), calibrated parameters
p.beta    = 0.99;    % subjective discount factor
p.phi     = 0.25;    % unemployment benefit
p.alpha   = 0.50;    % elasticity of matching function
p.delbar  = 0.10;    % job separation rate (mean)
p.rho_o   = 0.03;    % automation obsolescence rate
p.kappa   = 0.1068;  % vacancy posting cost: Table 1 value (the text, page 15, prints 0.0918); choice C1 of log/frozen.txt
p.b       = 0.50;    % Nash bargaining weight
p.eta_v   = 1;       % shape of vacancy creation cost distribution
p.eta_a   = 1;       % shape of automation cost distribution
p.kappa_a = 0.98;    % flow cost of automated production
p.Zbar    = 1;       % mean neutral technology
p.zlbar   = 1;       % mean worker-specific productivity
p.zabar   = 1;       % mean automation-specific productivity
p.epsilon = 11;      % elasticity of substitution between retail goods
p.phi_pi  = 1.5;     % Taylor rule coefficient on inflation
p.phi_u   = 0.5;     % Taylor rule coefficient on the unemployment gap
p.GY      = 0.2;     % steady-state share of government spending in output

% Section III.1 (pages 14-15), steady-state targets
p.Ubar    = 0.059;   % steady-state unemployment rate
p.qv      = 0.71;    % steady-state job filling rate per quarter

% Table 2 (page 26), posterior means
p.ebar    = 2.1425;  % scale of vacancy creation cost
p.xbar    = 1.1534;  % scale of robot adoption cost
p.gamma_c = 0.1106;  % habit persistence
p.Omega_p = 26.8645; % price adjustment cost
p.gamma_p = 0.1789;  % dynamic inflation indexation
p.rho_z   = 0.9725;  p.sig_z   = 0.0103;   % neutral technology
p.rho_th  = 0.9161;  p.sig_th  = 0.0018;   % discount factor
p.rho_d   = 0.9296;  p.sig_d   = 0.0453;   % job separation
p.rho_a   = 0.9284;  p.sig_a   = 0.0304;   % automation-specific technology
p.rho_g   = 0.9815;  p.sig_g   = 0.0329;   % government spending
p.rho_r   = 0.8606;  p.sig_r   = 0.0023;   % interest-rate smoothing, monetary policy shock

% Section IV (page 19), the pandemic shocks to worker productivity (eqs. 50 and 51)
p.rho_l   = 0.9725;  % persistence of the first-moment shock
p.sigl_bar= 0.0103;  % mean volatility of the first-moment shock
p.rho_sig = 0.95;    % persistence of the uncertainty shock
p.sig_sig = 0.01;    % standard deviation of the innovation to log uncertainty

% Not printed (choice C6 of log/frozen.txt): steady-state gross quarterly inflation
p.pibar   = 1;
end
