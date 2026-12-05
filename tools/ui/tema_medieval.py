"""Conecta los botones medievales (assets/ui/buttons, de tools/art/botones.py) al Theme.

Cambia los StyleBoxFlat de Btn*/Button (normal, hover, pressed, hover_pressed, disabled) por
StyleBoxTexture con márgenes de 18 px, conservando los márgenes de contenido de antes.
El foco queda como estaba. Se puede correr más de una vez (si ya está hecho, no cambia nada)."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
THEME = ROOT / "assets/ui/game_theme.tres"
STATE_PNG = {"normal": "normal", "hover": "hover", "pressed": "pressed", "hover_pressed": "pressed", "disabled": "disabled"}
MARGIN = 18

s = THEME.read_text(encoding="utf-8")
subs = {m.group(2): (m.group(1), m.group(3)) for m in re.finditer(
    r'\[sub_resource type="(\w+)" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', s, re.S)}
refs = re.findall(r'^((?:Btn\w+|Button)/styles/(normal|hover|pressed|hover_pressed|disabled)) = SubResource\("([^"]+)"\)$', s, re.M)
todo = [(k, st, sid) for k, st, sid in refs if subs[sid][0] == "StyleBoxFlat"]
if not todo:
    print("ya estaba")
    sys.exit(0)

ext_lines, sub_blocks, replaced = [], [], set()
for key, state, sid in todo:
    var = key.split("/")[0]
    png = f"res://assets/ui/buttons/{var}_{STATE_PNG[state]}.png"
    if not (ROOT / png.replace("res://", "")).exists():
        continue
    ext_id = f"btn_{var}_{STATE_PNG[state]}"
    if ext_id not in {e[0] for e in ext_lines}:
        ext_lines.append((ext_id, png))
    body = subs[sid][1]
    cm = dict(re.findall(r'content_margin_(\w+) = ([\d.]+)', body))
    new_id = f"StyleBoxTexture_{var}_{state}"
    block = [f'[sub_resource type="StyleBoxTexture" id="{new_id}"]',
             f'content_margin_left = {cm.get("left", "12.0")}', f'content_margin_top = {cm.get("top", "8.0")}',
             f'content_margin_right = {cm.get("right", "12.0")}', f'content_margin_bottom = {cm.get("bottom", "8.0")}',
             f'texture = ExtResource("{ext_id}")']
    block += [f"texture_margin_{side} = {MARGIN}.0" for side in ("left", "top", "right", "bottom")]
    sub_blocks.append("\n".join(block))
    s = s.replace(f'{key} = SubResource("{sid}")', f'{key} = SubResource("{new_id}")')
    replaced.add(sid)

# quitar los StyleBoxFlat que ya no usa nadie
for sid in replaced:
    if f'SubResource("{sid}")' not in s:
        s = re.sub(r'\[sub_resource type="StyleBoxFlat" id="%s"\]\n.*?(?=\n\[|\Z)\n?' % re.escape(sid), "", s, flags=re.S)

ext_text = "".join(f'[ext_resource type="Texture2D" path="{p}" id="{i}"]\n' for i, p in ext_lines)
first_sub = s.index("[sub_resource")
s = s[:first_sub] + ext_text + "\n" + s[first_sub:]
res = s.index("\n[resource]")
s = s[:res] + "\n" + "\n\n".join(sub_blocks) + "\n" + s[res:]
s = re.sub(r"\n{3,}", "\n\n", s)
THEME.write_text(s, encoding="utf-8")
print(f"{len(sub_blocks)} estilos cambiados, {len(ext_lines)} texturas")
