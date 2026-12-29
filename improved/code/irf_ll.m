function [irf, names] = irf_ll(M_, options_, oo_, seed, shock, size_sd, nburn, nkeep, H, order)
% Impulse responses by the procedure of Leduc and Liu (2015, footnote 9), after Fernandez-Villaverde et al. (2011):
% simulate nburn+nkeep periods from the deterministic steady state with all shocks drawn (standard normal innovations,
% the model scales them), drop the first nburn, take the mean of each variable over the last nkeep as the starting
% point, then run two simulations of H periods with no further shocks, one with the shock 'shock' of size_sd standard
% deviations in the first period. Response = 100 * (with / without - 1), in percent deviation, for every variable.
set_dynare_seed(seed);
ex = randn(nburn + nkeep, M_.exo_nbr);
y = simult_(M_, options_, oo_.dr.ys, oo_.dr, ex, order);
y0 = mean(y(:, nburn + 2:end), 2);
e0 = zeros(H, M_.exo_nbr);
e1 = e0; e1(1, strcmp(cellstr(M_.exo_names), shock)) = size_sd;
yb = simult_(M_, options_, y0, oo_.dr, e0, order);
ys = simult_(M_, options_, y0, oo_.dr, e1, order);
irf = 100 * (ys(:, 2:end) ./ yb(:, 2:end) - 1);
names = cellstr(M_.endo_names);
end
