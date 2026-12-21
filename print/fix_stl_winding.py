"""Make a binary STL face outward: flip every triangle's winding if the signed volume is negative.

Usage (from the repo root):  python print/fix_stl_winding.py print/Frame_Pod4_F370_stl.zip print/Canopy_Pod4.stl
Accepts .stl files or .zip files holding one .stl. Files are rewritten in place only when they are inside out.
Standard library only. Stored facet normals are recomputed from the (new) winding.
"""
import io
import struct
import sys
import zipfile

REC = struct.Struct("<12fH")  # normal, v1, v2, v3, attribute


def read(data):
    n = struct.unpack_from("<I", data, 80)[0]
    assert len(data) == 84 + 50 * n, "not a binary STL (size does not match the triangle count)"
    return data[:80], [REC.unpack_from(data, 84 + 50 * i) for i in range(n)]


def signed_volume(tris):
    v = 0.0
    for t in tris:
        ax, ay, az, bx, by, bz, cx, cy, cz = t[3:12]
        v += ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
    return v / 6.0


def normal(a, b, c):
    u = [b[i] - a[i] for i in range(3)]
    w = [c[i] - a[i] for i in range(3)]
    n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
    m = sum(x * x for x in n) ** 0.5 or 1.0
    return [x / m for x in n]


def normals_agree(tris):
    """Fraction of stored normals that point the same way as the winding."""
    ok = 0
    for t in tris:
        n = normal(t[3:6], t[6:9], t[9:12])
        ok += sum(n[i] * t[i] for i in range(3)) > 0
    return ok / len(tris)


def flip(tris):
    out = []
    for t in tris:
        a, b, c = t[3:6], t[6:9], t[9:12]
        out.append((*normal(a, c, b), *a, *c, *b, t[12]))  # swap v2 and v3
    return out


def write(header, tris):
    buf = io.BytesIO()
    buf.write(header)
    buf.write(struct.pack("<I", len(tris)))
    for t in tris:
        buf.write(REC.pack(*t))
    return buf.getvalue()


def fix(data, name):
    header, tris = read(data)
    v = signed_volume(tris)
    print(f"{name}: {len(tris)} triangles, signed volume {v:.1f} mm^3, normals match winding {normals_agree(tris):.1%}")
    if v > 0:
        return None
    tris = flip(tris)
    v2 = signed_volume(tris)
    assert v2 > 0 and abs(v2 + v) < 1e-6 * abs(v), "flip did not reverse the volume"
    assert normals_agree(tris) > 0.99, "normals do not follow the new winding"
    print(f"  flipped -> signed volume {v2:.1f} mm^3, normals match winding {normals_agree(tris):.1%}")
    return write(header, tris)


def main(paths):
    for p in paths:
        if p.lower().endswith(".zip"):
            with zipfile.ZipFile(p) as z:
                assert len(z.infolist()) == 1, f"{p}: rewriting would drop the other files in the zip"
                (info,) = [i for i in z.infolist() if i.filename.lower().endswith(".stl")]
                new = fix(z.read(info), f"{p}:{info.filename}")
            if new is not None:
                with zipfile.ZipFile(p, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
                    z.writestr(info.filename, new)
        else:
            with open(p, "rb") as fh:
                new = fix(fh.read(), p)
            if new is not None:
                with open(p, "wb") as fh:
                    fh.write(new)


if __name__ == "__main__":
    main(sys.argv[1:] or ["print/Frame_Pod4_F370_stl.zip", "print/Canopy_Pod4.stl"])
