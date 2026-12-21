"""Support check: rewrite pod4.inp with a 3-2-1 support instead of the 440 clamped stack-bolt nodes.

With inertia relief the supports should carry no load. The clamped patch nets to ~0 but carries
self-balancing forces (pod4_reac.txt, last column); this deck removes them so the stresses can be compared.
Three nodes on the bay floor under the stack: A fixes UX UY UZ, B (+x of A) UY UZ, C (+z of A) UY.

    python results/ansys/make_321_deck.py            -> cad/fea/pod4_321.inp
    ansys261 -b -i pod4_321.inp -o pod4_321.out -j pod4_321   (run in cad/fea)
Results land in pod4_321_res.txt and pod4_321_reac.txt (same columns as pod4_res.txt / pod4_reac.txt).
"""
from pathlib import Path

here = Path(__file__).parent
lines = (here / "pod4.inp").read_text().splitlines()
nodes, clamp = {}, []
for i, l in enumerate(lines):
    if l.startswith("N,"):
        a = l.split(",")
        nodes[int(a[1])] = tuple(map(float, a[2:5]))
    elif l.startswith("D,") and l.endswith(",ALL,0"):
        clamp.append(i)
assert len(clamp) == 440, f"expected the 440 clamped stack nodes, found {len(clamp)}"

fixed = [int(lines[i].split(",")[1]) for i in clamp]
ymin = min(nodes[n][1] for n in fixed)
bottom = [n for n in fixed if abs(nodes[n][1] - ymin) < 1e-6]
xs, zs = [nodes[n][0] for n in bottom], [nodes[n][2] for n in bottom]
near = lambda x, z: min(bottom, key=lambda n: (nodes[n][0] - x) ** 2 + (nodes[n][2] - z) ** 2)
A, B, C = near(min(xs), min(zs)), near(max(xs), min(zs)), near(min(xs), max(zs))
print("A", A, nodes[A], "B", B, nodes[B], "C", C, nodes[C])

drop = set(clamp)
new = [f"D,{A},UX,0", f"D,{A},UY,0", f"D,{A},UZ,0", f"D,{B},UY,0", f"D,{B},UZ,0", f"D,{C},UY,0"]
out = lines[: clamp[0]] + new + [l for i, l in enumerate(lines) if i >= clamp[0] and i not in drop]
text = "\n".join(out) + "\n"
for k in ("_res", "_reac", "_seqv"):
    text = text.replace("pod4" + k, "pod4_321" + k)
out_dir = here.parent.parent / "cad" / "fea"  # gitignored run folder
out_dir.mkdir(parents=True, exist_ok=True)
(out_dir / "pod4_321.inp").write_text(text)
