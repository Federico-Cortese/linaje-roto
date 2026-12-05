"""Íconos de las piezas que completan los sets de guerrero, mago y asesino en cada tienda.

Salen de los dibujos de items.py teñidos según la zona: hierro y cuero en el pueblo, acero y
cuervo en el Paso, rúnico/estelar/sombra en el Archivo y plata/luna/niebla en los Barrios."""
from lib import *
import items as it
from zonas_ocultas import recolor

def _mul(img, rgb):
    """Tiñe multiplicando el color (sirve para los metales grises, que no tienen tono)."""
    out = img.copy()
    px_ = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px_[x, y]
            if a and r + g + b > 90:
                px_[x, y] = (min(255, int(r * rgb[0])), min(255, int(g * rgb[1])), min(255, int(b * rgb[2])), a)
    return out


# id: (dibujo, tono 0..1 o None, saturación, brillo, mezcla)
SETS = {
    # pueblo
    "botas_hierro": (lambda: it.boots("old"), 0.6, 0.15, 1.15, 1.0),
    "capucha_arcana": (lambda: it.helmet("hood"), 0.75, 1.1, 1.0, 0.9),
    "calzas_arcanas": (lambda: it.pants("leather"), 0.75, 0.9, 0.95, 0.9),
    "sandalias_aprendiz": (lambda: it.boots("wind"), 0.33, 0.7, 1.0, 0.6),
    "jubon_cuero": (lambda: it.chest("mail"), 0.08, 0.7, 0.8, 0.9),
    "calzas_ladron": (lambda: it.pants("leather"), 0.3, 0.45, 0.75, 0.6),
    # Paso del Cuervo (Brida)
    "botas_acero": (lambda: it.boots("old"), 0.58, 0.2, 1.25, 1.0),
    "capucha_runica": (lambda: it.helmet("hood"), 0.6, 1.1, 1.05, 0.9),
    "calzas_runicas": (lambda: it.pants("leather"), 0.6, 1.0, 1.0, 0.9),
    "zapatos_runicos": (lambda: it.boots("wind"), 0.6, 1.0, 1.0, 0.9),
    "capucha_cuervo": (lambda: it.helmet("hood"), 0.65, 0.35, 0.55, 1.0),
    "calzas_cuervo": (lambda: it.pants("leather"), 0.65, 0.35, 0.55, 1.0),
    "botas_cuervo": (lambda: it.boots("wind"), 0.65, 0.35, 0.55, 1.0),
    # Archivo del Astro (campamento de Fen)
    "yelmo_runico": (lambda: _mul(it.helmet("iron"), (0.75, 0.9, 1.3)), None, 1.0, 1.0, 0.0),
    "grebas_runicas": (lambda: _mul(it.pants("iron"), (0.75, 0.9, 1.3)), None, 1.0, 1.0, 0.0),
    "sabatones_runicos": (lambda: _mul(recolor(it.boots("old"), hue=0.58, sat=0.2, val=1.25, mix=1.0), (0.75, 0.9, 1.3)), None, 1.0, 1.0, 0.0),
    "calzas_estelares": (lambda: it.pants("leather"), 0.68, 1.2, 0.85, 1.0),
    "sandalias_estelares": (lambda: it.boots("wind"), 0.68, 1.2, 0.9, 1.0),
    "mascara_sombra": (lambda: it.helmet("hood"), 0.78, 0.8, 0.6, 1.0),
    "calzas_sombra": (lambda: it.pants("leather"), 0.78, 0.8, 0.6, 1.0),
    "botas_sombra": (lambda: it.boots("wind"), 0.78, 0.8, 0.6, 1.0),
    # Barrios de la Niebla (Mora)
    "sabatones_plata": (lambda: it.boots("old"), 0.6, 0.1, 1.45, 1.0),
    "diadema_lunar": (lambda: it.helmet("fancy"), 0.52, 0.5, 1.3, 0.9),
    "calzas_lunares": (lambda: it.pants("leather"), 0.52, 0.6, 1.25, 0.9),
    "zapatillas_lunares": (lambda: it.boots("wind"), 0.52, 0.6, 1.25, 0.9),
    "capucha_niebla": (lambda: it.helmet("hood"), 0.47, 0.3, 0.95, 1.0),
    "calzas_niebla": (lambda: it.pants("leather"), 0.47, 0.3, 0.95, 1.0),
}


def emblema():
    """Emblema del Linaje Eterno (premio de la Nueva partida+): el Cáliz dorado con destellos."""
    img = recolor(it.amulet("caliz"), hue=0.13, sat=1.2, val=1.25, mix=0.9)
    for (x, y) in ((2, 2), (13, 3), (12, 13), (3, 12), (8, 1)):
        px(img, x, y, P["white"])
    return img


def build():
    save(emblema(), "items/emblema_linaje.png")
    for name, (fn, hue, sat, val, mix) in SETS.items():
        img = fn()
        if mix > 0:
            img = recolor(img, hue=hue, sat=sat, val=val, mix=mix)
        save(img, f"items/{name}.png")


if __name__ == "__main__":
    build()
    print("sets ok")
