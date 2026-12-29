"""Read the plotted curves of one panel of a figure of the paper from the PDF's vector drawings (no eye reading).
Usage: python3 -I extract_curves.py <pdf> <page number from 1> <panel title>"""
import sys, fitz
pdf, pno, title = sys.argv[1], int(sys.argv[2]) - 1, sys.argv[3]
p = fitz.open(pdf)[pno]
spans = [s for b in p.get_text('dict')['blocks'] for l in b.get('lines', []) for s in l['spans']]
t = [s for s in spans if s['text'].strip() == title][0]
tx0, ty0, tx1, ty1 = t['bbox']; cx = (tx0 + tx1) / 2
dr = p.get_drawings()
# axes box: the frame lines just below the title
frames = [g for g in dr if g['items'][0][0] == 'l' and len(g['items']) == 1 and abs(g['rect'].height) < 0.01
          and g['rect'].x0 < cx < g['rect'].x1 and ty1 < g['rect'].y0 < ty1 + 80 and g['rect'].width > 100]
top = min(g['rect'].y0 for g in frames); bot = max(g['rect'].y0 for g in frames)
x0 = min(g['rect'].x0 for g in frames); x1 = max(g['rect'].x1 for g in frames)
# y tick labels: numbers left of the box between top and bottom
ticks = []
for s in spans:
    bx0, by0, bx1, by1 = s['bbox']
    if bx1 <= x0 + 1 and bx1 > x0 - 30 and top - 6 <= (by0 + by1) / 2 <= bot + 6:
        try: ticks.append((float(s['text'].replace('\u2212', '-')), (by0 + by1) / 2))
        except ValueError: pass
# tick marks on the left axis give exact y positions
marks = sorted(g['rect'].y0 for g in dr if len(g['items']) == 1 and abs(g['rect'].height) < 0.01
               and abs(g['rect'].x0 - x0) < 0.2 and 1.0 < g['rect'].width < 2.0 and top - 0.5 <= g['rect'].y0 <= bot + 0.5)
ticks.sort(key=lambda z: z[1])
pairs = [(v, min(marks, key=lambda m: abs(m - yc))) for v, yc in ticks]
(v1, y1), (v2, y2) = pairs[0], pairs[-1]
val = lambda y: v1 + (y - y1) * (v2 - v1) / (y2 - y1)
# x axis: 0..20 quarters across the box (labels 0 and 20 at the box edges)
xq = lambda x: (x - x0) / (x1 - x0) * 20
curves = [g for g in dr if g.get('color') not in (None,) and len(g['items']) > 5 and g['rect'].x0 >= x0 - 1 and g['rect'].x1 <= x1 + 1
          and g['rect'].y0 >= top - 1 and g['rect'].y1 <= bot + 1]
print(f'panel "{title}" box x {x0:.2f}-{x1:.2f} y {top:.2f}-{bot:.2f}; ticks {pairs}')
for g in curves:
    pts = [g['items'][0][1]] + [it[2] for it in g['items']]
    print('curve colour', tuple(round(c, 2) for c in g['color']), 'dashes', g.get('dashes'))
    print('  ' + '; '.join(f'q{xq(pt.x):.2f}: {val(pt.y):.4f}' for pt in pts))
