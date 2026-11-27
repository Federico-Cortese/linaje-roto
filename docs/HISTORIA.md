# Linaje Roto: historia y plan del juego

Este archivo es la referencia de la historia, las zonas y el equilibrio. Si algo cambia, se actualiza acá.

> Los nombres de los equipos definitivos ("de los mil...", "de los cien...", "de las dos mil...") son en honor a un amigo que probó el juego desde el principio.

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
| 6 | Archivo del Astro | zona (Astro) | grimorio volador, armadura vacía, espectro erudito (16-19) | La Archivista (20) | 4 |
| 7 | Barrios de la Niebla | zona (Niebla) con refugio | ladrón de la Niebla, perro de guerra, alquimista de la Casa Pura (21-24) | Capitana Selene (25) | 5 |
| 8 | Ciudadela Altalinaje | mazmorra final | caballero y mago de la Casa Pura, quimera del Cáliz (26-29) | Duque Varek (30) | — |

Cada salida hacia la zona siguiente está cerrada hasta vencer al jefe de la zona actual (Moco te frena y explica por qué).

### Acto I (hecho)
Raíz Baja → Bosque Susurrante → Pantano Lodazal. Ilse, que no duerme desde la Quiebra, cuenta que la Bruja Cenagosa guarda un fragmento.

### Acto II
- **Paso del Cuervo.** Pueblo minero en la montaña, al norte del pantano (la salida se abre al vencer a la Bruja). La Casa Pura ocupó las minas y obliga a los Marginados a picar piedra buscando fragmentos.
  - Tora: posadera de "El Cuervo Dormido". Descanso y misión.
  - Brida: herrera. Equipo para las tres ramas y misión.
  - Gaspar: buhonero. Pociones y accesorios.
  - Abuelo Tadeo: minero viejo. Su nieto Nico está preso en la mina.
  - Lina: refugiada Marginada. Misión.
- **Minas de Hierroviejo.** Jefe: **Capataz Brunn**, un noble menor de la Casa Pura con un látigo. Al vencerlo aparece Nico liberado y se obtiene el fragmento 3. Nico cuenta que Brunn mandaba los fragmentos al Archivo.
- **Archivo del Astro** (al este del Paso). La biblioteca en ruinas de donde echaron a Fen.
  - Fen te alcanza y arma un campamento con tienda en la entrada. Cuenta que estudió diez años con la Archivista y que investigaba cómo arreglar el Cáliz sin que nadie lo beba.
  - Ozías, el fantasma de un lector, quiere silencio.
  - Jefa: **la Archivista**, maestra de Fen. Te roba PT. Al vencerla se rinde y revela el plan: Varek lleva el **corazón del Cáliz** en el pecho desde la Quiebra y quiere juntar los fragmentos para beberlo entero otra vez. Cada fragmento que juntás, se lo acercás. Fragmento 4.
- **Barrios de la Niebla** (al este del Archivo). Afueras de la capital, de noche, con canales.
  - **Nilo**, el del callejón de Raíz Baja, era de la vieja guardia de la Niebla: lo mandaron a vigilar al chico del linaje roto.
  - El refugio de los Marginados: Sor Alba (descanso), Mora (tienda) y Pip, que busca a su perro Bigote.
  - Jefa: **Capitana Selene**, la cazadora de Varek. Antes era una Marginada de la Niebla; Varek le dio un apellido y de comer. Al vencerla elige volver con los suyos, te deja su estoque y la llave de la Ciudadela. Fragmento 5.

### Camino oculto: el Santuario del Cáliz
- Al lado del pozo de la plaza de Raíz Baja hay una **losa con un cáliz tallado y cinco huecos**. Se ve desde el principio; cada fragmento que juntás enciende un hueco.
- Con los cinco se corre y baja al **Santuario del Cáliz**, un mapa chico debajo del pozo (sin enemigos). Moco lo insinúa al vencer a Selene y si le hablás en Raíz Baja o en los Barrios.
- En el altar está el Cáliz entero salvo el corazón. Ofrece tres armas únicas y te quedás con **una sola, una vez por partida** (`story_flags.arma_caliz`): Espada de los mil guerreros (fuerza), Bastón de los mil astros (mente) o Cuchillo de los mil augurios (agilidad). Nivel 24, no se venden.
- Elegir un arma no cambia la clase: un Marginado sigue camino al final verdadero.
- Los fragmentos **nunca se gastan**: sirven para evolucionar, abrir el Santuario y que Varek acepte pelear.

### Zonas ocultas (opcionales)
- **Cumbre del Cuervo** (Nv ~20). En el Paso del Cuervo, al lado de una escalera tallada en el acantilado, espera **la Centinela**: una guerrera vieja que cuida la cumbre hace cuarenta años. Su misión *La prueba de la Centinela* (desde Nv 18) abre la escalera. Arriba: lobos de las nieves, espíritus de la ventisca y bandidos. En la cima la enfrentás (jefa, débil al rayo). Si le ganás, elegís **uno de tres sellos**: Sello de las dos mil penurias (guerrero: robo de vida y guardia) · de las dos mil estrellas (mago: maná por turno y daño mágico) · de las dos mil cuchillas (asesino: crítico y críticos más fuertes).
- **Veta Profunda** (Nv ~26, antes de Varek). Maese Orvan (Raíz Baja) ofrece *El metal del cielo* desde Nv 24: al fondo de las Minas de Hierroviejo hay una grieta que brilla violeta, donde duerme el **Ferrastral**. Adentro: murciélagos de cristal, gólems de ferrastral y mineros perdidos. Al fondo, el **Coloso de Ferrastral** (débil al rayo y a lo contundente) suelta el metal. Orvan forja la **armadura de Ferrastral**: casco, pechera, pantalones y botas, y de cada pieza elegís la versión de caballero (*de los cien caminos*), mago (*de los cien sabios*) o asesino (*de las cien sombras*).
- Las tres recompensas son únicas (no se venden) y no cambian la clase: un Marginado puede usarlas sin perder el final verdadero.

### Acto III
- **Ciudadela Altalinaje** (al norte de los Barrios). Varek espera en el salón del trono, al lado del altar roto del Cáliz. No pelea si no llevás los cinco fragmentos.
  - Si seguís siendo Marginado, Varek se sorprende: "Ni siquiera elegiste una línea". Moco: "Roto no es lo mismo que vacío".

## El Héroe y los finales

### El despertar (cinemática al empezar la pelea con Varek)
Si llegás a Varek **sin haber cambiado nunca de clase** (seguís siendo Marginado):
1. Varek se burla ("Un Marginado. Sin línea, sin apellido, sin nada...") y te derriba de un solo golpe.
2. Todo se oscurece. Moco aparece flotando y te habla: pudiste elegir el Yunque, el Astro o la Niebla y nunca usaste el poder de las ramas para ser otro; lo roto también puede unir; demostraste que sos digno.
3. Moco se vuelve luz y entra en vos. Te levantás como **Héroe**: armadura blanca brillante, aura de luz y la música cambia al tema del Héroe (la melodía del título, heroica).
4. Varek no lo puede creer. Moco, desde adentro: "Llená la barra de PT hasta 200 y mostrale Excalibur."

### La clase Héroe
- Secreta, no pide nivel, +15% a vida, maná, ataque y defensa.
- Sus habilidades escalan con **todas** las estadísticas (60% de fuerza + magia + agilidad) y llenan rápido la barra de PT:
  - **Corte del Linaje**: reemplaza al ataque básico (45 PT por uso).
  - **Luz del Marginado**: técnica, dos cortes de luz. Se suma como quinta opción en Técnicas.
  - **Gracia de Moco**: magia que cura y protege. Se suma como quinta opción en Magias.
- **Ulti: Excalibur.** La espada se vuelve de luz y crece hasta el cielo.
- Contra el Héroe, **Varek solo cae ante Excalibur con 200 PT**: cualquier otro golpe lo deja con 1 de vida ("el escudo del Cáliz lo protege"). Con 200 PT se ve la cinemática completa: el héroe alza la espada, brilla en dorado, crece gigante y cae sobre Varek. Ahí empieza el final verdadero.
- Si llegás con cualquier otra clase, Varek se vence de forma normal.

### Finales
- **Final verdadero** (vencer a Varek como Héroe): el Cáliz se rearma en tus manos con las tres líneas y ninguna. Desde ese día el poder no se hereda; el Cáliz queda en la plaza de Raíz Baja. Fen reabre el Archivo para todos, Selene y Nilo cuidan los Barrios, Nico pica piedra porque quiere, Ilse duerme y Moco vuelve al Reino Gelatina como rey.
- **Final normal** (vencer a Varek habiendo cambiado de clase): los fragmentos se apagan, una sola línea no alcanza para unir las tres. Termina con: *"La leyenda del héroe dice que el Cáliz solo se rearma en manos de quien nunca renegó de su linaje roto. De quien llegó al final siendo el que era al principio."* y *"FIN... ¿o no?"*.
- El final queda guardado en la partida (bandera `ending`: `true` o `normal`).

## Ultis

- Cada clase trae su ulti (el Marginado no tiene). Al evolucionar, la nueva reemplaza a la anterior.
- Botón **Ulti** en el combate: se activa con **100 PT o más** y gasta todos los PT.
- Cuantos más PT por encima de 100, más fuerte: x1 con 100 PT, x1,25 con 150, **x1,5 con 200**. En las ultis de daño multiplica el daño; en las de curar o potenciar, multiplica esos efectos.
- Se cargan en el backoffice como habilidades de tipo "ulti" con la clase en "Clase requerida" (migración 011).

| Clase | Ulti | Qué hace |
|-------|------|----------|
| Escudero | Muralla del Yunque | Escudo enorme y guardia |
| Aprendiz | Lluvia de Astros | 3 golpes de magia |
| Ratero | Mil Cortes | 5 cortes certeros |
| Caballero | Juicio del Baluarte | Golpe fuerte + debilita |
| Templario | Sello Sagrado | Cura, purifica y escudo |
| Mercenario | Golpe a Sueldo | Crítico seguro + más oro |
| Mago de batalla | Filo Astral | Golpe híbrido fuerza y magia |
| Hechicero | Meteoro Arcano | Gran daño mágico + quemadura |
| Ilusionista | Mil Espejos | Evasión + contraataque |
| Duelista | Danza de Acero | 4 estocadas certeras |
| Asesino | Sentencia | Ejecuta enemigos heridos |
| Brujo sombrío | Pacto Sombrío | Roba vida y maldice |
| Paladín del Yunque | Martillo del Yunque Eterno | Golpe enorme + aturde |
| Maestro de Esgrima | Estocada Perfecta | Crítico seguro que perfora |
| Espadachín Arcano | Runa Final | Híbrido + quemadura |
| Archimago | Supernova | El golpe mágico más fuerte |
| Cruzado del Astro | Estrella Guardiana | Cura total, regeneración y escudo |
| Nigromante | Legión de la Quiebra | 3 golpes que roban vida y maná |
| Sombra Silente | Muerte Silenciosa | Ejecución certera |
| Cazarrecompensas | Cobro Final | Marca + mucho oro |
| Maestro de Espejos | Reflejo Infinito | Espinas, contraataque y evasión |
| Héroe | Excalibur | La espada de luz (ver arriba) |

## Equilibrio

- **Pociones por porcentaje.** Chica 30%, mediana 50% y grande 75% de la vida (o del maná) máxima, así sirven en cualquier nivel. El Tónico purificador te limpia los males y el Polvo disipador le saca las mejoras al enemigo.
- **Limpiar y disipar.** Cada rama tiene una habilidad para limpiarse (Voluntad de Hierro, Curación Menor, Velo de Sombras) y otra que le saca las mejoras al enemigo (Tajo Desarmante, Golpe Disipador, Corte Desgarrador).
- **Debilidades.** Cada habilidad tiene un tipo de daño (contundente, cortante, perforante, fuego, hielo, rayo, sombra, luz). Pegarle a un enemigo en su debilidad hace +50%; las que descubrís quedan en su nombre y en el Bestiario.
- **Movimientos con espera.** Después de usar un movimiento especial, el enemigo no lo puede repetir en sus 4 turnos siguientes (configurable por movimiento en el backoffice).

- **Sin grindeo.** Recorriendo cada zona una vez (unos 7-12 combates) y haciendo sus misiones se llega al nivel justo para su jefe. Si te pasás de nivel, los enemigos dan menos XP (-25% por nivel); si estás por debajo, dan más (+25% por nivel).
- **Curva de XP:** `40 * nivel^1.3` (40, 98, 167, 243...).
- **Clases:** se mantienen en Nv 10 (1 fragmento), Nv 20 (2 fragmentos) y Nv 30 (3 fragmentos). Cambiar de clase hace más fácil el combate pero lleva al final normal.
- **Habilidades:** técnicas y magias suben a Nv 2 con 5 usos y a Nv 3 con 10 más; los básicos, con 10 y 20.
- **Simuladores:** `tools/balance/progresion.py` (Acto I), `tools/balance/acto2.py` (Paso y Minas), `tools/balance/acto3.py` (nivel al llegar a la Archivista, Selene y Varek) y `tools/balance/dificultad_acto3.py` (turnos y daño de cada enemigo de Nv 16-30).

| Llegada | Directo | Con misiones |
|---------|---------|--------------|
| Rey Gelatino (Nv 5) | Nv 3-4 | Nv 5 |
| Bruja Cenagosa (Nv 9) | Nv 7 | Nv 8 |
| Capataz Brunn (Nv 15) | Nv 12-13 | Nv 14 |
| La Archivista (Nv 20) | Nv 18 | Nv 20 |
| Capitana Selene (Nv 25) | Nv 23 | Nv 25 |
| Duque Varek (Nv 30) | Nv 29 | Nv 30 (llegás a la clase final justo antes) |

## Música

| Tema | Dónde |
|------|-------|
| title / intro | Título e intro (y el final normal) |
| raiz_baja, bosque_susurrante, pantano_lodazal | Acto I |
| paso_del_cuervo, minas_hierroviejo | Acto II, parte 1 |
| archivo_astro, barrios_niebla | Acto II, parte 2 |
| ciudadela_altalinaje | Acto III |
| battle, boss, final_boss | Combates (el de Varek retoma la melodía del título) |
| heroe | Cuando despertás como Héroe en la pelea con Varek |
| victory, defeat, ending | Fanfarrias y final verdadero (el tema del título en mayor) |
