# fig_workflow.py: Figure 1, analytical workflow (static; run with python3, needs matplotlib).
# Output: fig_workflow.png / .pdf in the working directory; copy to outputs/figures/.
#
# Design: two streams, fire (top) and carbon (bottom), run left to right and meet at the
# product L = P x C x A. Colours are the ramps of 05_figures.R, so orange always means fire
# probability, blue irrecoverable carbon and purple expected loss, as in Figures 2-7.
# Sized for a full page width (169 mm); smallest text 7 pt.
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager
from matplotlib.patches import PathPatch, Circle, FancyArrowPatch
from matplotlib.path import Path

# ---- fonts: first one installed wins ------------------------------------------------
# a family counts only if both its regular and bold weights are installed
_w = {}
for _f in font_manager.fontManager.ttflist:
    if _f.style == "normal":
        _w.setdefault(_f.name, set()).add(_f.weight)
_have = {n for n, ws in _w.items() if {400, "normal", "regular"} & ws and {700, "bold"} & ws}
FONT = os.environ.get("FIG_FONT") or next((f for f in ["Fira Sans", "Source Sans 3", "Source Sans Pro", "Lato", "Arial",
                         "Helvetica", "Liberation Sans", "DejaVu Sans"] if f in _have), "DejaVu Sans")
plt.rcParams.update({
    "font.family": FONT, "mathtext.fontset": "custom", "mathtext.rm": FONT,
    "mathtext.it": f"{FONT}:italic", "mathtext.bf": f"{FONT}:bold",
    "pdf.fonttype": 42, "ps.fonttype": 42,
})
S_TITLE, S_HEAD, S_BODY = 9, 8, 7          # the only three text sizes

# ---- colours (05_figures.R: ramp_fire, ramp_carbon, ramp_loss) -----------------------
FIRE = dict(tint="#f6f7e3", mid="#eb6834", dark="#ae1e17")
CARB = dict(tint="#e4eefc", mid="#3987e5", dark="#1c5cab")
LOSS = dict(tint="#f4e9fa", mid="#5f7cc5", dark="#3238df", deep="#261c5e")
INK, GREY = "#222222", "#555555"

# ---- canvas, in inches --------------------------------------------------------------
W, H = 6.65, 3.75
fig = plt.figure(figsize=(W, H))
ax = fig.add_axes([0, 0, 1, 1]); ax.set_xlim(0, W); ax.set_ylim(0, H); ax.axis("off")
ax.set_aspect("equal")

# columns (left edge of text) and the merge
X1, X2, X3 = 0.10, 1.80, 3.52          # data, fire model, projection
XM0, XN = 4.80, 5.24                   # merge starts, node centre
X4 = 5.48                              # carbon at risk
# lanes
FT, FB = 3.30, 1.62                    # fire band top/bottom
CT, CB = 1.24, 0.40                    # carbon band top/bottom
YN = (FB + CT) / 2                     # node height: the bands meet here


def band(x0, x1, x2, outer, inner, colour):
    """Band from x0 to x2: the outer edge runs straight; the inner edge runs straight to x1,
    then curves to the node height YN, so the gap between the two streams closes at the node."""
    xc = (x1 + x2) / 2
    v = [(x0, inner), (x0, outer), (x2, outer), (x2, YN), (xc, YN), (xc, inner), (x1, inner),
         (x0, inner)]
    c = [Path.MOVETO, Path.LINETO, Path.LINETO, Path.LINETO, Path.CURVE4, Path.CURVE4, Path.CURVE4,
         Path.CLOSEPOLY]
    ax.add_patch(PathPatch(Path(v, c), fc=colour, ec="none", zorder=0))


# the outcome basin first, then the two streams pouring into it
ax.add_patch(PathPatch(Path([(XN, 0.0), (W, 0.0), (W, FT), (XN, FT), (XN, 0.0)],
                            [Path.MOVETO] + [Path.LINETO] * 3 + [Path.CLOSEPOLY]),
                       fc=LOSS["tint"], ec="none", zorder=0))
band(0, XM0, XN + 0.01, FT, FB, FIRE["tint"])
band(0, XM0, XN + 0.01, CB, CT, CARB["tint"])


def item(x, y, head, body, c):
    """Bold coloured head with a body underneath; y is the top of the head."""
    ax.text(x, y, head, fontsize=S_HEAD, fontweight="bold", color=c, va="top", ha="left")
    ax.text(x, y - 0.155, body, fontsize=S_BODY, color=INK, va="top", ha="left", linespacing=1.3)


def flow(points, colour, codes=None, lw=0.9, ls="-", head=True):
    p = Path(points, codes) if codes else Path(points)
    ax.add_patch(FancyArrowPatch(path=p, arrowstyle="-|>" if head else "-", mutation_scale=7,
                                 lw=lw, ls=ls, color=colour, shrinkA=0, shrinkB=0, zorder=2))


# ---- stage titles -------------------------------------------------------------------
YT = H - 0.20
for x, n, t, c in [(X1, "1", "Data", INK), (X2, "2", "Fire model", FIRE["dark"]),
                   (X3, "3", "Projection", FIRE["dark"]), (X4, "4", "Carbon at risk", LOSS["dark"])]:
    ax.add_patch(Circle((x + 0.085, YT), 0.085, fc=c, ec="none"))
    ax.text(x + 0.085, YT - 0.005, n, fontsize=S_BODY, fontweight="bold", color="white",
            ha="center", va="center")
    ax.text(x + 0.22, YT, t, fontsize=S_TITLE, color=INK, ha="left", va="center")

# ---- 1 Data -------------------------------------------------------------------------
item(X1, 3.12, "Burned area", "MODIS MCD64A1,\n2001–2025, 500 m", FIRE["dark"])
item(X1, 2.60, "Human modification", "gHM, 2020", FIRE["dark"])
item(X1, 2.20, "Climate", "CHELSA V2.1, 19 variables,\n1981–2010", FIRE["dark"])
item(X1, 1.12, "Irrecoverable carbon", "Noon et al., 2024 layer,\n300 m; ecosystem classes", CARB["dark"])
item(X1, 0.31, "Boundaries", "regions, comunas, protected areas", GREY)

# ---- 2 Fire model -------------------------------------------------------------------
item(X2, 3.12, "Response", "1 km cell burned at least\nonce in 25 years", FIRE["dark"])
item(X2, 2.60, "Boosted regression trees", "3 predictor sets: full (20),\nreduced (8), final (5);\n10 spatial blocks", FIRE["dark"])
item(X2, 1.93, "Prior correction", "probability of burning, $P$", FIRE["dark"])

# ---- 3 Projection -------------------------------------------------------------------
item(X3, 3.12, "Present", "$P$ under 1981–2010\nclimate", FIRE["dark"])
item(X3, 2.52, "2041–2070", "$P$ for 5 GCMs × 3 SSPs,\ngHM held at 2020;\nextrapolation (MESS)", FIRE["dark"])

# ---- 4 Carbon at risk ---------------------------------------------------------------
item(X4, 3.12, "Expected loss", "irrecoverable carbon\nlost to fire over ~25\nyears, today and in\neach 2041–2070\nscenario", LOSS["dark"])
ax.text(X4, YN, "$L = P \\times C \\times A$", fontsize=S_TITLE, color=LOSS["deep"], va="center", ha="left")
item(X4, 0.74, "Summed by", "region, comuna,\necosystem and\nprotected area", LOSS["dark"])

# ---- flows --------------------------------------------------------------------------
yf = 2.66                                                   # fire stream line
flow([(1.52, yf), (X2 - 0.06, yf)], FIRE["mid"])
flow([(3.24, yf), (X3 - 0.06, yf)], FIRE["mid"])
xc = (XM0 + XN) / 2
flow([(4.70, yf), (xc, yf), (xc, YN + 0.05), (XN - 0.10, YN + 0.03)], FIRE["mid"],
     [Path.MOVETO, Path.CURVE4, Path.CURVE4, Path.CURVE4])
yc = 0.83                                                   # carbon stream line
flow([(1.55, yc), (XM0 - 0.15, yc), (xc, yc), (xc, YN - 0.05), (XN - 0.10, YN - 0.03)], CARB["mid"],
     [Path.MOVETO, Path.LINETO, Path.CURVE4, Path.CURVE4, Path.CURVE4])
ax.text((1.60 + XM0) / 2, yc + 0.06, "$C$, carbon density (Mg C ha$^{-1}$), and $A$, cell area; 300 m grid",
        fontsize=S_BODY, color=CARB["dark"], ha="center", va="bottom")
ax.text((1.60 + XM0) / 2, yc - 0.06, "carbon held at its 2024 value in every scenario",
        fontsize=S_BODY, color=CARB["dark"], ha="center", va="top", style="italic")
# future climate enters the projection only
yh = YN
flow([(1.52, 1.90), (1.64, 1.90), (1.64, yh), (1.78, yh), (3.26, yh), (3.40, yh), (3.40, 1.95)],
     GREY, [Path.MOVETO, Path.CURVE4, Path.CURVE4, Path.CURVE4, Path.LINETO, Path.CURVE3, Path.CURVE3],
     lw=0.8)
ax.text(2.52, yh + 0.04, "CMIP6 climate, 2041–2070", fontsize=S_BODY, color=GREY, ha="center", va="bottom")
# boundaries are used only to sum the losses
flow([(2.12, 0.11), (5.05, 0.11), (5.30, 0.11), (5.30, 0.44), (X4 - 0.06, 0.44)], GREY,
     [Path.MOVETO, Path.LINETO, Path.CURVE4, Path.CURVE4, Path.CURVE4], lw=0.7, ls=(0, (2, 2)))

# ---- the product --------------------------------------------------------------------
ax.add_patch(Circle((XN, YN), 0.15, fc=LOSS["dark"], ec="white", lw=1.2, zorder=3))
ax.text(XN, YN, "×", fontsize=S_TITLE, fontweight="bold", color="white", ha="center", va="center",
        zorder=4)
# small dots mark where the carbon, future-climate and boundary lines start
for (x, y), c in [((1.55, yc), CARB["mid"]), ((1.52, 1.90), GREY), ((2.12, 0.11), GREY)]:
    ax.add_patch(Circle((x, y), 0.028, fc=c, ec="none", zorder=3))
flow([(XN + 0.16, YN), (X4 - 0.05, YN)], LOSS["dark"])

if __name__ == "__main__":
    fig.savefig("fig_workflow.png", dpi=400)
    fig.savefig("fig_workflow.pdf")
