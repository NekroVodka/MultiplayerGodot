# Transformers Assemble — Prototipo de menú, UI y HUD para Godot 4

Este proyecto es una base visual e interactiva para un videojuego táctico de miniaturas inspirado en **Gundam Assemble**, trasladado al universo de **Transformers** y estilizado a partir de las referencias de interfaz Nintendo DS/DSi aportadas.

## Abrir el proyecto

1. Descomprime `transformers_assemble_ui.zip`.
2. Abre Godot 4.x.
3. Importa o abre la carpeta `transformers_assemble_ui` y selecciona `project.godot`.
4. Ejecuta el proyecto con F6/F5.

Resolución base: 1600 × 900. El proyecto utiliza controles nativos de Godot y no necesita plugins externos.

## Pantallas incluidas

- Menú principal: iniciar partida, selección de partida, multijugador (pantalla informativa) y opciones.
- Selección de facción: Autobots / Decepticons. La selección cambia paleta, emblema y acentos de toda la interfaz.
- Slot Select: tres espacios de partida de demostración; el estado vive en memoria y no se guarda en disco.
- Selección de escuadra: roster de seis personajes por facción, selección de tres unidades, panel de atributos y espacio reservado para un modelo 3D.
- Comunicaciones / briefing: retrato del comandante, transmisión narrativa y confirmación de despliegue.
- HUD táctico: Phase, Timeline 1–10 con marcadores iniciales de la escuadra, puntos VP, unidades, HP, recursos, scanner circular, objetivos, mano táctica y botones Advance / Attack / Dash / Energize / Rescue.
- Pausa y opciones: controles visuales de audio y pantalla completa.

## Correspondencia con Gundam Assemble

El HUD toma como base la estructura descrita en el Core Rulebook v1.0 que se aportó en la conversación:

- Dos Phases estándar, con diez espacios de Timeline cada una.
- Activaciones organizadas por Timeline; las acciones consumen TL y desplazan el marcador de la unidad.
- `Advance` (movimiento básico de hasta 3 hexágonos), `Dash` (2 TL, hasta 2 hexágonos), `Energize` (2 TL) y `Rescue` (2 TL, +2 VP si se cumplen sus requisitos).
- Ataques con coste TL definido por arma, alcance y línea de visión.
- Hit Points, Victory Points, Energy, Shields, Upgrades, Objectives y Tactics Cards.
- Mazo estándar de nueve Tactics Cards, tres cartas iniciales y tres cartas adicionales al final de la primera Phase, respetando las cartas disponibles.
- Resolución D10: 1 natural falla; 4+ es impacto por defecto; 9–10 natural es crítico.

La UI conserva los términos funcionales del reglamento para facilitar su correspondencia con el motor de reglas. La adaptación temática (nombres de facciones, roster, iconos y arte) es de Transformers.

## Qué es funcional y qué queda pendiente

**Funcional en este prototipo:** navegación entre pantallas, cambio de facción y paleta, selección de unidades, selección de carta, controles de opciones, pantalla de pausa y avance de demostración por Timeline.

**Pendiente de integrar con el juego:** tablero hexagonal real, movimiento de miniaturas, validación de alcance y línea de visión, tiradas D10, cálculo y aplicación de daño, gestión de estados y mejoras, efectos de cartas, control de objetivos, guardado persistente y multijugador.

El tablero central actual es un dibujo esquemático de hexágonos con marcadores de objetivo y fichas de facción. Se encuentra separado en `scripts/hex_board_preview.gd` para que pueda sustituirse por un `SubViewportContainer` con el tablero 3D real. El scanner se dibuja en `scripts/radar_preview.gd`; sus contactos son decorativos y no representan unidades reales. La tarjeta LEVEL / XP del menú es también un elemento opcional de progresión de campaña, no una regla del reglamento de mesa.

## Datos de demostración

Los valores HP, VP, TL inicial y atributos Strength / Endurance / Fireblast / Agility del roster son **valores ficticios para probar el diseño de la interfaz**. No son estadísticas oficiales de Transformers ni valores definitivos del juego. Sustitúyelos por tus Unit Cards.

Las tres cartas de la mano del HUD son tarjetas de ejemplo sin efectos asignados. Sustitúyelas por el mazo Transformers. La referencia de Gundam Assemble establece un mazo de nueve cartas por jugador, pero la temática y los efectos deben corresponder a las cartas que definas para Transformers.

## Estructura

```text
transformers_assemble_ui/
├── project.godot
├── Main.tscn
├── README.md
└── scripts/
    ├── main.gd
    ├── hex_board_preview.gd
    └── radar_preview.gd
```
