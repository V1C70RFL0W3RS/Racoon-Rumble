# Menús M5: Opciones — Plan de implementación

> Ejecución nativa (superpowers:executing-plans), con autopruebas (`scr_selftest`) y capturas de la ventana.
> Diseño: `plan_menus.md` §6.7 (actualizado con lo decidido después: placas en PC, lobby en celular, menú de la tele
> en la pausa).

**Meta:** la pantalla de Opciones, con pestañas, que se abre desde el menú principal (placas) y desde la pausa
(menú de la tele). Los cambios se ven/oyen al instante y se guardan al salir.

## Pestañas y opciones
| Pestaña | Opciones |
|---|---|
| Audio | Volumen general · Música · Efectos (deslizadores 0–100 %, de a 10 %) |
| Pantalla | Modo (Ventana / Sin bordes / Pantalla completa; solo PC) · Tamaño de interfaz (100/150/200 %) · Margen de pantalla (0–8 %) |
| Accesibilidad | Reducir destellos (Sí/No) · Puntitos de munición (Sí/No) |
| Idioma | Español (único por ahora) |

Abajo de todas: **Restaurar valores** (mantener 1 s: restaura solo la pestaña actual) y **Volver**.

## Rulings (decisiones del ejecutor)
- **Sin "Intensidad de sacudida":** el juego no tiene sacudida de cámara; el ajuste `shake` queda guardado para cuando
  exista, pero no se muestra una opción que no hace nada.
- **Reducir destellos** apaga/atenúa los destellos de pantalla completa: cortina del canal (scr_tv), flash de la cámara
  de La Gaceta y flashes del público del estadio. El fogonazo del arma (chico) no cambia.
- **Música en vivo:** la música pasa por `audio_music_play` / `audio_music_refresh` (scr_audio), así el deslizador
  cambia el volumen de lo que está sonando.

## Tareas
1. **Componentes:** `ui_tabs(names, get, set)` (pestañas; izquierda/derecha o Q/E / LB/RB), `ui_hold_button(label, act)`
   (mantener confirmar ~1 s con barra de progreso), `on_change` en `ui_slider` / `ui_choice` / `ui_toggle`.
   Motor: `nav.confirm_held` y `nav.tab`. Dibujo en estilo placa (PC/celular) y menú de la tele (pausa).
   Pruebas: `test_tabs_switch`, `test_hold_button`, `test_slider_on_change`.
2. **Pantalla `menu_screen_options()`:** pestañas + filas de la pestaña + Restaurar + Volver; `on_close = settings_save`.
   Pruebas: `test_options_tabs`, `test_options_restore_tab`, `test_options_display_mode_pc_only`.
3. **Conexiones:** volumen general (`audio_master_gain`), música en vivo, modo de pantalla (`window_set_mode`),
   destellos. Pruebas: `test_flash_scale`.
4. **Entradas:** menú principal ⚙/Opciones y pausa → Opciones (menú de la tele). Capturas: PC, celular, pausa.
5. Revisión independiente, commit, contexto y Memoria.
