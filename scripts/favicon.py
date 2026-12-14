"""Favicon : les initiales JP en Georgia gras, crème sur le vert du site (--accent), carré aux coins arrondis.
    python3 scripts/favicon.py
Produit static/img/favicon.svg (lettres converties en tracés, pour ne pas dépendre des polices du visiteur),
les PNG (32, 48, 96, 180, 192, 512 px) et favicon.ico (à la racine et dans img/).
"""
from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

STATIC = Path(__file__).resolve().parent.parent / "static"
IMG = STATIC / "img"
POLICE = "/System/Library/Fonts/Supplemental/Georgia Bold.ttf"
VERT, CREME = "#3D481A", "#FAFAF8"
TEXTE, COTE, RAYON, HAUTEUR = "JP", 132, 22, 0.56  # hauteur des lettres : part du côté


def svg():
    police = TTFont(POLICE)
    glyphes, cmap = police.getGlyphSet(), police.getBestCmap()
    noms = [cmap[ord(c)] for c in TEXTE]
    # Contour des lettres placées côte à côte, en unités de la police
    bornes, x = BoundsPen(glyphes), 0
    for nom in noms:
        glyphes[nom].draw(TransformPen(bornes, (1, 0, 0, 1, x, 0)))
        x += glyphes[nom].width
    x0, y0, x1, y1 = bornes.bounds
    echelle = COTE * HAUTEUR / (y1 - y0)
    dx = (COTE - (x1 - x0) * echelle) / 2 - x0 * echelle
    dy = (COTE + (y1 - y0) * echelle) / 2 + y0 * echelle  # l'axe y de la police monte
    stylo, x = SVGPathPen(glyphes), 0
    for nom in noms:
        glyphes[nom].draw(TransformPen(stylo, (echelle, 0, 0, -echelle, dx + x * echelle, dy)))
        x += glyphes[nom].width
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {COTE} {COTE}">\n'
            f'<rect width="{COTE}" height="{COTE}" rx="{RAYON}" fill="{VERT}"/>\n'
            f'<path fill="{CREME}" d="{stylo.getCommands()}"/>\n</svg>\n')


def png(cote):
    grand = 1024
    im = Image.new("RGBA", (grand, grand), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, grand - 1, grand - 1], radius=grand * RAYON / COTE, fill=VERT)
    f = ImageFont.truetype(POLICE, 100)
    b = d.textbbox((0, 0), TEXTE, font=f)
    f = ImageFont.truetype(POLICE, round(100 * grand * HAUTEUR / (b[3] - b[1])))
    b = d.textbbox((0, 0), TEXTE, font=f)
    d.text(((grand - b[2] - b[0]) / 2, (grand - b[3] - b[1]) / 2), TEXTE, font=f, fill=CREME)
    return im.resize((cote, cote), Image.LANCZOS)


(IMG / "favicon.svg").write_text(svg())
for cote in (32, 48, 96, 192, 512):
    png(cote).save(IMG / f"favicon-{cote}x{cote}.png")
# Apple n'aime pas la transparence : fond plein, iOS arrondit lui-même les coins
pomme = Image.new("RGB", (180, 180), VERT)
pomme.paste(png(180), (0, 0), png(180))
pomme.save(IMG / "apple-touch-icon-180x180.png")
for ico in (STATIC / "favicon.ico", IMG / "favicon.ico"):
    png(256).save(ico, sizes=[(16, 16), (32, 32), (48, 48)])
print("favicon JP écrit")
