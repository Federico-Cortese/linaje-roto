"""Regenera todo el pixel art de assets/art (cambiá OUT en lib.py si hace falta)."""
import chars, tiles, objects, battle, items, swamp, fx, touch, mines, final_zones, caliz, titulo, vinetas, fondos_combate, enemigos, zonas_ocultas

for mod in (chars, tiles, objects, battle, items, swamp, fx, touch, mines, final_zones, caliz, titulo, vinetas, fondos_combate, enemigos, zonas_ocultas):
    mod.build()
print("arte listo")
