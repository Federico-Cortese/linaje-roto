"""Regenera todo el pixel art de assets/art (cambiá OUT en lib.py si hace falta)."""
import chars, tiles, objects, battle, items, scenes

for mod in (chars, tiles, objects, battle, items, scenes):
    mod.build()
print("arte listo")
