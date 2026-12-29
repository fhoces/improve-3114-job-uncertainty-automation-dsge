"""Run the whole improvement of study 3114 (Leduc and Liu 2020, FRBSF WP 2020-19).

Usage: python3 code/run_all.py <inputs folder> [--dynare <Dynare 6.5 root>] [--out <out folder>] [--variants main,...]

<inputs folder> holds the paper's PDF (wp2020-19.pdf), used only by the figure reading in test/.
The Dynare root is the unpacked Dynare 6.5 source with the MEX files built for Octave (see solver/build_korder.sh);
it can also be given by the variable DYNARE_ROOT. Octave is called as `conda run -n octave octave-cli`, or as the
command in the variable OCTAVE.
"""
import argparse, os, shlex, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
for k in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "NUMEXPR_MAX_THREADS", "POLARS_MAX_THREADS"):
    os.environ[k] = "2"

ap = argparse.ArgumentParser()
ap.add_argument("inputs")
ap.add_argument("--dynare", default=os.environ.get("DYNARE_ROOT"))
ap.add_argument("--out", default=str(ROOT / "out"))
ap.add_argument("--variants", default="main,order1,negshock,betaqa,kappa0918,natss,nopruning,seeds,siglevel")
a = ap.parse_args()

inputs = Path(a.inputs).resolve()
pdf = inputs / "wp2020-19.pdf"
if not pdf.is_file():
    sys.exit(f"STOP: the paper's PDF is missing: {pdf} (https://www.frbsf.org/wp-content/uploads/wp2020-19.pdf)")
if not a.dynare or not (Path(a.dynare) / "matlab" / "dynare.m").is_file():
    sys.exit("STOP: Dynare 6.5 not found. Give --dynare <root> or set DYNARE_ROOT (see solver/build_korder.sh).")
dyn = Path(a.dynare).resolve()
if not (dyn / "mex" / "octave" / "k_order_perturbation.mex").is_file():
    sys.exit("STOP: the k-order MEX file for Octave is missing; run solver/build_korder.sh first.")
out = Path(a.out).resolve(); out.mkdir(parents=True, exist_ok=True)
octave = shlex.split(os.environ["OCTAVE"]) if os.environ.get("OCTAVE") else ["conda", "run", "-n", "octave", "octave-cli"]

for v in a.variants.split(","):
    cmd = f"addpath('{HERE}'); run_model('{HERE}', '{out}', '{dyn}', '{v}')"
    log = out / f"octave_{v}.log"
    with open(log, "w") as fh:
        r = subprocess.run(octave + ["--norc", "--no-gui", "--eval", cmd], stdout=fh, stderr=subprocess.STDOUT)
    (out / f"status_{v}.txt").write_text(f"{r.returncode}\n")
    print(f"variant {v}: exit {r.returncode} (log {log.name})")

# figure reading and all checks against printed numbers (printed targets live in test/ only)
r = subprocess.run([sys.executable, "-I", str(ROOT / "test" / "check_results.py"), str(out), str(pdf)])
sys.exit(r.returncode)
