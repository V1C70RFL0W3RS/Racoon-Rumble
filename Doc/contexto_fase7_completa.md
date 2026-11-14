# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase6_completa.md` + `contexto_fase5_*` + `plan_fase5_ragdoll_lobby_tv.md`,
> los ADR (sobre todo **ADR-005 Shows como datos**), `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 7 (Trash TV) — Partes 1 a 4 hechas (TV, presentadores, SKIP, show de presentación)

---

## Parte 7.1 — El canal TCTV
- `scr_tv`: el canal se dibuja en una superficie de 320×180 (`tv_render(programa, info)`) y se muestra con
  `tv_draw` (filtro suave + `sh_crt`). Agregados: logo TC15, EN VIVO, zócalo de noticias.
- **Letras**: `fnt_title` está a 24 **pt = 32 px**; la escala se mide al arrancar (`global.tv.text_unit`) para
  que quede en **8 px exactos** (`TV_TEXT_SMALL`, `TV_TEXT_BIG` = 16 px). (Bug: con 1/3 fijo salían de 10,7 px.)
- `sh_crt`: curvatura que muestrea HACIA AFUERA (toda la imagen entra; esquinas negras), líneas de barrido por
  píxel real (`gl_FragCoord`, cada 3 px), aberración leve, viñeta, parpadeo.
- `obj_tv` (pared del lobby): placa del torneo ↔ charlas; **subtítulos** nítidos debajo (Draw GUI).

## Parte 7.2 — Presentadores y director
- `spr_tv_hosts` (48×48, 12 frames = personaje × 4 poses: cerrada, entreabierta, abierta, parpadeo):
  **Rocco Basurto** (zarigüeya, locutor, de tres cuartos), **Lalo Latas** (rata, narrador, de frente con auriculares),
  **Gertrudis Gaviota** (gaviota, comentarista, tres cuartos, lentes pixelados "de malote"). Generador:
  `make_hosts2.py` (scratchpad de la sesión); original en `Doc/art/spr_tv_hosts_strip12.png`.
- Voces blip `snd_voice_*`.
- `scr_show`: runner + beats (`BeatSay` con escena, máquina de escribir y voz; `BeatProgram`), `show_beat_sfx`,
  grupos, `skip_to`. Textos en `datafiles/tv_es.json` (`speakers`, `news`, `lobby_chatter`, `intro`).
- **Bug encontrado**: `option_remove_unused_assets` quita los sonidos que el código no nombra; buscarlos por texto
  (`asset_get_index`) daba -1 → canal mudo. Ahora `tv_sound_by_name` los nombra en código (una tabla).

## Partes 7.3 y 7.4 — SKIP y show de presentación
- Flujo: todos sentados → cuenta 3 s → **zoom de cámara a la pantalla de la TV** (`scr_camera`, `camera_zoom_to`) →
  `obj_show_director` a pantalla completa (la misma imagen: el paso no se nota) → show → partida con
  **fundido desde negro** (`screen_fade_from_black`).
- Show (`show_intro_create`): cortina "TCTV PRESENTA / XV" (jingle) → Rocco en el escenario del estadio →
  **tarjeta por competidor** (mapache con su color y gorro, apodo generado guardado en `players_joined[i].nick`,
  dato inventado) → predicción de Lalo y Gertrudis en el estudio → Rocco cierra → **cierre**: estática y la
  **tele que se apaga** (línea → punto). Cortes de estática entre escenas.
- **SKIP**: SALTAR levanta el cartel (no se puede bajar; tocar de nuevo lo **agita como un saludo**, girando desde
  la muñeca). Con **todos**, se salta **todo el programa** hasta el cierre. La mano es `spr_player_arm` real,
  teñida; el cartel `spr_skip_hand` (2 frames: izquierda/derecha, el texto siempre al derecho).
- Música de fondo `snd_tv_music` en loop durante el show; se desvanece en el cierre (Clean Up la corta).
- Durante el zoom y el show los jugadores no se mueven (`lobby_show_running`).

## Otros cambios de esta etapa
- `scr_window`: arranca en **ventana** del mayor múltiplo de 320×180 que entra (1600×900 en 1080p);
  **F11 / Alt+Enter** = pantalla completa; modo **sin bordes** listo (`DISPLAY_MODE`, `window_set_mode`).
- `global.settings.music_volume`.

## Pendiente
| Tema | Estado |
|---|---|
| **Público** `snd_crowd_cheer` | En **silencio** a pedido del usuario: las versiones generadas sonaban mal. Reemplazar el .wav por una grabación CC0 (p. ej. OpenGameArt "Free Crowd Cheering Sounds", verificar licencia). |
| **Música** `snd_tv_music` | **Placeholder** (noticiero de torneo generado: 128 bpm, Re menor, bronces, timbales). Pulir más adelante. |
| Menú de opciones | Pantalla (ventana / sin bordes / completa), volumen de música y efectos, accesibilidad. |
| Otros sonidos placeholder | jingle, whoosh, estática, apagado, voces, tubo, armadura. |
| TV del lobby | Chica: el texto no se lee bien (al usuario no le importa: hay subtítulos). |

## Siguiente paso: Fase 7, Parte 5 — Registro de eventos de la partida + mejores momentos + show de entretiempo
