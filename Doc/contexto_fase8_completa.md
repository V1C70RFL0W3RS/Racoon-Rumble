# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase8_partes1_2.md` + `contexto_fase8_parte3.md` + `plan_fase5_ragdoll_lobby_tv.md`,
> **ADR-005 Shows como datos**, **ADR-006 Mejores momentos**, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: FASE 8 COMPLETA (estadio y premiación) — confirmada por el usuario

Una partida completa: lobby → presentación → bloques de rondas → entretiempo con su PRUEBA animada (5, sorteadas)
→ … → pase al podio → PODIO JUGABLE (trofeo agarrable, vista "en la TV") → host Enter → FLASH + LA GACETA DE
TRASH CITY → votación Revancha / Volver a la casa.

| Parte | Doc | Commit |
|---|---|---|
| 8.1-8.2 Pruebas, estadio, pisos, avance rápido | `contexto_fase8_partes1_2.md` | ded2ae1 |
| 8.3 Podio jugable, trofeo, votación, atril, público, textos | `contexto_fase8_parte3.md` | 9110437 |
| 8.4 La Gaceta de Trash City + votos con cabezas | este doc | (cierre de fase) |

---

## Parte 8.4 — La Gaceta de Trash City (`scr_gaceta`, `sh_sepia`)
- Fases del podio: `PODIUM_PHASE.PLAY → PHOTO → PAPER → VOTE → DONE`.
- Host Enter/Start → `PHOTO`: los jugadores se congelan tal como están; la FOTO se saca en el Post Draw
  (`gaceta_take_photo`: application_surface → TV_W×TV_H opaca con `highlights_copy_opaque` → sprite), ANTES de
  `tv_present_world` (sin los agregados de la TV). Destello blanco en la interfaz (`gaceta_draw_flash`).
- `PAPER`: `gaceta_build(photo)` arma la portada UNA vez en una superficie y la guarda como SPRITE (origen al centro):
  cabecera, titular generado (en mayúsculas), foto con `sh_sepia` (B/N + sepia + grano + viñeta) y epígrafe, columna
  "La noche en cifras" (`gaceta_notes`: un dato real por estadística de `global.match.stats.total` en la que alguien
  se destacó, al azar; relleno si faltan) y pie. Entra girando (`gaceta_draw`, 2 vueltas) y queda arriba.
- **Se acomoda sola**: `gaceta_wrap` corta en renglones y la MISMA función mide y dibuja (`gaceta_paragraph`): el
  titular ocupa lo que necesite y la foto se achica para que el epígrafe entre arriba del pie. (Con
  `draw_text_ext` + `string_height_ext` la medida no coincidía con el dibujo y los textos se tapaban.)
- `tv_upper` (en `scr_tv`): mayúsculas SIN tilde (fnt_title dibuja en minúscula las mayúsculas con tilde y la Ñ);
  la usan el titular y la pancarta del podio.
- `VOTE`: franja debajo del periódico (`PODIUM_VOTE_TOP/BOTTOM`). Cada voto = la CABEZA del mapache del jugador
  (`show_draw_racoon_head`: recorte de `spr_player_run` con `RACOON_HEAD_*`, su color con la paleta y su gorro).
- Textos: sección `"gaceta"` de `tv_es.json` (titulares, epígrafes, notas por campo de MatchStats, relleno, pie).
  Constantes `GACETA_*`. Sprites de foto y portada: `sprite_delete` en el Clean Up del controlador.

## Pendiente (para fases siguientes)
- Sonidos propios: `snd_camera_flash`, `snd_paper_spin`, uno por prueba, trofeo, votación (hoy placeholders).
- Arte propio (hoy primitivas) y `snd_crowd_cheer` real (sigue en silencio).
- Probar en celular: costo del público (~180 espectadores), del CRT a pantalla completa en el podio
  (`PODIUM_ON_TV`) y del armado de La Gaceta.
- LAN/online: el director de shows, el podio y la votación corren en el host (ver ADR-005 §Red).
