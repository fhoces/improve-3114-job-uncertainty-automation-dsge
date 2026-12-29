"""Compare the model's outputs with the numbers the paper prints, and run the planted-error tests.
Usage: python3 -I test/check_results.py <out folder> <paper PDF>
Printed targets are read from test/targets.tsv (they live in test/ only). Writes <out>/checks.txt and <out>/results.tsv."""
import csv, subprocess, sys
from pathlib import Path

out, pdf = Path(sys.argv[1]), sys.argv[2]
T = {r["name"]: r for r in csv.DictReader(open(Path(__file__).parent / "targets.tsv"), delimiter="\t")}
lines, results, ok_all = [], [], True


def irf(variant, model):
    f = out / f"irf_{variant}_{model}.csv"
    return list(csv.DictReader(open(f))) if f.is_file() else None


def steady(variant):
    f = out / f"steady_{variant}.csv"
    return {r["name"]: float(r["value"]) for r in csv.DictReader(open(f))} if f.is_file() else None


def match(ours, target, digits=None):
    """Within 4 percent and same sign; when digits is given, also rounds to the printed digits."""
    target = float(target)
    band = abs(ours - target) <= 0.04 * abs(target) and (ours > 0) == (target > 0)
    rnd = True if digits is None else round(ours, digits) == round(target, digits)
    return band and rnd, band, rnd


def record(name, ours, target, passed, note=""):
    lines.append(f"{'PASSED' if passed else 'FAILED'}  {name}: ours {ours:.4f}, paper {target}  {note}".rstrip())
    results.append({"check": name, "ours": f"{ours:.6g}", "paper": str(target), "result": "passed" if passed else "failed", "note": note})


# 0. The target read off Figure 2 from the PDF's vector drawing must equal the frozen value
fig = subprocess.run([sys.executable, "-I", str(Path(__file__).parent / "figure" / "extract_curves.py"), pdf, "29",
                      "Automation probability"], capture_output=True, text=True).stdout
q1 = float(fig.split("q1.00: ")[1].split(";")[0])
t_main = float(T["automation_q1"]["value"])
record("figure 2 read from the PDF vectors equals the frozen target", q1, t_main, abs(q1 - t_main) < 5e-5)

# 1. Main number: automation probability, quarter 1, Figure 2 (band alone)
b = irf("main", "bench")
if b is None:
    lines.append("FAILED  main run produced no output"); ok_all = False
else:
    qa1 = float(b[0]["QA"])
    p, band, _ = match(qa1, t_main)
    record("MAIN automation probability, quarter 1, percent deviation (Figure 2; band alone)", qa1, t_main, p,
           f"band {0.96*t_main:.4f} to {1.04*t_main:.4f}")
    ok_all &= p
    p5, _, _ = match(qa1, 0.5)
    lines.append(f"{'inside' if p5 else 'outside'} the 4 percent band of the score's eye reading 0.5 (report only)")
    qa = [float(r["QA"]) for r in b]
    lines.append("automation probability, quarters 1 to 8 (ours): " + ", ".join(f"{x:.4f}" for x in qa[:8]))
    lines.append("automation probability, quarters 1 to 8 (Figure 2, vectors): " + T["automation_path"]["value"])
    # 2. Runner-up: unemployment peaks (Figure 3, text page 20), printed digits: full rule
    n = irf("main", "noauto")
    ub = max(float(r["U"]) for r in b)
    p, band, rnd = match(ub, T["unemp_bench"]["value"], 2)
    record("RUNNER-UP unemployment peak, benchmark (text p. 20)", ub, T["unemp_bench"]["value"], p, f"band {band}, rounding {rnd}")
    if n is not None:
        un = max(float(r["U"]) for r in n)
        p2, band, rnd = match(un, T["unemp_noauto"]["value"], 2)
        record("RUNNER-UP unemployment peak, no automation (text p. 20)", un, T["unemp_noauto"]["value"], p2, f"band {band}, rounding {rnd}")
        lines.append(f"side (report only, not a match): share of the rise muted by automation: ours {1 - ub/un:.3f}, paper about 1/3 ({1 - 0.48/0.72:.3f})")
        pib = 4 * min(float(r["PI"]) for r in b); pin = 4 * min(float(r["PI"]) for r in n)
        lines.append(f"side (report only): inflation trough, annualized: benchmark ours {pib:.4f} paper {T['infl_bench']['value']}; "
                     f"no automation ours {pin:.4f} paper {T['infl_noauto']['value']}")

# 3. Steady-state checks (Table 1 and text): band and printed digits
s = steady("main")
for key, tname, digits in [("mu", "mu", 4), ("chi", "chi", 4), ("kappa_rule", "kappa", 4), ("AY", "AY", 2)]:
    p, band, rnd = match(s[key], T[tname]["value"], digits)
    record(f"steady state {tname} ({T[tname]['place']})", s[key], T[tname]["value"], p, f"band {band}, rounding {rnd}")
    ok_all &= p
for v in ("bench", "noauto"):
    f = out / f"ssres_main_{v}.txt"
    if f.is_file():
        r = float(f.read_text()); record(f"steady state solves the static model ({v}), max residual", r, "below 1e-8", r < 1e-8)

# 3b. Added by the second check (29 December 2026). Wiring checks that do not depend on the scale of the response.
# (i) The shock itself: the response of log volatility (column LSL, in percent of ln sigma_l) must equal 100*sigma_sigma/ln(sigma_l_bar)
#     in quarter 1 and decay at rho_sigma (printed values of page 19, typed in test/targets.tsv). Catches a wrong size, sign,
#     persistence or unit (the factor 100) of the shock.
# (ii) Shape: the correlation over quarters 1 to 20 between each response and the curve of the same panel of Figure 2 (read from
#     the PDF's vectors) must exceed 0.95. Scale-free: it says nothing about the level, only that the model's dynamics have the
#     printed shape. Catches errors that change the dynamics but leave the steady state intact.
if b is not None:
    import math, statistics
    ss_, sb_, rs_ = (float(T[k]["value"]) for k in ("sigma_sigma", "sigma_l_bar", "rho_sigma"))
    want = 100 * ss_ / math.log(sb_)
    l1, l2 = float(b[0]["LSL"]), float(b[1]["LSL"])
    ok1 = abs(l1 - want) <= 0.02 * abs(want) and abs(l2 / l1 - rs_) < 0.005
    record("shock wiring: log volatility, quarter 1 (and quarter 2 / quarter 1 = rho_sigma)", l1, f"{want:.4f} (ratio {rs_})", ok1,
           f"ratio ours {l2 / l1:.4f}")
    ok_all &= ok1
    def ours_path(v):
        if v == "LP":
            return [((1 + float(r["Y"]) / 100) / (1 + float(r["N"]) / 100) - 1) * 100 for r in b]
        return [float(r[v]) for r in b]
    for panel, v in [("Unemployment", "U"), ("Inflation", "PI"), ("Interest rate", "R"), ("Vacancies", "V"),
                     ("Automation probability", "QA"), ("Labor productivity", "LP"), ("Real wages", "W"), ("Aggregate output", "Y")]:
        o = subprocess.run([sys.executable, "-I", str(Path(__file__).parent / "figure" / "extract_curves.py"), pdf, "29", panel],
                           capture_output=True, text=True).stdout
        fig_path = [float(z.split(": ")[1]) for z in o[o.index("q1.00"):].split(";") if ": " in z][:20]
        mine = ours_path(v)[:len(fig_path)]
        c = statistics.correlation(mine, fig_path)
        okc = c > 0.95
        record(f"shape: correlation with Figure 2, panel {panel} (scale-free; not a match)", c, "above 0.95", okc,
               f"ratio printed/ours at quarter 1 {fig_path[0] / mine[0]:.0f}")
        ok_all &= okc

# 4. Planted errors: each must FAIL its check
lines.append("Planted errors (each must fail; 'caught' means the check failed as it should):")
k = 0.0918 * s["v"] / s["Y"]
lines.append(f"{'caught' if abs(k - 0.01) > 0.0004 else 'NOT CAUGHT'}  T1 kappa = 0.0918 gives kappa*v/Y = {k:.5f}, not 0.01")
st = (out / "status_betaqa.txt").read_text().strip() if (out / "status_betaqa.txt").is_file() else "missing"
lines.append(f"{'caught' if st not in ('0', 'missing') else 'NOT CAUGHT'}  T2 text formula with beta: Dynare run exit {st} "
             "(the steady state does not solve the static model)")
o1 = irf("order1", "bench")
if o1:
    x = float(o1[0]["QA"])
    lines.append(f"{'caught' if abs(x) < 1e-8 else 'NOT CAUGHT'}  T3 order 1: response {x:.2e} (zero, so 'differs from 0' fails)")
ng = irf("negshock", "bench")
if ng:
    x = float(ng[0]["QA"])
    lines.append(f"{'caught' if x <= 0 else 'NOT CAUGHT'}  T4 shock of -1 standard deviation: response {x:.4f} fails the sign test (positive, as in Figure 2)")

# 5. Diagnostics (after the result; they do not change the level)
lines.append("Diagnostics (report only):")
for v, label in [("kappa0918", "kappa = 0.0918"), ("natss", "U* = steady-state U (this simulation leaves the region where the solution is valid; the numbers are not informative)"), ("nopruning", "unpruned simulation"),
                 ("siglevel", "AFTER THE MISS: eq. 51 with the volatility in levels")]:
    d = irf(v, "bench")
    if d:
        msg = f"  {label}: automation q1 {float(d[0]['QA']):.4f}, unemployment peak {max(float(r['U']) for r in d):.4f}"
        dn = irf(v, "noauto")
        if dn: msg += f", no-automation unemployment peak {max(float(r['U']) for r in dn):.4f}"
        lines.append(msg)
sd = irf("seeds", "bench")
if sd:
    v = [float(r["QA"]) for r in sd if r["quarter"] == "1"]
    lines.append(f"  20 other seeds: automation q1 mean {sum(v)/len(v):.4f}, min {min(v):.4f}, max {max(v):.4f}")

lines.insert(0, f"OVERALL: {'all main and steady-state checks passed' if ok_all else 'at least one main or steady-state check failed'}")
(out / "checks.txt").write_text("\n".join(lines) + "\n")
with open(out / "results.tsv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=["check", "ours", "paper", "result", "note"], delimiter="\t"); w.writeheader(); w.writerows(results)
print("\n".join(lines))
