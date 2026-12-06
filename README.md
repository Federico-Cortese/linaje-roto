# Versión sin internet

Este proyecto es una copia de Linaje Roto 1.6.0 que no necesita servidor, base de datos ni cuenta de Google.

- **Catálogo:** los ítems, habilidades, clases, enemigos, tiendas y misiones vienen en `data/*.json`
  (el mismo formato que respondía el servidor). Los lee `APIService.gd`.
- **Partidas:** hasta 3, en el dispositivo de quien juega (`user://partidas/partida_N.json`, con una copia `.bak`).
  - Windows: `%APPDATA%\LinajeRotoOffline\partidas`
  - Linux: `~/.local/share/LinajeRotoOffline/partidas`
  - Android: dentro de los datos de la app (se borran si se desinstala).
- **PC:** se juega con teclado y mouse: flechas o WASD para moverse, E o Espacio para hablar, Q para la misión, I o Tab para el inventario. F11 o Alt+Enter: pantalla completa.

## Volver a generar el catálogo

Si cambiás algo en el backoffice mientras exista la base, con Docker abierto y desde esta carpeta:

```powershell
.\tools\offline\exportar_catalogo.ps1
```

Lee la base local (`postgres-game`) con `catalogo.sql` y reescribe `data/*.json`.

## Exportar

En Godot: Proyecto → Exportar → elegí **Windows Desktop**, **Linux** o **Android** → Exportar proyecto.
Los ejecutables quedan en `build/`. El APK de Android se instala aparte del juego de la Play Store
(usa otro nombre de paquete: `com.wasabi.linajeroto.offline`) y hay que firmarlo con un keystore
(Editor → Configuración del editor → Exportar → Android, o el mismo de siempre).
