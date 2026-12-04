# Pruebas manuales en Windows

## Preparación

1. Abrir `project.godot` con Godot 4.7.2.
2. Ejecutar el proyecto con **F5**.
3. En el menú, comenzar una partida y comprobar música, movimiento y controles.

## Flujos

1. Abrir **Opciones → Audio**; cambiar los tres sliders, silenciar y restaurar.
2. Abrir **Opciones → Pantalla**; probar ventana, 1280×720, pantalla completa y
   VSync; comprobar que el dibujo conserva su relación de aspecto y píxel nítido.
3. Abrir **Opciones → Controles**; reasignar Ataque, probar la tecla nueva y
   restaurar los controles.
4. Abrir **Seleccionar nivel**; confirmar que solo se puede entrar a niveles
   desbloqueados.
5. Completar el nivel 1 con el portal y verificar el desbloqueo del nivel 2.
6. Repetir con niveles 2–5; confirmar doble salto, secretos, checkpoints,
   enemigos, proyectiles y mecánicas propias de cada fase.
7. En cualquier fase, pulsar **Escape**: comprobar que enemigos, plataformas y
   proyectiles se congelan, que no se reciben daños y que continuar los reanuda.
8. Reiniciar desde pausa y comprobar que el estado de entrada al nivel se
   restaura; volver al menú y comprobar que el botón **Continuar partida** aparece.
9. Recoger monedas/cristales, abrir cofres, derrotar enemigos y activar un
   checkpoint. Cerrar el juego desde el botón **Salir** y volver a abrirlo.
10. Comprobar niveles desbloqueados, habilidad, checkpoint, estadísticas,
    controles y volúmenes. Reanudar y verificar que los objetos recogidos no
    conceden recompensas duplicadas.
11. Corromper una copia del perfil en `user://aventuras_en_el_bosque/` y
    comprobar que se recupera la otra. Si ambas copias están corruptas, verificar
    que el juego abre con valores por defecto y muestra el aviso de recuperación.
12. Derrotar al Guardián, comprobar sus fases y ventanas de vulnerabilidad, el
    efecto final, las estadísticas y los botones de victoria.
13. Probar Créditos y Salir.

## Exportación

Después de exportar con las plantillas oficiales de Godot 4.7.2, ejecutar el
`.exe` desde `build/windows/` en una carpeta distinta al proyecto. Confirmar que
no depende de rutas del editor y que el perfil se crea en `user://`.

