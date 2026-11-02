"""Regenera todo el pixel art de assets/art (cambiá OUT en lib.py si hace falta)."""
import chars, tiles, objects, battle, items, scenes, swamp, fx, touch, mines, final_zones

for mod in (chars, tiles, objects, battle, items, scenes, swamp, fx, touch, mines, final_zones):
    mod.build()
print("arte listo")
