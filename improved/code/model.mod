// The New Keynesian model with automation and labor market frictions of Leduc and Liu (2020), FRBSF WP 2020-19,
// written from Section II, Appendix B (equations A14 to A33 and the Taylor rule) and Section IV (eqs. 50, 51).
// Written by the census project; the authors' own Dynare file is not published.
// Switches (set by code/run_model.m through -D on the command line):
//   AUTOMATION = 1 benchmark; 0 the model without automation of Figure 3 (choice C11 of log/frozen.txt)
//   NATFLEX    = 1 U*_t from a flexible-price copy of the model (choice C4); 0 U*_t = steady-state U (diagnostic)
@#ifndef AUTOMATION
@#define AUTOMATION = 1
@#endif
@#ifndef NATFLEX
@#define NATFLEX = 1
@#endif
// SIGLEVEL = 0 eq. 51 as printed (log of the volatility); 1 a diagnostic after the miss: the volatility in levels
@#ifndef SIGLEVEL
@#define SIGLEVEL = 0
@#endif
@#if NATFLEX
@#define BLOCKS = ["", "_f"]
@#else
@#define BLOCKS = [""]
@#endif

var R PI PM
@#for s in BLOCKS
  C@{s} Y@{s} M@{s} UU@{s} V@{s} QU@{s} QV@{s} QA@{s} N@{s} U@{s} ETA@{s} JE@{s} JV@{s} JA@{s} W@{s} A@{s} XS@{s} LAM@{s}
@#endfor
  LZ LZA LTH LDEL LG LZL LSL;

varexo eZ eA eTH eDEL eG eR eL eS;

parameters beta phi alpha mu kappa b eta_v eta_a kappa_a chi epsilon phi_pi phi_u pibar Rbar Ubar
           xbar ebar gamma_c Omega_p gamma_p rho_o
           rho_z sig_z rho_th sig_th rho_d sig_d delbar rho_a sig_a rho_g sig_g Gbar rho_r sig_r
           rho_l sigl_bar rho_sig sig_sig
           ss_C ss_Y ss_M ss_UU ss_V ss_QU ss_QV ss_QA ss_N ss_U ss_ETA ss_JE ss_JV ss_JA ss_W ss_A ss_XS ss_LAM ss_PM;

@#include "values.inc"

model;
// exogenous processes (eqs. 2, 12, 13, 19, 39, 50, 51); all innovations are standard normal
LZ   = rho_z * LZ(-1) + sig_z * eZ;
LZA  = rho_a * LZA(-1) + sig_a * eA;
LTH  = rho_th * LTH(-1) + sig_th * eTH;
LDEL = (1 - rho_d) * log(delbar) + rho_d * LDEL(-1) + sig_d * eDEL;
LG   = (1 - rho_g) * log(Gbar) + rho_g * LG(-1) + sig_g * eG;
@#if SIGLEVEL
LZL  = rho_l * LZL(-1) + LSL * eL;
LSL  = (1 - rho_sig) * sigl_bar + rho_sig * LSL(-1) + sig_sig * eS;
@#else
LZL  = rho_l * LZL(-1) + exp(LSL) * eL;
LSL  = (1 - rho_sig) * log(sigl_bar) + rho_sig * LSL(-1) + sig_sig * eS;
@#endif

@#for s in BLOCKS
// (1) marginal utility of consumption, A14
LAM@{s} = 1 / (C@{s} - gamma_c * C@{s}(-1)) - beta * exp(LTH(+1)) * gamma_c / (C@{s}(+1) - gamma_c * C@{s});
// (3) matching function, A16
M@{s} = mu * UU@{s}^alpha * V@{s}^(1 - alpha);
// (4) job finding rate, A17
QU@{s} = M@{s} / UU@{s};
// (5) vacancy filling rate, A18
QV@{s} = M@{s} / V@{s};
// (6) employment, A19
N@{s} = (1 - exp(LDEL)) * N@{s}(-1) + M@{s};
// (7) job seekers, A20
UU@{s} = 1 - (1 - exp(LDEL)) * N@{s}(-1);
// (8) unemployment, A21
U@{s} = 1 - N@{s};
// (9) vacancies, A22 (choice C2)
V@{s} = (1 - QV@{s}(-1)) * (1 - QA@{s}) * V@{s}(-1) + exp(LDEL) * N@{s}(-1) + ETA@{s};
@#if AUTOMATION
// (10) automation stock, A23
A@{s} = (1 - rho_o) * A@{s}(-1) + (1 - QV@{s}(-1)) * QA@{s} * V@{s}(-1);
@#else
A@{s} = ss_A;
@#endif
@#if s == ""
@#define PMX = "PM"
@#else
@#define PMX = "ss_PM"
@#endif
@#if AUTOMATION
// (11) automation value, A24
JA@{s} = @{PMX} * exp(LZ) * exp(LZA) * (1 - kappa_a) + (1 - rho_o) * beta * exp(LTH(+1)) * LAM@{s}(+1) / LAM@{s} * JA@{s}(+1);
@#else
JA@{s} = ss_JA;
@#endif
// (12) vacancy value, A25
JV@{s} = -kappa + QV@{s} * JE@{s} + (1 - QV@{s}) * beta * exp(LTH(+1)) * LAM@{s}(+1) / LAM@{s} * ((1 - QA@{s}(+1)) * JV@{s}(+1) + QA@{s}(+1) * JA@{s}(+1));
// (13) employment value, A26
JE@{s} = @{PMX} * exp(LZ) * exp(LZL) - W@{s} + beta * exp(LTH(+1)) * LAM@{s}(+1) / LAM@{s} * ((1 - exp(LDEL(+1))) * JE@{s}(+1) + exp(LDEL(+1)) * JV@{s}(+1));
@#if AUTOMATION
// (14) automation threshold, A27
XS@{s} = JA@{s} - JV@{s};
// (15) robot adoption, A28
QA@{s} = (XS@{s} / xbar)^eta_a;
@#else
XS@{s} = ss_XS;
QA@{s} = ss_QA;
@#endif
// (16) vacancy creation, A29
ETA@{s} = (JV@{s} / ebar)^eta_v;
// (17) output, A30
Y@{s} = exp(LZ) * exp(LZL) * N@{s} + exp(LZ) * exp(LZA) * A@{s};
// (18) resource constraint, A31 (the flexible-price copy has no price adjustment cost)
Y@{s} = C@{s} + exp(LG) + kappa * V@{s} + kappa_a * exp(LZ) * exp(LZA) * A@{s}
        + eta_a / (1 + eta_a) * QA@{s} * XS@{s} * (1 - QV@{s}(-1)) * V@{s}(-1)
        + eta_v / (1 + eta_v) * ETA@{s} * JV@{s}
@#if s == ""
        + Omega_p / 2 * (PI / (PI(-1)^gamma_p * pibar^(1 - gamma_p)) - 1)^2 * Y
@#endif
        ;
// (19) Nash bargaining wage, A32
b / (1 - b) * (JE@{s} - JV@{s}) = W@{s} - phi - chi / LAM@{s}
        + beta * exp(LTH(+1)) * LAM@{s}(+1) / LAM@{s} * (1 - QU@{s}(+1)) * (1 - exp(LDEL(+1))) * b / (1 - b) * (JE@{s}(+1) - JV@{s}(+1));
@#endfor

// (2) bond Euler equation, A15
1 = beta * exp(LTH(+1)) * LAM(+1) / LAM * R / PI(+1);
// (20) Phillips curve with dynamic indexation, A33 (Lambda_{t+i} read as Lambda_{t+1}, choice C6)
PM = (epsilon - 1) / epsilon + Omega_p / epsilon * ( PI / (PI(-1)^gamma_p * pibar^(1 - gamma_p)) * (PI / (PI(-1)^gamma_p * pibar^(1 - gamma_p)) - 1)
     - beta * exp(LTH(+1)) * LAM(+1) / LAM * Y(+1) / Y * PI(+1) / (PI^gamma_p * pibar^(1 - gamma_p)) * (PI(+1) / (PI^gamma_p * pibar^(1 - gamma_p)) - 1) );
// (21) Taylor rule, eq. 37 (choices C4 and C5)
@#if NATFLEX
R / Rbar = (R(-1) / Rbar)^rho_r * ((PI / pibar)^phi_pi * (U / U_f)^(-phi_u / 4))^(1 - rho_r) * exp(sig_r * eR);
@#else
R / Rbar = (R(-1) / Rbar)^rho_r * ((PI / pibar)^phi_pi * (U / Ubar)^(-phi_u / 4))^(1 - rho_r) * exp(sig_r * eR);
@#endif
end;

steady_state_model;
R = Rbar; PI = pibar; PM = ss_PM;
@#for s in BLOCKS
C@{s} = ss_C; Y@{s} = ss_Y; M@{s} = ss_M; UU@{s} = ss_UU; V@{s} = ss_V; QU@{s} = ss_QU; QV@{s} = ss_QV; QA@{s} = ss_QA; N@{s} = ss_N;
U@{s} = ss_U; ETA@{s} = ss_ETA; JE@{s} = ss_JE; JV@{s} = ss_JV; JA@{s} = ss_JA; W@{s} = ss_W; A@{s} = ss_A; XS@{s} = ss_XS; LAM@{s} = ss_LAM;
@#endfor
LZ = 0; LZA = 0; LTH = 0; LDEL = log(delbar); LG = log(Gbar); LZL = 0;
@#if SIGLEVEL
LSL = sigl_bar;
@#else
LSL = log(sigl_bar);
@#endif
end;

shocks;
var eZ; stderr 1; var eA; stderr 1; var eTH; stderr 1; var eDEL; stderr 1;
var eG; stderr 1; var eR; stderr 1; var eL; stderr 1; var eS; stderr 1;
end;

steady;
@#ifndef ORDER
@#define ORDER = 3
@#endif
stoch_simul(order = @{ORDER}, irf = 0, periods = 0, noprint, nomoments, nocorr, nofunctions, nograph);
