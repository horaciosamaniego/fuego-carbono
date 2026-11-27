# fig_workflow.py: analysis workflow diagram (static; run with python3, needs matplotlib).
# Output: fig_workflow.png / .pdf in the working directory; copy to outputs/figures/.
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

plt.rcParams["font.family"] = "DejaVu Sans"
W, H = 7.5, 3.72
fig = plt.figure(figsize=(W, H)); ax = fig.add_axes([0, 0, 1, 1]); ax.set_xlim(0, W); ax.set_ylim(0, H); ax.axis("off")

ink, mute = "#1f1f1f", "#5a5a5a"
cols = [  # title, header colour, light fill
  ("1  Data",              "#6b6b6b", "#f2f2f0"),
  ("2  Fire model",        "#b8461b", "#fdf0e8"),
  ("3  Projection",        "#1c5cab", "#e9f1fc"),
  ("4  Carbon at risk",    "#45369e", "#efedfb"),
]
x0, gap, cw = 0.12, 0.30, 1.58
xs = [x0 + i * (cw + gap) for i in range(4)]
top = H - 0.10

boxes = {
 0: [("Burned area", "MODIS MCD64A1, 2001–2025\n500 m, monthly"),
     ("Climate", "CHELSA V2.1, 19 bioclim\n1981–2010; CMIP6 2041–2070\n5 GCMs × SSP1-2.6, 3-7.0, 5-8.5"),
     ("Human modification", "gHM v3, 2020"),
     ("Irrecoverable carbon", "Noon et al., 2024 layer, 300 m\n+ ecosystem classes"),
     ("Boundaries", "Regions, comunas,\nprotected areas")],
 1: [("Response", "Cell burned at least once\nin 25 yr (1 km; majority\nand any rules)"),
     ("Predictor sets", "Collinearity screen →\nfull (20), reduced (8),\nfinal (5)"),
     ("Boosted regression trees", "10 spatial folds\nAUC, TSS"),
     ("Prior correction", "→ P (burn in 25 yr)\nBrier skill, calibration")],
 2: [("Present day", "P from 1981–2010 climate"),
     ("2041–2070", "P for each GCM × SSP\ngHM held at 2020"),
     ("Ensemble", "Mean and GCM spread\nagreement among sets"),
     ("Extrapolation", "MESS vs training data")],
 3: [("Expected loss", "L = P × C × A\nP: fire model; C: irrecoverable\ncarbon; A: cell area (300 m)"),
     ("Aggregation", "Regions, comunas,\necosystem classes,\nprotected-area units"),
     ("Change", "Present vs 2041–2070\nranges across sets")],
}
heights = {0: [0.52, 0.70, 0.40, 0.56, 0.52], 1: [0.70, 0.70, 0.56, 0.56], 2: [0.42, 0.56, 0.56, 0.42], 3: [0.70, 0.70, 0.56]}
centres = {}
for i, (title, hc, fc) in enumerate(cols):
    x = xs[i]
    ax.add_patch(FancyBboxPatch((x, top - 0.30), cw, 0.30, boxstyle="round,pad=0,rounding_size=0.06",
                                fc=hc, ec="none"))
    ax.text(x + 0.10, top - 0.15, title, color="white", fontsize=8.5, fontweight="bold", va="center")
    y = top - 0.42
    centres[i] = []
    for (h, (head, body)) in zip(heights[i], boxes[i]):
        ax.add_patch(FancyBboxPatch((x, y - h), cw, h, boxstyle="round,pad=0,rounding_size=0.05",
                                    fc=fc, ec=hc, lw=0.6))
        ax.text(x + 0.08, y - 0.08, head, fontsize=7, fontweight="bold", color=ink, va="top")
        ax.text(x + 0.08, y - 0.24, body, fontsize=6.2, color=mute, va="top", linespacing=1.25)
        centres[i].append((x, y - h / 2, h))
        y -= h + 0.10

def arrow(p, q, rad=0.0, c="#8a8a8a"):
    ax.add_patch(FancyArrowPatch(p, q, arrowstyle="-|>", mutation_scale=8, lw=0.9, color=c,
                                 connectionstyle=f"arc3,rad={rad}", shrinkA=1, shrinkB=1))

# flow between stages: chevrons between the header bars
for i in range(3):
    xa, xb = xs[i] + cw + 0.03, xs[i + 1] - 0.03
    ax.add_patch(FancyArrowPatch((xa, top - 0.15), (xb, top - 0.15), arrowstyle="simple,head_width=7,head_length=6,tail_width=2.4",
                                 mutation_scale=1, color="#9a9a9a", lw=0))
# vertical flow within columns
for i in range(4):
    for k in range(len(centres[i]) - 1):
        if i == 0: continue
        x, yc, h = centres[i][k]; _, yn, hn = centres[i][k + 1]
        arrow((x + cw / 2, yc - h / 2), (x + cw / 2, yn + hn / 2), c=cols[i][1])

fig.savefig("../outputs/figures/fig_workflow.png", dpi=300); fig.savefig("../outputs/figures/fig_workflow.pdf")
