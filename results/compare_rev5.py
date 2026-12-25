"""Rev 4 vs rev 5 under the rev 5 load cases: comparison table and figures.

Reads the MAPDL result files in results/ansys (pod4n_* = rev 4, pod5_* = rev 5, both from
cad/generator/validate_pod5.m) and the fit logs (pod4n_fit.txt, pod5_fit.txt from fit_pod5.m).

    python results/compare_rev5.py                 table -> results/ansys/rev4_vs_rev5.md
    python results/compare_rev5.py --figs DIR      also the figures, into DIR
    python results/compare_rev5.py --rev5 pod5b    use another rev 5 candidate's files

Strengths: Stratasys ABS-M30 data sheet (2017, 0.254 mm slice): tensile yield 31 MPa in the layer
plane (XZ), 26 MPa across the layers (ZX). The frame prints flat, so the build direction is the
model's Y: peak von Mises is checked against 31 MPa and the peak normal stress in Y against 26 MPa.
Crash cases are 100 N reference loads on a linear model, so load at first yield = 100 N x FoS.
"""
import argparse
import re
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
ANSYS = HERE / "ansys"
S_XZ, S_ZX = 31.0, 26.0  # MPa
CASES = [
    ("LC1", "Thrust, 4 x 30 N", None),
    ("LC2", "Yaw, 4.5 N m", None),
    ("LC3", "Front arm tip, 100 N back", "Front arm,\nstraight back"),
    ("LC4", "Front arm tip, 100 N sideways", "Front arm,\nsideways"),
    ("LC5", "Rear arm tip, 100 N sideways", "Rear arm,\nsideways"),
    ("LC6", "Front arm tip, 100 N up", "Front arm,\nvertical"),
    ("LC7", "Rear arm tip, 100 N up", "Rear arm,\nvertical"),
    ("LC8", "Battery at 25 g, 51.7 N", None),
]
# Bench test of a 2207 1870 KV motor, Gemfan 5149 tri-blade, 24 V (miniquadtestbench.com, motor uid 264)
RPM_IDLE, RPM_MAX, T25, RPM25 = 6314, 33154, 242.0, 11993


def rows(path):
    return [l.split() for l in path.read_text().splitlines() if l.strip()]


def load(base):
    r = rows(ANSYS / f"{base}_res.txt")
    lc = np.array([[float(v) for v in x] for x in r if x[0] != "FREQ"])
    out = {"u": lc[:, 1], "svm": lc[:, 2], "freq": np.array([float(x[1]) for x in r if x[0] == "FREQ"])}
    sy = np.array([[float(v) for v in x] for x in rows(ANSYS / f"{base}_sy.txt")])
    out["sy"] = np.abs(sy[:, 1:]).max(axis=1)
    rc = np.array([[float(v) for v in x] for x in rows(ANSYS / f"{base}_reac.txt")])
    out["applied"] = np.linalg.norm(rc[:, 1:4], axis=1)
    out["net"] = np.linalg.norm(rc[:, 4:7], axis=1)
    out["fos_vm"], out["fos_y"] = S_XZ / out["svm"], S_ZX / out["sy"]
    out["fos"] = np.minimum(out["fos_vm"], out["fos_y"])
    fit = (ANSYS / f"{base}_fit.txt").read_text()
    out["mass"] = float(re.search(r"frame mass.*?:\s*([\d.]+) g", fit).group(1))
    out["size"] = re.search(r"print size.*?:\s*(.+?) mm", fit).group(1)
    out["prop_gap"] = min(float(v) for v in re.findall(r"prop gap ([\d.]+) mm", fit))
    out["rx"] = int(re.search(r"RX board\s+(\d+)", fit).group(1))
    return out


def hover_hz(frame_g):
    """Motor 1x at hover: thrust ~ rpm^2 through the 25 % throttle bench point. All-up = frame + 450 g of parts."""
    return RPM25 * np.sqrt((frame_g + 450.0) / 4 / T25) / 60


def table(a, b):
    L = ["| | Rev 4 | Rev 5 | Change |", "|---|---|---|---|"]
    pct = lambda x, y: f"{100 * (y / x - 1):+.0f}%"
    L.append(f"| Frame mass (ABS, 1.04 g/cc) | {a['mass']:.1f} g | {b['mass']:.1f} g | {pct(a['mass'], b['mass'])} |")
    L.append(f"| Print size | {a['size']} mm | {b['size']} mm | |")
    L.append(f"| Smallest frame-to-prop gap | {a['prop_gap']:.1f} mm | {b['prop_gap']:.1f} mm | |")
    L.append(f"| Frame voxels inside the RX board envelope | {a['rx']} | {b['rx']} | |")
    for i, (lc, name, crash) in enumerate(CASES):
        L.append(f"| **{lc} {name}** | | | |")
        L.append(f"| max deflection | {a['u'][i]:.2f} mm | {b['u'][i]:.2f} mm | {pct(a['u'][i], b['u'][i])} |")
        L.append(f"| peak von Mises | {a['svm'][i]:.1f} MPa | {b['svm'][i]:.1f} MPa | {pct(a['svm'][i], b['svm'][i])} |")
        L.append(f"| peak build-direction stress | {a['sy'][i]:.1f} MPa | {b['sy'][i]:.1f} MPa | {pct(a['sy'][i], b['sy'][i])} |")
        if crash:
            L.append(f"| **load at first yield** | **{100 * a['fos'][i]:.0f} N** | **{100 * b['fos'][i]:.0f} N** | {pct(a['fos'][i], b['fos'][i])} |")
        else:
            L.append(f"| FoS (von Mises / 31, build direction / 26) | {a['fos_vm'][i]:.1f} / {a['fos_y'][i]:.1f} | {b['fos_vm'][i]:.1f} / {b['fos_y'][i]:.1f} | |")
    L.append("| **Free-free modes, with payload** | | | |")
    for k in range(3):
        L.append(f"| mode {k + 1} | {a['freq'][k]:.0f} Hz | {b['freq'][k]:.0f} Hz | {pct(a['freq'][k], b['freq'][k])} |")
    L.append(f"| motor 1x at hover (estimate) | {hover_hz(a['mass']):.0f} Hz | {hover_hz(b['mass']):.0f} Hz | |")
    ok = lambda d: "pass" if np.all(d["net"] < 1e-6) else "FAIL"
    L.append(f"| Reaction check, largest net support reaction | {a['net'].max():.1e} N ({ok(a)}) | {b['net'].max():.1e} N ({ok(b)}) | |")
    return "\n".join(L) + "\n"


def nodes(base):
    """Node coordinates from the deck, von Mises per node and load case from the solve (cad/fea, not tracked)."""
    fea = HERE.parent / "cad" / "fea"
    xyz = np.array([l.split(",")[2:5] for l in (fea / f"{base}.inp").read_text().splitlines() if l.startswith("N,")], float)
    return xyz, lambda k: np.loadtxt(fea / f"{base}_seqv{k}.txt")[: len(xyz)]


def figures(a, b, bases, out):
    sys.path.insert(0, str(HERE / "style"))
    import house_style as hs
    import matplotlib.pyplot as plt

    hs.use("web")
    c4, c5 = hs.SERIES[0], hs.SERIES[1]
    crash = [i for i, c in enumerate(CASES) if c[2]]

    # --- summary: mass, load at first yield, safety factor in flight loads, modes against the motor 1x band
    fig, ax = plt.subplots(2, 2, figsize=hs.fs(7.0, 5.6))
    x = np.arange(len(crash)); w = 0.38
    p = ax[0, 0]
    for d, c, o, lab in ((a, c4, -w / 2, "Rev 4"), (b, c5, w / 2, "Rev 5")):
        h = p.bar(x + o, 100 * d["fos"][crash], w, color=c, label=lab)
        p.bar_label(h, fmt="%.0f", padding=1, fontsize=7)
    p.set_xticks(x, [CASES[i][2] for i in crash], fontsize=7)
    p.set_ylabel(hs.axis_label("Load at first yield", None, "N")); p.legend(loc="upper right"); p.grid(axis="x", visible=False)
    p.set_ylim(0, 1.25 * 100 * max(a["fos"][crash].max(), b["fos"][crash].max()))
    p.set_title("Crash: one arm tip loaded", loc="left")
    p = ax[0, 1]
    h = p.bar(["Rev 4", "Rev 5"], [a["mass"], b["mass"]], 0.5, color=[c4, c5]); p.bar_label(h, fmt="%.1f g", padding=1)
    p.set_ylabel(hs.axis_label("Frame mass, ABS", None, "g")); p.set_ylim(0, 1.15 * max(a["mass"], b["mass"])); p.grid(axis="x", visible=False)
    p.set_title("Mass", loc="left")
    p = ax[1, 0]
    fl = [0, 1, 7]
    for d, c, o in ((a, c4, -w / 2), (b, c5, w / 2)):
        h = p.bar(np.arange(3) + o, d["fos"][fl], w, color=c); p.bar_label(h, fmt="%.1f", padding=1, fontsize=7)
    p.axhline(2, color=hs.GREY, lw=0.8, ls="--"); p.text(1.02, 2, "FoS 2", color=hs.GREY, ha="left", va="center", fontsize=7, transform=p.get_yaxis_transform())
    p.set_xticks(np.arange(3), ["Thrust\n4 x 30 N", "Yaw\n4.5 N m", "Battery\n25 g"], fontsize=7)
    p.set_yscale("log"); p.set_ylim(1, 100); p.set_yticks([1, 2, 5, 10, 20, 50, 100], ["1", "2", "5", "10", "20", "50", "100"]); p.minorticks_off()
    p.set_ylabel("Safety factor on yield (log scale)"); p.grid(axis="x", visible=False)
    p.set_title("Flight loads", loc="left")
    p = ax[1, 1]
    p.axvspan(RPM_IDLE / 60, RPM_MAX / 60, color=hs.TOL_MUTED["sand"], alpha=0.45, lw=0)
    p.text(RPM_MAX / 60 - 8, 1.62, "motor 1x, idle to full throttle", ha="right", va="top", fontsize=7)
    for d, c, y, lab in ((a, c4, 1, "Rev 4"), (b, c5, 0, "Rev 5")):
        p.plot(d["freq"], np.full(len(d["freq"]), y), "o", color=c, ms=5)
        p.plot([hover_hz(d["mass"])] * 2, [y - 0.3, y + 0.3], color=hs.REFERENCE, lw=1.2)
        p.annotate(f"mode 1: {d['freq'][0]:.0f} Hz", (d["freq"][0], y), (-3, 8), textcoords="offset points", ha="left", fontsize=7, color=c)
    p.text(hover_hz(b["mass"]), -0.42, "hover 1x", ha="center", va="top", fontsize=7)
    p.set_yticks([0, 1], ["Rev 5", "Rev 4"]); p.set_ylim(-0.75, 1.7); p.set_xlim(50, 600)
    p.set_xlabel(hs.axis_label("Frequency", "f", "Hz")); p.grid(axis="y", visible=False)
    p.set_title("First six free-free modes", loc="left")
    fig.tight_layout()
    hs.save(fig, out / "rev4_vs_rev5_summary", "web")

    # --- stress at the motor pad neck, before and after, for the two arm-tip cases that set the crash load
    LO = 30.0                                                  # window: x and z from LO to 100 mm
    for k, name in ((6, "front arm tip, 100 N up"), (4, "front arm tip, 100 N sideways")):
        fig, ax = plt.subplots(1, 2, figsize=hs.fs(7.0, 3.7), sharex=True, sharey=True)
        vmax = None
        for p, base, lab in zip(ax, bases, ("Rev 4", "Rev 5")):
            xyz, q = nodes(base); s = q(k)
            m = (xyz[:, 0] > LO) & (xyz[:, 2] > LO)
            h = np.diff(np.unique(xyz[:, 0])).min()            # voxel size
            ix, iz = np.round((xyz[m, 0] - LO) / h).astype(int), np.round((xyz[m, 2] - LO) / h).astype(int)
            img = np.full((iz.max() + 1, ix.max() + 1), -1.0); np.maximum.at(img, (iz, ix), s[m])   # top view: hottest node in each column
            img = np.ma.masked_less(img, 0); vmax = vmax or np.ceil(img.max() / 5) * 5
            sc = p.imshow(img, origin="lower", extent=(LO - h / 2, LO + (ix.max() + 0.5) * h, LO - h / 2, LO + (iz.max() + 0.5) * h),
                          cmap=hs.cmap(), vmin=0, vmax=vmax, interpolation="nearest")
            i = np.argmax(s * m); p.plot(xyz[i, 0], xyz[i, 2], "o", mfc="none", mec="white", ms=9, mew=1.2)
            p.annotate(f"peak {s[i]:.1f} MPa", (xyz[i, 0], xyz[i, 2]), (-60, 24), textcoords="offset points", fontsize=8,
                       arrowprops=dict(arrowstyle="-", color="black", lw=0.6))
            p.set_aspect("equal"); p.set_xlim(LO, 100); p.set_ylim(LO, 100); p.grid(False)
            p.set_title(lab, loc="left"); p.set_xlabel(hs.axis_label("x", None, "mm"))
        ax[0].set_ylabel(hs.axis_label("z (forward)", None, "mm"))
        cb = fig.colorbar(sc, ax=ax, shrink=0.85, pad=0.02); cb.set_label("von Mises stress (MPa), hottest node through the depth")
        fig.suptitle(f"LC{k}: {name}. Top view of the front-right arm, same colour scale", x=0.02, ha="left", fontsize=9)
        hs.save(fig, out / f"rev4_vs_rev5_stress_LC{k}", "web")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--rev4", default="pod4n"); ap.add_argument("--rev5", default="pod5"); ap.add_argument("--figs", type=Path)
    g = ap.parse_args()
    a, b = load(g.rev4), load(g.rev5)
    t = table(a, b); print(t)
    if g.rev5 == "pod5":
        (ANSYS / "rev4_vs_rev5.md").write_text(t)
    if g.figs:
        figures(a, b, (g.rev4, g.rev5), g.figs)
