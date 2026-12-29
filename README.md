# Improvement of "Can Pandemic-Induced Job Uncertainty Stimulate Automation?" (Leduc and Liu, 2020)

Federal Reserve Bank of San Francisco Working Paper 2020-19, May 2020, https://doi.org/10.24148/wp2020-19.

**What was improved, and how it was checked: see the report, [IMPROVEMENT-REPORT.md](IMPROVEMENT-REPORT.md).**

This repository holds one improvement made by the census of quantitative analyses of AI and the US economy: the paper's New Keynesian
model with labor search and automation, written for Dynare by the census project from the equations and parameter values the paper prints,
solved at third order, with the impulse responses to a job uncertainty shock and checks against the paper's figures. Everything is in
`improved/`. It holds none of the authors' materials. The model runs, and its responses have the shape of the paper's Figure 2, but they are
about one hundred times smaller than the printed ones: the main number misses.

## Where to get the original materials

- **The paper**: https://www.frbsf.org/wp-content/uploads/wp2020-19.pdf (free). Save it as `improved/inputs/wp2020-19.pdf`; the checks read
  Figure 2 from its vector drawing. The authors published no code and no data for this paper. Section 2 of the report lists the places searched.
- **Data**: none needed. The model runs on the parameter values printed in Tables 1 and 2 and Section IV of the paper.
- **Dynare 6.5** (free, GPL): https://www.dynare.org/release/source/dynare-6.5.tar.xz. `improved/solver/build_korder.sh` downloads it,
  checks its sha256 and builds what the third-order solution needs for GNU Octave. Dynare's own installers (https://www.dynare.org/download/)
  for MATLAB or Octave should also work; only the Octave build above was run.

## Running

GNU Octave 10.3 from conda-forge (in a conda environment named `octave`, or set `OCTAVE_PREFIX` to its folder), Python 3 with PyMuPDF. From
`improved/`:

    bash solver/build_korder.sh                                  # once: Dynare 6.5 for Octave
    python3 code/run_all.py inputs --dynare solver/src/dynare-6.5

The second command takes about 30 seconds and writes `out/checks.txt` (every check with its pair of numbers) and the impulse responses as CSV
files. Set `OMP_NUM_THREADS` to limit the threads used.
