# Improvement report: Can pandemic-induced job uncertainty stimulate automation?

| | |
|---|---|
| Study | Can Pandemic-Induced Job Uncertainty Stimulate Automation? |
| Authors | Sylvain Leduc and Zheng Liu, 2020 |
| Version used | Federal Reserve Bank of San Francisco Working Paper 2020-19, May 2020, https://doi.org/10.24148/wp2020-19 |
| Census score before | 2 of 6: method described in detail (all equations, parameter values, data series and solution method stated); no code or data published |
| Census score after | 4 of 6: the study's model, written from the paper, runs on its printed parameters and the main number misses; mark "our code of the model; the authors' code is not published" |
| Date | 29 December 2026 |
| Done by | Claude Opus 5.5, under the census project's improvement protocol |
| Cost | 11.02 dollars at API list prices: 7.04 for the searches, the code and its checks and 3.98 for the second check and this repository |

## 1. Summary
The authors published the full model and its parameter values but no code. This improvement writes the model as a Dynare file from the paper, solves it at third order with free software, and computes the impulse responses by the procedure the authors cite. The model runs and gives responses of the same shape as Figure 2, but about one hundred times smaller than the printed ones, so the main number misses.

## 2. What the authors published
The paper (52 pages) with the model in Section II, the 21 equilibrium conditions in Appendix B, the calibration in Table 1, the priors and posterior means in Table 2, and the size and persistence of the job uncertainty shock in Section IV. No code or data. Searched on 29 December 2026: the publication page of the Federal Reserve Bank of San Francisco (only the PDF), Crossref (only the working paper), GitHub repository search (two searches, nothing), DataCite (only the package of another paper by the authors, on reshoring and trade uncertainty). The census intake of 25 December 2026 had searched the authors' pages, Zenodo, Hugging Face and two web searches, with the same result; Harvard Dataverse and OSF could not be searched.

## 3. What was improved
- `code/model.mod`: the model written for Dynare from Appendix B (equations A14 to A33 and the Taylor rule), with the exogenous processes of Sections II and IV. Switches select the model without automation of Figure 3 and the diagnostics.
- `code/params.m`: every printed parameter value, with its table and page. `code/steady_state.m`: the steady state by the steps of Section III.1, which also computes the matching efficiency and the disutility of work that Table 1 reports.
- `code/irf_ll.m` and `code/run_model.m`: the impulse responses by the procedure of Leduc and Liu (2015 working paper, footnote 9), which the paper cites for its solution method: a long simulation with all shocks, its last 96 periods averaged as the starting point, then two 20-quarter runs with and without the shock.
- `test/`: the printed targets, a reading of Figure 2 and Figure 3 from the PDF's own vector drawing (no reading by eye), and the checks.
- `solver/`: a script that builds the needed parts of Dynare 6.5 for GNU Octave from Dynare's source.

## 4. How it was checked
Main number: the automation probability rises by 0.0046 percent in the first quarter; Figure 2 shows 0.4913 percent (read from the PDF's vectors; about 0.5 by eye). A miss. The path has the figure's shape (a spike, a small dip in the second quarter, then a slow rise to about a fifth of the spike), each point about 100 times smaller. Runner-up: the unemployment peak is 0.0036 percent with automation and 0.0051 without (printed: 0.48 and 0.72). A miss. As a side number only, not a match: automation removes 29 percent of the rise, against about one third in the text. Steady state: matching efficiency 0.6606 (printed 0.6606), the vacancy cost rule gives 0.1068 (printed 0.1068), share of output from robots 0.335 (printed 0.34), all pass; disutility of work 0.9129 against 0.9137, within 4 percent but not to the printed digits. Four planted errors failed their checks as they should. The k-order solver built here agrees with Dynare's own second-order solver on Dynare's example model (largest difference 1e-14). A second run from a clean copy gave the same results (differences below 1e-12). A second check by a new agent (29 December 2026) read the units, the shock and the procedure from the paper before opening the code. The figures are in percent deviations; the paper prints the uncertainty process in logs, with a standard deviation of 0.01, twice (Section IV and Appendix D). The code follows both. The checker found no error of units or of the size of the shock. An independent route through the second-order solution (the risk term with and without the job productivity shock) shows that even a permanent 1 percent rise in this volatility moves the automation probability by about 0.01 percent in the model as written here from the paper. In this model, then, a shock of the printed size gives responses of this order, not of the printed one. The responses have the shape of every panel of Figure 2 (correlation 0.99 or more over 20 quarters), but the printed ones are 79 to 134 times larger depending on the variable. Since the response is linear in the size of the shock, no single size of the shock gives both the automation and the unemployment numbers. The checker added two checks: the shock path itself (size, sign, units, persistence) and the shape of each panel. Five planted errors (a sign in the Taylor rule, a wrong persistence of the shock, a missing factor of 100, a sign in the wage equation, a shock ten times too small) all fail the checks now; before, four of them passed every check that the correct run passes.
Diagnostics after the miss, which do not change the level: twenty other random seeds give 0.0045 to 0.0058; the text's vacancy cost of 0.0918 gives 0.0043; writing the uncertainty process with the volatility in levels instead of logs (not what the paper prints) gives 0.444 for the automation probability and 0.425 and 0.583 for unemployment, closer but still outside the band.

## 5. What it does not do
It does not estimate the model: the posterior means of Table 2 are used as printed. It does not reproduce the authors' own code, which is not published, so a difference in how the uncertainty process or the shock was coded cannot be ruled out. The unpruned third-order simulation diverges with these parameters, so the run uses Dynare's pruned simulation. It does not cover Figures 4 to 8 or the appendix models.

## 6. Choices the paper does not state
Twelve choices are listed with their place in the paper in `out/choices.tsv`. The ones that matter: the vacancy posting cost is 0.1068 (Table 1, and the text's own rule gives it), not 0.0918 (text); the natural rate of unemployment in the Taylor rule comes from a flexible-price copy of the model; the uncertainty process is in logs as printed, with a shock of one standard deviation (0.01); the steady-state inflation rate is set to one (zero inflation); the starting point of the impulse responses uses Dynare's default random seed.

## 7. How to get the data
No data are needed. The model runs on the values printed in the paper (free at the address above). Dynare 6.5 is free from dynare.org.

## 8. How to run it
GNU Octave 10.3 (conda-forge), Python 3 with PyMuPDF (only for reading the figure from the paper's PDF), and Dynare 6.5 for Octave. `solver/build_korder.sh` fetches the Dynare 6.5 source from dynare.org, checks its sha256, builds the Dynare preprocessor with Meson and the MEX files that the third-order solution needs (C++ and Fortran compilers from conda-forge; written for macOS on Apple silicon). From the folder `improved/`, with the paper's PDF saved as `inputs/wp2020-19.pdf`:

    bash solver/build_korder.sh
    python3 code/run_all.py inputs --dynare solver/src/dynare-6.5

It writes `out/checks.txt`, `out/results.tsv` and the impulse responses as CSV files. About 30 seconds once Dynare is built.

## 9. Files
`improved/code/` (the model, parameters, steady state, impulse responses, runner), `improved/test/` (targets, the reading of Figure 2 from the PDF's vectors, the checks), `improved/solver/build_korder.sh` (builds Dynare 6.5 for Octave), `improved/out/` (results of the run, with the diagnostics), `improved/log/frozen.txt` (choices frozen before the first run, with one dated addition; `frozen.sha256` is the hash of the note before that addition), `improved/inputs/SOURCES.tsv` (where the paper and Dynare come from).

## Note of 29 December 2026: the 10 percent match rule

On 29 December 2026 the project lead changed the census project's match rule: a re-run number matches when it is within 10 percent of the printed number and in the same direction. The condition that it also round to the printed digits was dropped, and a printed bound is compared as the printed number. The rules for a match stated in this file are those in force when it was written (within 4 percent, and in some cases rounding to the printed digits). Under the new rule the level of this study, 4 of 6, does not change.
