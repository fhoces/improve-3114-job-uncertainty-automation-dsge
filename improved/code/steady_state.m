function [s, p] = steady_state(p, beta_in_qa)
% Deterministic steady state of the model, following Section III.1 (pages 14-15) of the paper and the
% equilibrium conditions of Appendix B. Returns the steady state s and the parameters p with the derived
% values (mu, chi, G_bar) added. beta_in_qa = true uses the text's formula for q^a with an extra beta
% (choice C3 of log/frozen.txt: false is the frozen choice; true is used only by the planted-error test).
if nargin < 2, beta_in_qa = false; end
s.N   = 1 - p.Ubar;
s.U   = p.Ubar;
s.m   = p.delbar * s.N;                       % hiring = separations
s.u   = 1 - (1 - p.delbar) * s.N;             % job seekers, eq. A20
s.qu  = s.m / s.u;                            % eq. A17
s.qv  = p.qv;
s.v   = s.m / s.qv;                           % eq. A18
p.mu  = s.m / (s.u^p.alpha * s.v^(1 - p.alpha));   % eq. A16
s.pm  = (p.epsilon - 1) / p.epsilon;          % eq. A33 at the steady state
s.Ja  = s.pm * p.Zbar * p.zabar * (1 - p.kappa_a) / (1 - (1 - p.rho_o) * p.beta);   % eq. A24
if beta_in_qa
  s.qa = s.Ja / (p.xbar + p.beta * p.ebar * (1 - s.qv) * s.v);
else
  s.qa = s.Ja / (p.xbar + p.ebar * (1 - s.qv) * s.v);
end
s.xs  = p.xbar * s.qa^(1 / p.eta_a);          % eq. A28 inverted
s.Jv  = s.Ja - s.xs;                          % eq. A27
s.eta = (s.Jv / p.ebar)^p.eta_v;              % eq. A29
s.A   = s.qa * (1 - s.qv) * s.v / p.rho_o;    % eq. A23
s.Y   = p.Zbar * (p.zlbar * s.N + p.zabar * s.A);   % eq. A30
p.Gbar = p.GY * s.Y;                          % Table 1, G/Y = 0.2
s.G   = p.Gbar;
s.kappa_rule = 0.01 * s.Y / s.v;              % the text's rule kappa*v = 0.01*Y (a check only)
% eq. A25 solved for J^e
s.Je  = (s.Jv + p.kappa - (1 - s.qv) * p.beta * ((1 - s.qa) * s.Jv + s.qa * s.Ja)) / s.qv;
% eq. A26 solved for the wage
s.w   = s.pm * p.Zbar * p.zlbar + p.beta * ((1 - p.delbar) * s.Je + p.delbar * s.Jv) - s.Je;
% eq. A31 solved for consumption (no price adjustment cost at the steady state)
s.C   = s.Y - s.G - p.kappa * s.v - p.kappa_a * p.Zbar * p.zabar * s.A ...
        - p.eta_a / (1 + p.eta_a) * s.qa * s.xs * (1 - s.qv) * s.v ...
        - p.eta_v / (1 + p.eta_v) * s.eta * s.Jv;
s.Lam = (1 - p.beta * p.gamma_c) / ((1 - p.gamma_c) * s.C);   % eq. A14
% eq. A32 solved for chi
bb    = p.b / (1 - p.b);
p.chi = s.Lam * (s.w - p.phi - bb * (s.Je - s.Jv) * (1 - p.beta * (1 - s.qu) * (1 - p.delbar)));
s.pi  = p.pibar;
s.R   = p.pibar / p.beta;                     % eq. A15
s.AY  = s.A / s.Y;
end
