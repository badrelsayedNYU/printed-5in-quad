"""Build docs/Quad_Components_BOM.pdf from docs/bom.csv (edit the CSV, then rerun).

    python -m venv .venv && .venv/Scripts/pip install reportlab   (Windows; .venv/bin/pip elsewhere)
    .venv/Scripts/python docs/make_bom.py
"""
import csv
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.pagesizes import landscape, letter
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import inch
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

HERE = Path(__file__).parent
CHECKED = "2026-12-16"

rows = list(csv.DictReader(open(HERE / "bom.csv", newline="", encoding="utf-8")))
ss = getSampleStyleSheet()
small = ss["BodyText"].clone("small", fontSize=8, leading=10)


def table(section):
    data = [["Part", "Pick", "Qty", "Unit", "Total", "Buy", "Notes"]]
    total = 0.0
    for r in rows:
        if r["section"] != section:
            continue
        q, u = int(r["qty"]), float(r["unit_usd"])
        total += q * u
        data.append([r["part"], Paragraph(r["pick"], small), q, f"${u:.2f}", f"${q * u:.2f}",
                     Paragraph(f'<link href="{r["link"]}" color="blue">link</link>', small), Paragraph(r["notes"], small)])
    data.append(["", "Subtotal", "", "", f"${total:.2f}", "", ""])
    t = Table(data, colWidths=[1.0 * inch, 2.9 * inch, 0.4 * inch, 0.7 * inch, 0.75 * inch, 0.45 * inch, 3.6 * inch], repeatRows=1)
    t.setStyle(TableStyle([
        ("FONT", (0, 0), (-1, 0), "Helvetica-Bold", 9), ("FONT", (0, 1), (-1, -1), "Helvetica", 8),
        ("FONT", (0, -1), (-1, -1), "Helvetica-Bold", 9), ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LINEBELOW", (0, 0), (-1, 0), 0.8, colors.black), ("LINEABOVE", (0, -1), (-1, -1), 0.8, colors.black),
        ("ROWBACKGROUNDS", (0, 1), (-1, -2), [colors.white, colors.HexColor("#f2f2f2")]),
        ("ALIGN", (2, 0), (4, -1), "RIGHT"),
    ]))
    return t, total


drone, td = table("Drone")
ground, tg = table("Ground gear")
story = [
    Paragraph('5" 6S one-piece printed quad: component list', ss["Title"]),
    Paragraph(f"Prices and stock checked at RaceDayQuads on {CHECKED}. All-up weight about 615 g with one 1100 mAh pack; "
              "thrust-to-weight about 9:1 (estimate, motor thrust not published). In progress: not built yet.", small),
    Spacer(1, 8), Paragraph("Drone", ss["Heading3"]), drone,
    Spacer(1, 8), Paragraph("Also needed if you don't have them", ss["Heading3"]), ground,
    Spacer(1, 8),
    Paragraph(f"<b>Drone total ${td:.2f}; with radio, charger and goggles ${td + tg:.2f}.</b>", small),
    Paragraph("Also needed, not priced yet: MMCX-to-SMA pigtail, stubby 5.8 GHz SMA antenna, 4 x M3 and 4 x M2 heat-set inserts, "
              "4 x low-head M2 screws, 8 stack grommets, and clear PETG or polycarbonate for the canopy (about 6 g).", small),
]
SimpleDocTemplate(str(HERE / "Quad_Components_BOM.pdf"), pagesize=landscape(letter), leftMargin=0.5 * inch,
                  rightMargin=0.5 * inch, topMargin=0.5 * inch, bottomMargin=0.5 * inch,
                  title="Quad component list", author="Badr Elsayed").build(story)
print(f"drone ${td:.2f}, with ground gear ${td + tg:.2f}")
