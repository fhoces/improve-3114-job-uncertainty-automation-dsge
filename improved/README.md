# Leduc and Liu (2020): the model written for Dynare from the paper

The report is [../IMPROVEMENT-REPORT.md](../IMPROVEMENT-REPORT.md); how to run is in [../README.md](../README.md).

- `code/model.mod`: the model (Appendix B of the paper, the Taylor rule of eq. 37, the shock processes of eqs. 50 and 51), with switches for
  the model without automation (Figure 3) and the diagnostics.
- `code/params.m`: every printed parameter value with its table and page. `code/steady_state.m`: the steady state (Section III.1).
- `code/irf_ll.m`, `code/run_model.m`: impulse responses from the ergodic mean, with and without the shock. `code/run_all.py` runs everything.
- `test/check_results.py`, `test/targets.tsv`: the printed targets and every check; `test/figure/extract_curves.py` reads a panel of a figure
  from the PDF's vector drawing.
- `log/frozen.txt`: the choices frozen before the first run. `out/choices.tsv`: every choice with its place in the paper.
