<div align="center">

# ⚔️ Linaje Roto

**RPG por turnos en pixel art para Android y PC, hecho con Godot 4**

*Un linaje roto puede aprenderlo todo.*

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-16k_líneas-355570)
![Android](https://img.shields.io/badge/Android-Google_Play-3DDC84?logo=android&logoColor=white)
![PC](https://img.shields.io/badge/PC-Windows_·_Linux-0078D6)
![Python](https://img.shields.io/badge/Python-arte_y_música_generados-3776AB?logo=python&logoColor=white)

<img src="docs/capturas/excalibur.gif" alt="Cinemática de Excalibur" width="560">

[**Descargar para PC**](https://github.com/Federico-Cortese/linaje-roto/releases/latest) ·
[Página del proyecto](https://federico-cortese.github.io) ·
[Servidor](https://github.com/Federico-Cortese/linaje-roto-server) ·
[Backoffice](https://github.com/Federico-Cortese/linaje-roto-backoffice) ·
[Infraestructura](https://github.com/Federico-Cortese/linaje-roto-infra)

</div>

---

## Qué es

Linaje Roto es un juego de rol por turnos que desarrollé de punta a punta durante mi **Práctica Profesionalizante** (agosto a diciembre de 2026), con Tulio como mentor. La idea del proyecto era aprender las herramientas con las que se trabaja hoy armando un producto real. Por eso no es solo el juego: tiene un **servidor en Go**, un **backoffice en Next.js** para administrar el contenido, **infraestructura en la nube como código** y está **publicado en Google Play**, donde sigue recibiendo actualizaciones a partir de las reseñas (va por la versión 1.6).

> Sos un *Marginado*: alguien sin apellido noble en quien igual despertó el poder del Cáliz del Linaje. Recorrés Valdoria juntando los fragmentos del Cáliz hasta enfrentar al Duque Varek, el que lo rompió.

## Capturas

| | |
|:---:|:---:|
| ![Menú principal](docs/capturas/01_titulo.png) | ![Mapa de Raíz Baja](docs/capturas/02_mapa.png) |
| Menú principal | Mapa (Raíz Baja) |
| ![Combate](docs/capturas/03_combate.png) | ![Árbol de habilidades](docs/capturas/04_arbol_habilidades.png) |
| Combate por turnos | Árbol de habilidades (cadenas de mejoras) |
| ![Cinemática de Excalibur](docs/capturas/06_cinematica_excalibur.jpg) | ![Ulti del jefe final](docs/capturas/07_ulti_jefe_final.jpg) |
| Cinemática de una ulti | Ulti del jefe final |
| ![Despertar del Héroe](docs/capturas/08_despertar_heroe.jpg) | ![Revancha de jefes](docs/capturas/09_revancha_jefes.png) |
| Escena de historia: el despertar del Héroe | Revancha de jefes en la Arena |

## Lo que tiene el juego

- **Combate por turnos** con técnicas, magias y ultis: elementos y debilidades, estados (veneno, quemadura, aturdimiento...), puntos de técnica, tiempos de recarga y modo rápido x2.
- **Más de 30 cinemáticas** de ultis, jefes e historia, armadas con nodos, partículas y tweens en tiempo real (sin video).
- **Progresión:** 3 ramas de habilidades (guerrero, mago, asesino) con **85 habilidades** en cadenas de mejoras, **23 clases** con evoluciones a los niveles 7, 17 y 27 y una clase secreta.
- **Mundo:** 11 mapas, 32 enemigos, **8 jefes** con su propio tema musical, 23 misiones y 155 objetos.
- **Contenido extra:** Arena por oleadas, revancha de jefes con trofeos únicos, Nueva partida+, 21 logros, bestiario, viaje rápido y tiendas.
- **Pensado para el celular:** joystick y botones táctiles, interfaz adaptada a pantallas chicas y actualizaciones dentro de la app con Google Play.

## Arte y música hechos con código

Todo el pixel art y el audio salen de scripts propios, no de paquetes de assets:

- [`tools/art/`](tools/art): scripts de **Python + Pillow** que dibujan los personajes, enemigos, mapas, íconos e interfaz (más de 560 imágenes).
- [`tools/audio/`](tools/audio): un **sintetizador estilo Super Nintendo** en Python (numpy + scipy) con instrumentos, percusión y eco. Las **24 canciones** y los **56 efectos** se escriben como texto (`"E5:1 F#5:.5 G5:.5"`) y se generan con un comando.
- [`tools/godot_gen/`](tools/godot_gen): generadores que arman las escenas de Godot (mapas, TileSets, SpriteFrames) a partir de ese arte.

## Arquitectura

```mermaid
flowchart LR
    J["🎮 Juego<br/>Godot 4 · Android"] -->|HTTPS + JWT| S["⚙️ Servidor<br/>Go"]
    B["🛠️ Backoffice<br/>Next.js"] --> DB[("🐘 PostgreSQL<br/>Neon")]
    S --> DB
    G["🔑 Google Sign-In"] -.-> S
    subgraph Nube["Google Cloud Run + Cloudflare (Pulumi)"]
        S
        B
    end
```

- El **catálogo** (enemigos, habilidades, clases, objetos, tiendas y misiones) vive en la base y se edita desde el backoffice, sin tocar el juego. El juego lo descarga al iniciar sesión.
- Las **partidas** (3 por cuenta) se guardan en el servidor y se validan antes de guardarse.
- El login es con **Google**: en Android es nativo, con Credential Manager, mediante un plugin propio en Java ([`tools/android_plugin/`](tools/android_plugin)).

### Versión sin internet (rama [`offline`](https://github.com/Federico-Cortese/linaje-roto/tree/offline))

Como los servicios en la nube no van a quedar prendidos para siempre, armé una versión que no depende de nada externo: el catálogo viene adentro del juego (`data/*.json`), las partidas se guardan en el dispositivo (con escritura atómica y copia de respaldo) y se exporta para **Windows y Linux** además de Android. Para eso reemplacé la capa de red manteniendo la misma interfaz, así que el resto del juego no cambió.

## Cómo se trabajó

El proyecto se organizó con metodología ágil: tareas en **Trello**, una **daily** todos los días y **sprints de dos semanas**.

| Sprint | Objetivo |
|---|---|
| 1 | Backoffice con React y Node.js |
| 2 | Servidor en Go, conectado al backoffice y a la base |
| 3 | Prototipo del juego en Godot |
| 4 | Todo en la nube: dejar de depender de mi localhost |
| 5+ | Juego pulido, publicación en Google Play y actualizaciones a partir de las reseñas |

## Qué aprendí

- **Desarrollo full stack de punta a punta:** cliente, API, base de datos, panel de administración e infraestructura.
- **Diseño de juegos:** sistemas de combate, curvas de progresión, balance y cómo se siente cada cosa en la mano del jugador.
- **Publicar y mantener un producto:** firma de la app, requisitos de Google Play, versiones, migraciones de datos y no romperle las partidas a nadie al actualizar.
- **Trabajar con metodología ágil** y comunicar avances y bloqueos a tiempo.

## Cómo correrlo

1. Instalá [Godot 4.7](https://godotengine.org/download).
2. Cloná el repo y abrí `project.godot`.
3. Para jugar sin servidor, usá la rama `offline`: `git checkout offline` y apretá F5.

La rama `main` es la versión de Google Play y necesita el [servidor](https://github.com/Federico-Cortese/linaje-roto-server) corriendo (desde el editor usa `http://localhost:8080`).

**Controles en PC:** flechas o WASD para moverse, E o Espacio para hablar, Q para la misión, I o Tab para el inventario, F11 para pantalla completa.

## Estructura

```
scripts/        lógica del juego (GDScript): combate, cinemáticas, autoloads, UI
scenes/         mapas, combate e interfaz
assets/         arte, música y efectos (generados por tools/)
tools/art       generadores de pixel art (Python + Pillow)
tools/audio     sintetizador y canciones (Python + numpy)
tools/godot_gen generadores de escenas
docs/           historia y plan del juego
```

---

Hecho por **Federico Cortese** · [GitHub](https://github.com/Federico-Cortese)
