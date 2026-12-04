# Etapa 7 — cierre del proyecto

## Alcance

Esta etapa añade guardado local versionado, recuperación desde dos slots,
progreso persistente, opciones persistentes y una guía de preparación/exportación
para Windows. No implementa guardado en la nube ni una exportación final si las
plantillas de Godot no están disponibles en el equipo.

## Guardado

- Administrador: `scripts/managers/save_manager.gd` (autoload `SaveManager`).
- Ubicación: `user://aventuras_en_el_bosque/profile_a.json` y `profile_b.json`.
- Formato: JSON, esquema 1, revisión monotónica y checksum SHA-256 sobre una
  representación canónica.
- El escritor valida un temporal antes de alternar el slot más antiguo. Siempre
  conserva la otra copia válida. Los slots corruptos se apartan antes de
  sustituirlos.
- El cargador valida tipos y rangos, recupera el slot válido más reciente o
  crea valores predeterminados. Incluye la ruta de migración de esquema 0 a 1.
- Se guardan desbloqueos, mejor puntuación, contadores acumulados, habilidad
  permanente, estado/reanudación de partida, checkpoint, identificadores de
  objetos ya recogidos y opciones. Los IDs evitan volver a otorgar recompensas
  al reanudar un nivel.
- No se guardan tiempo de juego, posiciones de enemigos ni físicas exactas:
  reanudar vuelve al checkpoint y omite recompensas ya consumidas.
- Cada moneda, cristal, cofre, enemigo derrotado y jefe tiene un ID estable por
  nivel en la partida guardada; al reanudar, esos objetos no vuelven a otorgar
  puntos o recompensas.

## Opciones y experiencia

`AudioManager` administra los buses `Master`, `Music` y `SFX`; `SettingsManager`
administra las teclas principales y opciones de ventana. Cambios de opciones y
eventos relevantes marcan el perfil como pendiente; se agrupan con un retardo
corto, con guardado inmediato en transiciones y al salir desde el botón.

La fuente de los WAV es `tools/generate_original_audio.py`; no utiliza muestras
externas. Música y efectos están licenciados bajo CC0 1.0. Las hojas gráficas
existentes no incluyen una atribución verificable; los créditos lo indican sin
inventar autores.

## Pruebas

```text
godot --headless --path . --script res://tests/functional_test.gd
godot --headless --path . --script res://tests/etapa6_test.gd
godot --headless --path . --script res://tests/persistence_write_test.gd
godot --headless --path . --script res://tests/persistence_read_test.gd
godot --headless --path . --script res://tests/performance_audit.gd
```

La escritura y lectura se ejecutan como procesos separados para ejercitar una
reapertura real del perfil. Las pruebas usan el subdirectorio aislado
`user://etapa7_tests/` y lo limpian al finalizar.

Validación final ejecutada con Godot 4.7.2: 272/272 comprobaciones funcionales,
60/60 de interfaz, 7/7 de escritura y 37/37 de lectura/recuperación/migración;
0 fallos. El escaneo headless del editor no reportó errores de carga.

## Rendimiento

Medición headless local con Godot 4.7.2, cinco escenas cargadas por separado y
120 muestras por nivel después del calentamiento:

| Nivel | Nodos | Memoria estática | FPS headless (mediana) |
|---|---:|---:|---:|
| 1 | 269 | 35.70 MiB | 142 |
| 2 | 329 | 36.06 MiB | 144 |
| 3 | 356 | 36.16 MiB | 143 |
| 4 | 400 | 36.37 MiB | 145 |
| 5 | 303 | 36.08 MiB | 145 |

`TIME_PROCESS` reportó medianas de 2.2–8.5 ms (p95 5.8–23.2 ms) y
`TIME_PHYSICS_PROCESS`, medianas de 4.4–25.2 ms (p95 8.2–40.3 ms). El FPS
headless osciló entre 142 y 145 y no equivale a una medición del render en
Windows. El máximo observado fue 400 nodos, 2.139 objetos y 36.37 MiB de memoria
estática. Se mantuvo una única instancia de los administradores y un pool
limitado de 12 reproductores SFX; el guardado agrupa cambios para no escribir en
cada frame. No se añadió culling a enemigos (máximo 7 por nivel) porque no se
identificó un cuello de botella reproducible y cambiar su activación podría
afectar las emboscadas. Se recomienda repetir el profiler gráfico en un PC
objetivo antes de fijar garantías de FPS.

## Windows

La configuración del proyecto conserva 640×360, Compatibility Renderer y
relación de aspecto 16:9. Se creó un icono Pixel Art para la aplicación y se
preparó el preset Windows Desktop 64-bit en
`export_presets.cfg`, con destino
`build/windows/Aventuras_en_el_Bosque.exe`.

**No se generó ni probó el `.exe`:** en este equipo no están instaladas las
plantillas de Godot 4.7.2 en
`%APPDATA%\Godot\export_templates\4.7.2.stable` (`windows_debug_x86_64.exe`
y `windows_release_x86_64.exe`). La exportación de prueba reconoció el preset
pero falló únicamente por esos archivos faltantes. En Godot, abre
**Editor → Manage Export Templates → Download and Install**, reinicia el editor y ejecuta:

```text
godot --path . --export-release "Windows Desktop" build/windows/Aventuras_en_el_Bosque.exe
```

Después prueba el ejecutable exportado fuera de la carpeta del proyecto,
incluyendo audio, resolución, progresión y el guardado en `user://`.
