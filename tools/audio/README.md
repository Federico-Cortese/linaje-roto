# Audio de Linaje Roto

Música y efectos originales estilo Super Nintendo, generados por código (Python 3 + numpy + scipy + ffmpeg).

- `synth.py`: instrumentos (flauta, oboe, clarinete, cuerdas, arpa, metales, órgano, coro...), percusión y eco tipo SNES.
- `songs.py`: los temas. `python3 songs.py` los genera todos en `assets/audio/music/`; `python3 songs.py battle boss` solo esos.
- `sfx.py`: los efectos. `python3 sfx.py` los genera en `assets/audio/sfx/`.

Las melodías se escriben como texto: `"E5:1 F#5:.5 G5:.5 B5:2"` (nota y duración en tiempos, `r` es silencio).
Para cambiar un tema, editá su función en `songs.py` y volvé a generarlo. También podés reemplazar cualquier
`.ogg`/`.wav` por uno propio con el mismo nombre.
