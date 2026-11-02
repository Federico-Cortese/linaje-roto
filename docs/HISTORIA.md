# Linaje Roto: historia y plan del juego

Este archivo es la referencia de la historia, las zonas y el equilibrio. Si algo cambia, se actualiza acá.

## El mundo

- **Valdoria.** Durante siglos el **Cáliz del Linaje** bendijo a cada casa noble con una de tres líneas:
  - **Yunque**: los fuertes (rama guerrero, estadística fuerza).
  - **Astro**: los que dominan la magia (rama mago, estadística magia/mente).
  - **Niebla**: los rápidos y precisos (rama asesino, estadística agilidad).
  - La gente común no tenía ninguna.
- **La Quiebra.** Hace veinte años el **Duque Varek Altalinaje** quiso beber el Cáliz entero para tener las tres líneas. El Cáliz estalló y sus fragmentos se dispersaron por el reino.
- **Los Marginados.** Desde la Quiebra, el poder despierta en gente sin apellido. Los nobles los llaman Marginados. Varek los caza con los soldados de la **Casa Pura**.
- **El protagonista** es un mozo de cuadra de Raíz Baja, sin linaje... o con uno roto. Lo acompaña **Moco**, un slime parlante desterrado por el Rey Gelatino por ser "demasiado sólido".

## Recorrido

| # | Zona | Tipo | Enemigos (Nv) | Jefe (Nv) | Fragmento |
|---|------|------|---------------|-----------|-----------|
| 1 | Raíz Baja | pueblo | — | — | — |
| 2 | Bosque Susurrante | zona | slime, hongo saltarín, lobo sarnoso (1-3) | Rey Gelatino (5) | 1 |
| 3 | Pantano Lodazal | zona | rana venenosa, mosquito colosal, espantapájaros (5-7) | Bruja Cenagosa (9) | 2 |
| 4 | Paso del Cuervo | pueblo de montaña | — | — | — |
| 5 | Minas de Hierroviejo | zona (Yunque) | murciélago de mina, gólem de hierro, guardia de la Casa Pura (10-13) | Capataz Brunn (15) | 3 |
| 6 | Archivo del Astro | zona (Astro) | libros, armaduras vacías, espectros (~16-19) | La Archivista (~20) | 4 |
| 7 | Barrios de la Niebla | zona (Niebla) | ladrones, soldados de la Casa Pura (~21-24) | Capitana Selene (~25) | 5 |
| 8 | Ciudadela Altalinaje | mazmorra final | élite de la Casa Pura (~26-29) | Duque Varek (~30) | — |

### Acto I (hecho)
Raíz Baja → Bosque Susurrante → Pantano Lodazal. Ilse, que no duerme desde la Quiebra, cuenta que la Bruja Cenagosa guarda un fragmento.

### Acto II
- **Paso del Cuervo.** Pueblo minero en la montaña, al norte del pantano (la salida se abre al vencer a la Bruja). La Casa Pura ocupó las minas y obliga a los Marginados a picar piedra buscando fragmentos.
  - Tora: posadera de "El Cuervo Dormido". Descanso y misión.
  - Brida: herrera. Equipo para las tres ramas y misión.
  - Gaspar: buhonero. Pociones y accesorios.
  - Abuelo Tadeo: minero viejo. Su nieto Nico está preso en la mina.
  - Lina: refugiada Marginada. Misión.
- **Minas de Hierroviejo.** Jefe: **Capataz Brunn**, un noble menor de la Casa Pura con un látigo. Al vencerlo se libera a los mineros y se obtiene el fragmento 3.
- **Archivo del Astro.** La biblioteca en ruinas de donde escapó Fen. Jefa: **la Archivista**.
- **Barrios de la Niebla.** Afueras de la capital. Jefa: **Capitana Selene**, la cazadora de Marginados de Varek.

### Acto III
- **Ciudadela Altalinaje.** El castillo de Varek. Varek tiene el Cáliz roto adentro: es el jefe final.

## Finales

- **Clase secreta Héroe.** Si llegás al jefe final **sin haber cambiado nunca de clase** (seguís siendo Marginado), durante el combate contra Varek tu linaje roto despierta y te convertís en **Héroe**. Esa clase no pide nivel.
- **Final verdadero:** vencer a Varek como Héroe.
- **Final normal:** vencer a Varek habiendo cambiado de clase. Termina con un texto del estilo *"La leyenda del héroe dice..."* que da una pista, para que en una segunda partida el jugador deduzca que el final verdadero pide algo más.

## Equilibrio

- **Sin grindeo.** Recorriendo cada zona una vez (unos 7-12 combates) y haciendo sus misiones se llega al nivel justo para su jefe. Si te pasás de nivel, los enemigos dan menos XP (-25% por nivel); si estás por debajo, dan más (+25% por nivel).
- **Curva de XP:** `40 * nivel^1.3` (40, 98, 167, 243...).
- **Clases:** se mantienen en Nv 10 (1 fragmento), Nv 20 (2 fragmentos) y Nv 30 (3 fragmentos).
- **Habilidades:** técnicas y magias suben a Nv 2 con 5 usos y a Nv 3 con 10 más; los básicos, con 10 y 20.
- **Simulador:** `tools/balance/progresion.py` (Acto I) y `tools/balance/acto2.py` (nivel esperado al llegar a cada jefe).

| Llegada | Directo | Con misiones |
|---------|---------|--------------|
| Rey Gelatino (Nv 5) | Nv 3-4 | Nv 5 |
| Bruja Cenagosa (Nv 9) | Nv 7 | Nv 8 |
| Capataz Brunn (Nv 15) | Nv 12-13 | Nv 14 |
