# Herramientas (no forman parte del juego)

Godot ignora esta carpeta (`.gdignore`).

- `art/`: scripts de Python (Pillow) que dibujan el pixel art de `assets/art/`.
  `python3 make_all.py` regenera todos los PNG. Después abrí Godot para que los reimporte.
- `godot_gen/`: generadores que arman las escenas a partir del arte (mapas, UI, SpriteFrames, TileSet).
  Para usarlos, copiá el script a `res://_gen/`, creá una escena con un `Node` que lo tenga
  y ejecutala. Ojo: sobrescriben las escenas que generan (por ejemplo los mapas), así que
  si editaste un mapa a mano en el editor, esos cambios se pierden.

Los mapas (`scenes/maps/*.tscn`) se pueden editar directamente en el editor de Godot:
pintá tiles en las capas Ground/Detail y mové objetos y NPCs dentro de Objects.
