# Aventuras en el Bosque

Plataformas 2D de pixel art, desarrollado con **Godot 4.7.2**, GDScript y
pensado para Windows PC. Incluye cinco niveles largos e independientes, combate,
exploración, secretos y un jefe final. La progresión se conserva durante la
partida; todavía no hay guardado entre ejecuciones.

## Ejecutar

Abre `project.godot` con Godot 4 y pulsa **F5**. La escena principal ya está
configurada.

## Controles

- **Moverse:** `A` / `D` o flechas izquierda / derecha.
- **Correr:** mantener `Shift` mientras te mueves.
- **Saltar:** `Espacio`, `W`, flecha arriba o `Enter`.
- **Atacar:** `F` (disparo horizontal).
- **Pausar/reanudar:** `Esc`.
- **Derrotar enemigos:** salta encima o dispárales.

## Contenido

- Menú de inicio, pantalla de fin de partida y victoria.
- Cinco niveles con biomas, plataformas y dificultad creciente.
- Animación del personaje, cámara que lo sigue y colisiones.
- Monedas, cristales, puntuación y sistema de tres vidas.
- Animaciones de reposo, caminar, correr, salto, caída y daño.
- Doble salto desbloqueable en cofres.
- Resolución interna de 640 × 360, ventana de 1280 × 720 y filtro Nearest.

Los sprites se extrajeron de las hojas de recursos incluidas en
`Aventuras_en_el_Bosque_Recursos_Pixel_Art_Fase_2/`.
Los cuadros de animación se normalizaron a 160 × 176 píxeles para mantener la
línea de los pies alineada durante el movimiento.
No hay un sprite dedicado para recibir daño: se reutiliza una pose de caída y
se combina con retroceso y destello de color. El ataque usa los cuadros “Golpe”
de la hoja original.

## Escenarios y efectos visuales

- `scenes/levels/Environment.tscn` y `scripts/levels/environment.gd` construyen
  capas Parallax a velocidades distintas, con repetición reflejada para evitar
  huecos mientras la cámara avanza.
- Los niveles tienen paletas y elementos ambientales propios: vegetación del
  bosque, siluetas oscuras, cueva con cristales geométricos provisionales,
  pantano con agua y árboles secos, y ruinas para el bosque del guardián.
- Los recortes derivados de los sprites originales están en
  `assets/escenarios/decoracion/` y `assets/escenarios/tiles/`. Las hojas fuente
  se conservan intactas; no se añadieron recursos externos.
- Hay luciérnagas/partículas ambientales, destellos al recoger objetos, daño y
  pisotones, y polvo al aterrizar.
- Capturas iniciales y con cámara desplazada: `screenshots/etapa3/`; resumen:
  `screenshots/etapa3/resumen.png`.

Los cristales y los árboles secos del pantano son formas provisionales dibujadas
por código. Para arte final convendría incorporar sprites Pixel Art dedicados
de cristales y vegetación de pantano; no hay recursos originales específicos
para esos elementos.

## Mecánicas de la Etapa 4

- `GameState` es un autoload para puntuación, monedas, cristales, habilidades y
  checkpoints durante la partida. El progreso todavía no se guarda entre
  ejecuciones.
- Puntuación configurable: moneda 10, cristal 50 y enemigo 20 puntos.
- Hay proyectiles del jugador y enemigos, con tiempo de espera y límite de
  proyectiles simultáneos para el jugador. La tecla de ataque es configurable
  desde el nodo Player; el valor inicial es `F`.
- Los enemigos admiten patrulla, emboscada camuflada, persecución, disparo y
  vuelo; cada nivel asigna una combinación distinta.
- La demo incluye trampas, plataformas móviles, checkpoints y cofres con
  monedas, cristales o el desbloqueo del doble salto.
- Música y efectos originales sintetizados para el proyecto; fuentes, WAV y
  licencia en `tools/generate_original_audio.py` y `assets/audio/`.
- Capturas de ataque, cofres, checkpoint, camuflaje, tirador y cueva:
  `screenshots/etapa4/`.

## Etapa 5: niveles y jefe final

Cada fase tiene una escena independiente que comparte sistemas y se configura
con `scripts/levels/level_data.gd`. Los recorridos miden entre **4.100 y
5.700 px** y tienen cámara limitada, inicio seguro, checkpoints y portal final.

| Nivel | Longitud | Identidad y desafíos |
|---|---:|---|
| 1. Bosque Tranquilo | 4.100 px | Bosque luminoso, patrulleros, saltos accesibles y una ruta elevada con cofre secreto. |
| 2. Bosque Profundo | 4.900 px | Camuflados, perseguidores, tirador, plataformas móviles y cofre de doble salto. |
| 3. Cueva Misteriosa | 5.200 px | Caverna iluminada por cristales, voladores, tiradores, plataformas y rutas laterales. |
| 4. Pantano Peligroso | 5.700 px | Agua, árboles secos, enemigos resistentes, trampas de más daño y tres checkpoints. |
| 5. Guardián del Bosque | 4.700 px | Arboleda antigua, ruinas, arena cerrada y combate final obligatorio. |

El Guardián tiene 20 puntos de vida, tres fases, golpes de proximidad, embestida
y una salva de proyectiles. Sus ataques se anuncian, luego entra en recuperación
y solo entonces recibe daño. La barra de vida aparece al acercarse a la arena;
derrotarlo abre el portal, muestra el mensaje de victoria y, tras la animación,
presenta las estadísticas con opción de reiniciar o volver al menú.

Las rutas opcionales se señalan en datos como cofres secretos sobre plataformas
elevadas; contienen monedas o cristales y no bloquean la salida. Los escenarios
reutilizan arte original y formas Pixel Art dibujadas por código. Queda por
producir un sprite/hoja de animación dedicado para el Guardián.

## Etapa 6: interfaz y experiencia

- Menú principal con fondo animado, botones estilizados, selección de niveles,
  opciones, créditos y salida.
- La selección desbloquea niveles al completar el anterior durante la sesión.
  No guarda el progreso al cerrar el juego.
- Escape pausa la partida: el árbol de juego se congela y se puede continuar,
  reiniciar el nivel, abrir opciones o volver al menú.
- Opciones para buses Master/Music/SFX, mute, resolución de ventana,
  pantalla completa, VSync y reasignación de teclas. Se aplican en memoria.
- Pantallas de nivel completado, derrota y victoria muestran estadísticas.
- HUD con pulso al recoger monedas/cristales y cambiar vidas.
- Siete bucles musicales y quince efectos originales, sintetizados sin muestras
  de terceros y distribuidos bajo **CC0 1.0**. Las atribuciones del arte existente
  no se inventan: sus hojas no contienen información verificable de autor/licencia.
- Capturas de las interfaces: `screenshots/etapa6/`.

## Pruebas automáticas

Desde una terminal con Godot 4 disponible:

```text
godot --headless --path . --script res://tests/functional_test.gd
```

La suite de `tests/functional_test.gd` cubre movimiento, combate, niveles,
transiciones, jefe y final. `tests/etapa6_test.gd` verifica menús, bloqueo y
desbloqueo, pausa, opciones, audio, controles y créditos.

Para regenerar las capturas visuales de la Etapa 4:

```text
godot --path . --script res://tests/capture_stage4.gd
```

Para capturar los cinco niveles, rutas secretas y el combate final:

```text
godot --path . --script res://tests/capture_levels.gd
```

El script genera cinco capturas de inicio, cinco de las rutas secretas y dos
del Guardián (`screenshots/etapa5/`).

Las capturas de la Etapa 4 siguen disponibles en `screenshots/etapa4/`.

Para capturar las pantallas de la interfaz:

```text
godot --path . --script res://tests/capture_ui.gd
```
