function run_model(code_dir, out_dir, dynare_root, variant)
% Solve the model at third order with Dynare and compute the impulse responses to a job uncertainty shock
% by the procedure of Leduc and Liu (2015, footnote 9), as frozen in log/frozen.txt (choices C1 to C12).
% variant: 'main' (frozen run), or a diagnostic name (see below). Writes CSV files to out_dir.
if nargin < 4, variant = 'main'; end
global M_ options_ oo_
addpath(fullfile(dynare_root, 'matlab'));
addpath(code_dir);
work = fullfile(out_dir, ['work_' variant]);
if ~exist(work, 'dir'), mkdir(work); end
old = cd(work);
cleanup = onCleanup(@() cd(old));

p = params();
beta_in_qa = false; natflex = 1; order = 3; siglevel = 0; pruning = 1;   % pruning: see the dated addition to log/frozen.txt
 seeds = {'default'}; sign_sig = 1;
switch variant
  case 'main'
  case 'kappa0918',  p.kappa = 0.0918;            % diagnostic: the text's value of kappa
  case 'natss',      natflex = 0;                  % diagnostic: U*_t = steady-state U
  case 'nopruning',  pruning = 0;                  % diagnostic: unpruned third-order simulation (diverges)
  case 'siglevel',   siglevel = 1;                 % diagnostic after the miss: eq. 51 with the volatility in levels
  case 'seeds',      seeds = num2cell(1:20);       % diagnostic: 20 other seeds
  case 'betaqa',     beta_in_qa = true;            % planted error T2
  case 'order1',     order = 1;                    % planted error T3
  case 'negshock',   sign_sig = -1;                % planted error T4
  otherwise, error('unknown variant %s', variant);
end

[s, p] = steady_state(p, false);
if beta_in_qa, [s, ~] = steady_state(p, true); end
write_values(fullfile(work, 'values.inc'), p, s);
% steady-state facts for the checks
fid = fopen(fullfile(out_dir, sprintf('steady_%s.csv', variant)), 'w');
fprintf(fid, 'name,value\nmu,%.10g\nchi,%.10g\nkappa_rule,%.10g\nAY,%.10g\nqa,%.10g\nv,%.10g\nY,%.10g\nkappa_used,%.10g\n', ...
        p.mu, p.chi, s.kappa_rule, s.AY, s.qa, s.v, s.Y, p.kappa);
fclose(fid);

models = {'bench', 1};
if strcmp(variant, 'main') || strcmp(variant, 'natss') || strcmp(variant, 'nopruning') || strcmp(variant, 'siglevel'), models(end+1, :) = {'noauto', 0}; end
for k = 1:size(models, 1)
  name = models{k, 1};
  copyfile(fullfile(code_dir, 'model.mod'), fullfile(work, [name '.mod']));
  eval(sprintf('dynare %s.mod -DAUTOMATION=%d -DNATFLEX=%d -DORDER=%d -DSIGLEVEL=%d noclearall nolog nopreprocessoroutput', name, models{k, 2}, natflex, order, siglevel));
  options_.pruning = logical(pruning);
  % check that the steady state solves the static model (Dynare also stops when it does not)
  res = max(abs(evaluate_static_model(oo_.steady_state, oo_.exo_steady_state, M_.params, M_, options_)));
  allirf = [];
  for j = 1:numel(seeds)
    [irf, names] = irf_ll(M_, options_, oo_, seeds{j}, 'eS', sign_sig, 2000, 96, 20, order);
    allirf(:, :, j) = irf;
  end
  write_irf(fullfile(out_dir, sprintf('irf_%s_%s.csv', variant, name)), names, allirf, seeds);
  fid = fopen(fullfile(out_dir, sprintf('ssres_%s_%s.txt', variant, name)), 'w'); fprintf(fid, '%.3e\n', res); fclose(fid);
end
end

function write_values(f, p, s)
fid = fopen(f, 'w');
names = {'beta','phi','alpha','mu','kappa','b','eta_v','eta_a','kappa_a','chi','epsilon','phi_pi','phi_u','pibar','xbar','ebar', ...
         'gamma_c','Omega_p','gamma_p','rho_o','rho_z','sig_z','rho_th','sig_th','rho_d','sig_d','delbar','rho_a','sig_a','rho_g', ...
         'sig_g','Gbar','rho_r','sig_r','rho_l','sigl_bar','rho_sig','sig_sig','Ubar'};
for i = 1:numel(names), fprintf(fid, '%s = %.17g;\n', names{i}, p.(names{i})); end
fprintf(fid, 'Rbar = %.17g;\n', s.R);
ssn = {'C','Y','m','u','v','qu','qv','qa','N','U','eta','Je','Jv','Ja','w','A','xs','Lam','pm'};
ssd = {'C','Y','M','UU','V','QU','QV','QA','N','U','ETA','JE','JV','JA','W','A','XS','LAM','PM'};
for i = 1:numel(ssn), fprintf(fid, 'ss_%s = %.17g;\n', ssd{i}, s.(ssn{i})); end
fclose(fid);
end

function write_irf(f, names, allirf, seeds)
fid = fopen(f, 'w');
fprintf(fid, 'seed,quarter');
fprintf(fid, ',%s', names{:}); fprintf(fid, '\n');
for j = 1:size(allirf, 3)
  sd = seeds{j}; if ischar(sd), sd = 0; end
  for t = 1:size(allirf, 2)
    fprintf(fid, '%d,%d', sd, t); fprintf(fid, ',%.10g', allirf(:, t, j)); fprintf(fid, '\n');
  end
end
fclose(fid);
end
