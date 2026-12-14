"""Favicon : l'astérisque ✱ des titres, vert du site (--accent) sur le fond crème (--bg), carré aux coins arrondis.
    python3 scripts/favicon.py
Produit static/img/favicon.svg (glyphe converti en tracé, pour ne pas dépendre des polices du visiteur),
les PNG (32, 48, 96, 180, 192, 512 px) et favicon.ico (à la racine et dans img/).
"""
from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw

STATIC = Path(__file__).resolve().parent.parent / "static"
IMG = STATIC / "img"
POLICE = "/System/Library/Fonts/ZapfDingbats.ttf"
CARACTERE = "✱"  # ✱, le même que h1::before dans layouts/partials/style.html
VERT, CREME = "#3D481A", "#FAFAF8"
COTE, RAYON, TAILLE = 132, 22, 0.78  # taille de l'étoile : part du côté


def chemin():
    """Tracé de l'étoile, centré dans un carré de COTE unités."""
    police = TTFont(POLICE)
    glyphe = police.getGlyphSet()[police.getBestCmap()[ord(CARACTERE)]]
    bornes = BoundsPen(None)
    glyphe.draw(bornes)
    x0, y0, x1, y1 = bornes.bounds
    echelle = COTE * TAILLE / max(x1 - x0, y1 - y0)
    dx = (COTE - (x1 - x0) * echelle) / 2 - x0 * echelle
    dy = (COTE + (y1 - y0) * echelle) / 2 + y0 * echelle  # l'axe y de la police monte
    stylo = SVGPathPen(None, ntos=lambda v: f"{v:.2f}".rstrip("0").rstrip("."))
    glyphe.draw(TransformPen(stylo, (echelle, 0, 0, -echelle, dx, dy)))
    return stylo.getCommands()


def svg():
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {COTE} {COTE}">\n'
            f'<rect width="{COTE}" height="{COTE}" rx="{RAYON}" fill="{CREME}"/>\n'
            f'<path fill="{VERT}" d="{chemin()}"/>\n</svg>\n')


def png(cote):
    """Rendu par Quick Look (qlmanage) du SVG, puis réduction."""
    import subprocess, tempfile
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "f.svg"
        src.write_text(svg())
        subprocess.run(["qlmanage", "-t", "-s", "1024", "-o", tmp, str(src)], check=True, capture_output=True)
        im = Image.open(Path(tmp) / "f.svg.png").convert("RGBA")
    # Quick Look remplit les coins de blanc : on remet la transparence hors du carré arrondi
    masque = Image.new("L", im.size, 0)
    ImageDraw.Draw(masque).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius=im.width * RAYON / COTE, fill=255)
    im.putalpha(masque)
    return im.resize((cote, cote), Image.LANCZOS)


(IMG / "favicon.svg").write_text(svg())
for cote in (32, 48, 96, 192, 512):
    png(cote).save(IMG / f"favicon-{cote}x{cote}.png")
# Apple n'aime pas la transparence : fond plein, iOS arrondit lui-même les coins
pomme = Image.new("RGB", (180, 180), CREME)
pomme.paste(png(180), (0, 0), png(180))
pomme.save(IMG / "apple-touch-icon-180x180.png")
for ico in (STATIC / "favicon.ico", IMG / "favicon.ico"):
    png(256).save(ico, sizes=[(16, 16), (32, 32), (48, 48)])
print("favicon ✱ écrit")
