# Transformers Tactical Skirmish — Contexto completo del proyecto para IA agente

**Versión:** 0.2 — documento unificado de la conversación.  
**Estado:** propuesta inicial de diseño; las cifras y reglas marcadas como provisionales deben probarse.  
**Uso previsto:** proyecto personal y de estudio; documento para proporcionar como contexto a una IA agente.  
**Referencia principal:** *Gundam Assemble — Official Core Rulebook v1.0*, PDF facilitado por el usuario y actualizado el 28 de agosto de 2026. El presente documento resume los aspectos relevantes; no sustituye al reglamento completo.

> **Contexto de origen:** el proyecto nace de comparar dos posibles juegos multijugador local protagonizados por modelos de Transformers que el usuario ya tiene en Blender: (1) un juego táctico inspirado en XCOM y (2) una adaptación digital de Gundam Assemble. La decisión inicial es usar Gundam Assemble como base mecánica y reservar XCOM como referencia visual y de presentación. Este documento reúne esa decisión, la propuesta de adaptación y las instrucciones para que una IA agente pueda continuar el trabajo.

---

## 1. Resumen del proyecto

Crear un videojuego de estrategia táctica por turnos, en 3D y con **multijugador local para dos jugadores**, protagonizado por los modelos de Transformers que ya existen en Blender.

Cada jugador construye un pequeño equipo de Transformers y combate en un tablero de casillas hexagonales. Las unidades se activan en distintos momentos mediante un sistema de iniciativa y coste temporal llamado **Timeline (TL)**. Durante sus activaciones se desplazan, atacan, utilizan habilidades y compiten por controlar objetivos.

El núcleo de reglas tomará como punto de partida *Gundam Assemble*, adaptándolo a un videojuego y reduciendo su complejidad inicial. La referencia visual y algunas ideas de presentación podrán venir de XCOM, pero **el juego no será un XCOM** ni utilizará su estructura de combate como sistema principal.

### Objetivo del primer prototipo

Conseguir una partida local completa y comprensible con:
- Dos jugadores en el mismo ordenador y una única pantalla compartida.
- Tres unidades por jugador.
- Un mapa pequeño de hexágonos y dos objetivos.
- Movimiento, ataques, daño, activaciones por Timeline y puntuación.
- Una condición clara de victoria.
- Modelos 3D de Blender importados para representar las unidades.

No se necesita conexión online, campaña, IA enemiga ni progresión persistente para demostrar el concepto.

## 2. Decisión de diseño: por qué Gundam Assemble y no XCOM

La elección responde al alcance y al objetivo del proyecto, no a que XCOM sea un mal referente.

### Gundam Assemble será la base mecánica

Es un reglamento de escaramuzas entre equipos de miniaturas. Ya contempla dos bandos, escuadras pequeñas, activación de unidades, movimiento hexagonal, armas con alcance y coste temporal, habilidades, objetivos y puntuación. Por tanto, ofrece una estructura más próxima a lo que necesita este proyecto: enfrentamientos tácticos entre dos jugadores locales.

Sus sistemas más aprovechables son:
- **Timeline:** cada unidad tiene un momento de activación y las acciones pueden retrasar su siguiente turno.
- **Fichas de unidad:** cada personaje puede definirse mediante estadísticas, armas y habilidades.
- **Escuadras pequeñas:** los escenarios suelen utilizar tres o cinco unidades por jugador.
- **Objetivos:** ganar no depende exclusivamente de destruir unidades; también se puntúa por controlar zonas y completar tareas.
- **Tablero hexagonal y elevación:** facilitan calcular movimiento, distancias, adyacencia y línea de visión.

### XCOM será una referencia secundaria, no la estructura del juego

XCOM puede aportar ideas de presentación y lectura táctica:
- Cámara táctica que encuadre el movimiento y los ataques.
- Previsualización de alcance, línea de visión y posibles destinos.
- Coberturas, obstáculos y escenarios urbanos.
- Animaciones de ataque, impactos y reacciones.
- Cámaras cinematográficas puntuales para acciones importantes.

No se adoptará de entrada su estructura de escuadrón, puntos de acción, órdenes de equipo, IA de enemigos ni progresión de campaña. Esos sistemas aumentarían el alcance y obligarían a diseñar una economía de turnos distinta a la que ya proporciona Gundam Assemble.

**Conclusión:** reglas y flujo táctico inspirados principalmente en Gundam Assemble; presentación audiovisual y recursos de legibilidad táctica inspirados en XCOM. No mezclar ambos sistemas de reglas sin una razón concreta.

## 3. Pilares del diseño

1. **Duelo táctico local:** dos personas compiten en el mismo dispositivo. No desarrollar online en la primera versión.
2. **Cada Transformer debe sentirse distinto:** diferencias reconocibles en movilidad, resistencia, armas y habilidades.
3. **La posición importa:** hexágonos, alcance, línea de visión, obstáculos y objetivos deben influir en las decisiones.
4. **El tiempo es un recurso:** una acción potente puede retrasar la siguiente activación de esa unidad.
5. **La partida debe ser legible:** el jugador siempre debe poder entender qué unidad actúa, qué acción puede hacer, cuánto cuesta y por qué un ataque es o no válido.
6. **Desarrollo incremental:** primero una partida funcional con figuras provisionales; después modelos, animaciones, cartas y efectos.

## 4. Estructura de una partida propuesta

### Preparación

- Dos jugadores eligen una facción o equipo. Para el prototipo pueden ser Autobots contra Decepticons, pero las reglas no deben depender de esas dos facciones.
- Cada jugador selecciona tres Transformers.
- Cada unidad tiene una ficha de datos y un token de Timeline.
- Se carga un mapa con dos zonas de despliegue y dos objetivos neutrales.
- Las unidades comienzan en reserva y entran al tablero cuando se activan por primera vez, o se puede usar un despliegue simplificado al comienzo de la partida durante las primeras pruebas.

### Activación y Timeline

El sistema original utiliza una pista de diez espacios y dos fases. Cada unidad empieza en un espacio determinado por su valor inicial de Timeline. Se resuelven las activaciones siguiendo el orden de la pista. Cuando una unidad realiza una acción con coste TL, su token avanza ese número de espacios; volverá a actuar cuando la pista alcance su nueva posición. Si el coste supera el final de la pista, el avance continúa desde el primer espacio de la fase siguiente.

**Adaptación inicial recomendada:** conservar la lógica de la Timeline, pero mostrarla en una interfaz digital clara. Para la primera prueba se puede empezar con una sola fase de diez espacios y ampliar a dos fases cuando el flujo esté estable. La duración final se determinará mediante pruebas, no se debe asumir que la duración de mesa funciona igual en videojuego.

### Qué hace una unidad al activarse

Propuesta de adaptación simplificada:
1. Resolver el despliegue si la unidad aún está en reserva.
2. Puede realizar un **Avance** de hasta tres hexágonos, respetando obstáculos y unidades enemigas.
3. Elegir una acción principal:
   - **Atacar:** utilizar un arma y pagar su coste TL.
   - **Impulso/Dash:** desplazarse hasta dos hexágonos adicionales y pagar 2 TL.
   - **Energizar:** gastar 2 TL para obtener una carga de energía, si se mantiene este recurso.
   - **Interactuar:** realizar el objetivo específico del escenario, cuando corresponda.
4. Resolver habilidades que puedan utilizarse durante esa activación.
5. Actualizar posición, daños, estados, puntuación y Timeline.

Esta secuencia es una simplificación para el videojuego. El reglamento distingue el Avance de la acción principal y contempla acciones adicionales concedidas por ciertas habilidades. No se deben añadir acciones libres ilimitadas: las excepciones deben proceder de reglas explícitas de la unidad.

## 5. Reglas de unidad

Cada Transformer se describe mediante una ficha de datos. Los siguientes campos son la base propuesta:

| Campo | Función |
|---|---|
| ID y nombre | Identificar la unidad en los datos y la interfaz. |
| Facción / rasgos | Autobots, Decepticons u otros rasgos necesarios para reglas futuras. |
| HP | Puntos de vida; al llegar a cero la unidad queda derrotada. |
| VP | Puntos que obtiene el rival al derrotarla. |
| TL inicial | Posición de inicio en la Timeline. |
| Movimiento | Distancia de Avance; inicialmente se puede usar el valor común de tres hexágonos. |
| Escudo | Puntos de daño que puede absorber, si la unidad lo posee. |
| Armas | Una o más armas con coste TL, alcance, fuerza y efectos. |
| Habilidad | Regla distintiva del personaje. |

### Armas

Cada arma debería contener, como mínimo:
- Nombre y tipo (cuerpo a cuerpo o distancia).
- Coste TL.
- Alcance.
- Fuerza: cantidad de dados de ataque o valor de ataque equivalente.
- Efecto normal.
- Efecto crítico.

Para mantener la identidad del reglamento, se puede conservar inicialmente el sistema de dados de diez caras: cada dado obtiene impacto con un resultado de 4 o más; un 9 o un 10 es crítico. Los modificadores de precisión afectan a los resultados normales, no convierten un 1 en impacto ni un resultado normal en crítico. Cada impacto causa un punto de daño, antes de aplicar escudos y otros efectos.

**Nota de adaptación digital:** el juego puede mostrar el resultado de los dados y un registro de combate breve. Si en el futuro se prefiere una probabilidad porcentual visible, deberá diseñarse y probarse como una modificación consciente, no mezclarse inadvertidamente con el sistema de dados.

### Derrota y reaparición

En el reglamento de referencia, una unidad derrotada concede sus VP, vuelve a la reserva, recupera sus HP y recibe una penalización de 2 TL antes de volver a desplegarse; conserva energía y mejoras. Para el prototipo se recomienda conservar la puntuación y el retraso de reaparición, pero omitir energía y mejoras hasta que existan.

## 6. Movimiento, mapa y combate

### Tablero

- Usar una cuadrícula hexagonal como estructura lógica.
- Mostrarla en un entorno 3D con terreno, edificios y elementos decorativos.
- Las unidades ocupan un hexágono en la primera versión.
- El mapa inicial debe ser pequeño y simétrico para facilitar las pruebas.
- Como punto de partida de prueba, usar un mapa aproximado de 9 × 9 hexágonos; ajustar su tamaño según distancias y duración.

### Movimiento

- Un Avance permite recorrer hasta tres hexágonos en la propuesta inicial.
- La unidad se desplaza hexágono a hexágono y puede detenerse antes de agotar su movimiento.
- No puede atravesar unidades enemigas ni terminar en un hexágono ocupado.
- El movimiento debe calcularse sobre la cuadrícula, aunque el modelo 3D se anime suavemente entre posiciones.
- En una fase posterior se incorporarán penalizaciones por terreno, combate adyacente y desnivel.

### Alcance y línea de visión

- Las armas de alcance uno se utilizan contra objetivos adyacentes.
- Las armas de alcance superior necesitan línea de visión.
- Los obstáculos y la elevación pueden bloquear la línea de visión.
- El juego debe mostrar visualmente por qué un objetivo es válido o inválido.

Para el primer mapa se recomienda terreno prácticamente plano y unos pocos obstáculos bloqueadores. La elevación, los saltos y terrenos especiales deben llegar después de que movimiento y línea de visión funcionen correctamente.

### Combate

1. El jugador selecciona una unidad activa.
2. Selecciona un arma.
3. El juego muestra objetivos posibles según alcance y línea de visión.
4. El jugador confirma el ataque y paga el coste TL.
5. Se resuelven los dados, precisión, impactos, críticos, escudos y daño.
6. Se actualiza la ficha del objetivo y la Timeline del atacante.

No es necesario incorporar en el primer prototipo todas las ventanas de respuesta, ataques de área y excepciones de habilidades del reglamento. Primero debe funcionar el ataque básico entre una unidad y otra.

## 7. Objetivos y victoria

El reglamento utiliza objetivos que pueden capturarse y conservarse hasta que el rival los disputa. En la adaptación inicial:

- Cada objetivo empieza neutral.
- Una unidad que termina su activación en el objetivo o adyacente lo disputa.
- Si hay más unidades de un jugador que del otro en las posiciones de disputa, el jugador con mayoría captura o neutraliza el objetivo rival.
- El control se mantiene aunque la unidad se aleje, hasta que el rival lo dispute con éxito.
- Los objetivos controlados conceden VP al final de la fase.
- Derrotar unidades también concede VP según el valor de su ficha.

Para el primer prototipo bastan dos objetivos y una condición de victoria por puntos. El valor exacto de puntos y el número de fases deben probarse. No dar por equilibradas cifras que todavía no se han testado.

## 8. Qué se conserva, qué se simplifica y qué se aplaza

| Sistema del reglamento | Decisión para el videojuego |
|---|---|
| Timeline y costes TL | Conservar; es uno de los pilares del diseño. |
| Escuadras de 3 o 5 unidades | Empezar con 3 por jugador. |
| Cartas de unidad | Convertir en datos y panel de interfaz. |
| Armas con coste, alcance y fuerza | Conservar en versión básica. |
| Dados, impactos y críticos | Conservar inicialmente para mantener fidelidad. |
| Avance y Dash | Conservar, simplificando su presentación. |
| Objetivos y VP | Conservar; solo dos objetivos al principio. |
| Despliegue desde reserva | Conservar si no complica el prototipo; inicialmente se permite despliegue simplificado. |
| Reaparición tras derrota | Conservar con penalización TL simplificada. |
| Elevación y saltos | Aplazar hasta que la cuadrícula y línea de visión sean fiables. |
| Terrenos especiales | Aplazar. |
| Mejoras, energía y escudos complejos | Aplazar; introducir una vez estable el combate básico. |
| Estados alterados | Aplazar. |
| Mazos de nueve cartas tácticas y respuestas | Aplazar; requieren interfaz, reglas de ventana y más pruebas. |
| Portadores y unidades de varias casillas | Aplazar. |
| Escenarios narrativos y campaña | Fuera del primer alcance. |
| Transformación robot/vehículo | No necesaria para el primer prototipo; estudiar después como cambio de modo con reglas propias. |

## 9. Qué aporta Transformers al sistema

Los personajes no deben ser simples modelos intercambiables. Sus diferencias deberían reflejarse en reglas comprensibles:
- Un explorador podría tener más movilidad o una Timeline inicial más favorable.
- Un personaje pesado podría tener más HP o escudos, pero armas de mayor coste TL.
- Un especialista podría disponer de un efecto de apoyo o control.
- Un personaje de combate cercano podría destacar con ataques adyacentes.

Son ejemplos de diseño, no estadísticas ya aprobadas. El agente no debe inventar valores definitivos para personajes concretos sin que se solicite o sin preparar una propuesta de balance para revisión.

La transformación puede incorporarse en una versión posterior como un modo alternativo que modifique movimiento, armas o habilidades. No debe añadirse como una animación aislada que no afecte a las reglas.

## 10. Presentación visual: influencia de XCOM

XCOM se utilizará como referencia para que el combate se entienda y resulte atractivo, no como base de reglas.

Ideas recomendadas:
- Cámara táctica con vista general y acercamiento opcional.
- Resaltado de hexágonos de movimiento, alcance y línea de visión.
- Indicadores claros de HP, escudos, estado y siguiente activación.
- Animación de desplazamiento entre casillas.
- Animaciones breves de ataque, impacto y derrota.
- Cámara de acción opcional para ataques importantes, sin quitar control durante demasiado tiempo.
- Obstáculos y coberturas en futuras versiones; deben traducirse en reglas simples y visibles.

## 11. Arquitectura técnica recomendada

El motor no está fijado en este documento. Si el proyecto continúa en Godot, aplicar estas pautas:

- **Datos separados del comportamiento:** definir Transformers, armas, habilidades y escenarios mediante recursos o archivos de datos, no mediante scripts únicos por personaje.
- **Estado de partida centralizado:** mantener en una estructura controlada las unidades, posiciones, HP, Timeline, objetivos y puntuación.
- **Reglas separadas de la presentación:** las funciones que validan movimiento, ataque, alcance, línea de visión y puntuación no deben depender de animaciones ni de nodos visuales.
- **Hex grid como autoridad:** guardar coordenadas hexagonales para la lógica; convertirlas a posiciones 3D únicamente para representar el tablero.
- **Control local por jugador:** gestionar qué jugador tiene el control de la selección y confirmación; no implementar red ni sincronización online.
- **Interfaz basada en estado:** la UI debe reflejar los datos de la partida y no mantener copias contradictorias de HP, puntos o Timeline.
- **Registro de combate:** mostrar de forma breve qué acción se ejecutó y cómo se calcularon sus resultados.

## 12. Orden de desarrollo por hitos

### Hito 0 — Inspección y diseño técnico
- Inspeccionar el proyecto existente y el formato de los modelos 3D.
- Confirmar motor, estructura de carpetas, escala, orientación y animaciones disponibles.
- Proponer arquitectura mínima antes de modificar archivos.

### Hito 1 — Tablero funcional
- Crear mapa hexagonal plano.
- Seleccionar una unidad y moverla por casillas válidas.
- Bloquear movimiento a casillas ocupadas u obstáculos.
- Mostrar selección y destinos posibles.

### Hito 2 — Multijugador local
- Crear dos equipos y control alterno.
- Permitir que ambos jugadores seleccionen y activen sus propias unidades.
- Evitar que un jugador controle accidentalmente unidades contrarias.

### Hito 3 — Timeline
- Añadir valor inicial TL a las unidades.
- Mostrar pista y siguiente unidad disponible.
- Aplicar costes de acción y ordenar activaciones correctamente.

### Hito 4 — Combate
- Añadir HP, VP, un arma por unidad, alcance y línea de visión básica.
- Resolver dados, impactos, críticos, daño y derrota.
- Añadir registro de combate.

### Hito 5 — Objetivos y partida completa
- Añadir dos objetivos neutrales.
- Captura, disputa y puntuación.
- Añadir condición de final y pantalla de resultado.

### Hito 6 — Modelos y presentación
- Sustituir modelos provisionales por Transformers de Blender.
- Ajustar escala, pivotes, orientación y animaciones.
- Añadir efectos, animaciones de ataque y cámara táctica.

### Hito 7 — Profundidad adicional
- Habilidades únicas, escudos, mejoras, energía, terrenos, elevación y cartas tácticas.
- Añadir estas funciones solo después de comprobar que la partida básica funciona.

## 13. Criterios de aceptación del primer prototipo

El primer prototipo se considera funcional cuando:
1. Dos jugadores pueden jugar una partida completa en el mismo dispositivo.
2. Cada jugador controla tres unidades distintas.
3. Las unidades se mueven por hexágonos y no atraviesan obstáculos o enemigos.
4. La Timeline determina correctamente qué unidad puede activarse y cuándo vuelve a actuar.
5. Los ataques respetan el alcance y la línea de visión.
6. El daño, los HP y los VP se actualizan correctamente.
7. Los objetivos se pueden capturar y disputar.
8. La partida termina y muestra un ganador.
9. Las reglas pueden probarse con modelos provisionales; los modelos definitivos no son un requisito para validar la lógica.

## 14. Instrucciones de trabajo para el modelo agente

El agente debe tratar este documento como la **dirección inicial del proyecto**, no como permiso para crear todo el juego de golpe.

1. Antes de programar, inspeccionar los archivos existentes y resumir qué hay, qué funciona y qué falta.
2. No sustituir ni reorganizar todo el proyecto sin una necesidad demostrada y sin explicar el impacto.
3. Dividir el trabajo en tareas pequeñas y comprobables. Completar un hito antes de ampliar el alcance.
4. Mantener las reglas en sistemas de lógica independientes de la escena 3D y de las animaciones.
5. Usar datos configurables para las unidades y las armas. Evitar duplicar scripts para cada Transformer.
6. No inventar reglas oficiales. Diferenciar siempre: **regla de Gundam Assemble**, **adaptación propuesta** y **decisión pendiente de probar**.
7. No añadir online, campaña, IA, árbol tecnológico, inventario complejo ni editor de escuadras avanzado salvo petición expresa.
8. No implementar varias mecánicas complejas en una única entrega. Explicar qué archivos ha cambiado, cómo probarlos y qué limitaciones siguen existiendo.
9. Cuando una regla no esté definida aquí, proponer la opción más sencilla, marcarla como provisional y no presentarla como definitiva.
10. Priorizar una partida local mínima, estable y repetible sobre efectos visuales o sistemas secundarios.

## 15. Referencia del reglamento consultado

Este documento resume y adapta conceptos del PDF *Gundam Assemble — Official Core Rulebook v1.0* proporcionado para este proyecto. Las secciones de referencia son:

- Páginas 5–8: preparación, fichas de unidad y cartas tácticas.
- Páginas 9–14: objetivo de partida, Timeline, costes, despliegue y activaciones.
- Páginas 14–20: movimiento, enfrentamiento, elevación y línea de visión.
- Páginas 18–28: armas, ataques, dados, críticos, daño y derrota.
- Páginas 29–35: habilidades y estados.
- Páginas 36–40: mejoras, terreno y construcción de escuadras/mazos.
- Páginas 41–45: portadores, escenarios, puntos de victoria y objetivos.

**Importante:** se trata de una adaptación personal para estudio. Si el proyecto se distribuye públicamente o se comercializa, habrá que revisar los derechos sobre Transformers y sobre el material de Gundam Assemble, y utilizar contenido propio o debidamente autorizado.

---

## Resumen breve para iniciar una conversación con el agente

Quiero desarrollar un videojuego 3D de estrategia táctica por turnos, multijugador local para dos jugadores en el mismo dispositivo, utilizando mis propios modelos de Transformers creados en Blender. La base mecánica será una adaptación simplificada de Gundam Assemble: escuadras de tres unidades, tablero hexagonal, activaciones mediante Timeline, costes TL para acciones, armas con alcance y fuerza, HP, VP, dados de ataque, críticos y control de objetivos. XCOM será una referencia secundaria para cámara táctica, previsualización de movimientos y ataques, coberturas y presentación cinematográfica, pero no se copiará su sistema de combate ni su estructura de campaña. El primer objetivo es crear una partida local completa en un mapa pequeño, con movimiento, Timeline, combate y dos objetivos. No desarrollar online, IA, campaña, mazos tácticos complejos, transformación ni sistemas avanzados hasta que el prototipo básico funcione. Antes de programar, inspecciona el proyecto existente, propone una arquitectura pequeña y trabaja por hitos. Separa reglas y datos de la presentación 3D, y distingue claramente las reglas originales de las adaptaciones y de las decisiones aún pendientes.

---

## 16. Instrucción inicial lista para entregar a la IA agente

El siguiente texto puede utilizarse como primer mensaje al agente después de adjuntarle este documento:

> Quiero que trabajes conmigo en un videojuego personal y de estudio llamado provisionalmente **Transformers Tactical Skirmish**. Lee íntegramente este documento antes de proponer código. Contiene la intención del proyecto, la comparación de referencias, las reglas iniciales, las decisiones provisionales y el orden de desarrollo.
>
> **Tu primera tarea no es programar.** Inspecciona el proyecto existente y devuelve:
> 1. Qué motor y versión utiliza, cómo está organizado y qué sistemas ya existen.
> 2. Qué modelos 3D de Transformers y animaciones están disponibles, si los archivos son accesibles.
> 3. Qué partes del diseño se pueden implementar directamente y qué decisiones técnicas o de diseño faltan.
> 4. Una arquitectura mínima y un plan de trabajo dividido en hitos pequeños y verificables.
>
> La dirección elegida es un videojuego táctico 3D por turnos, multijugador local para dos jugadores en el mismo dispositivo, con tres Transformers por equipo, tablero hexagonal, activaciones mediante Timeline y costes TL, armas con alcance y fuerza, HP, VP, ataques con dados y objetivos controlables. **Gundam Assemble es la base mecánica. XCOM es solamente una referencia secundaria** para cámara táctica, previsualización de movimientos y ataques, legibilidad del campo de batalla y presentación cinematográfica. No conviertas el proyecto en un XCOM ni mezcles ambos sistemas de reglas sin justificarlo.
>
> Prioriza una partida mínima completa y estable. No añadas online, campaña, IA, mazos tácticos complejos, transformación, inventarios ni sistemas avanzados antes de que funcionen movimiento, multijugador local, Timeline, combate y objetivos.
>
> Trabaja incrementalmente. Antes de modificar archivos, explica brevemente qué vas a tocar. No reemplaces ni reorganices el proyecto completo sin necesidad. Separa la lógica de reglas de la escena 3D y de las animaciones; utiliza datos configurables para unidades y armas. Distingue siempre entre reglas del reglamento de referencia, adaptaciones propuestas y decisiones pendientes de probar. Después de cada hito, indica qué archivos modificaste, cómo probar el resultado y qué limitaciones quedan.

## 17. Recordatorio de alcance y decisiones pendientes

Este documento establece una **dirección inicial**, no un diseño cerrado. La IA agente debe mantener visibles las decisiones que aún requieren prueba, entre ellas:

- Si el prototipo empieza con una o dos fases de Timeline.
- Cómo se resuelve exactamente la secuencia entre Avance y acción principal en la versión digital.
- Los valores de HP, VP, TL inicial, coste de armas y alcance de cada Transformer.
- Si se conservan todas las reglas de despliegue y reaparición de Gundam Assemble o se simplifican.
- El tamaño definitivo del mapa y la ubicación de los objetivos.
- Qué modelos, rigs y animaciones de Blender están realmente disponibles.
- Qué motor y versión utiliza el proyecto existente; Godot es una posibilidad por el contexto de trabajo del usuario, pero el agente debe comprobarlo en los archivos y no asumirlo.
- Cuándo y cómo incorporar la transformación de los Transformers. Está fuera del primer prototipo, no descartada para futuras versiones.

**Principio rector:** validar primero que dos personas pueden completar una partida local divertida y comprensible con unidades, hexágonos, Timeline, ataques y objetivos. Añadir complejidad solo cuando las pruebas demuestren que mejora el juego.
