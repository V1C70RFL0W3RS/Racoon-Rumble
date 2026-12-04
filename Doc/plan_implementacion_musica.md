# Plan: música de fondo (3 dic 2026)

Pedido: un compañero del equipo siente que falta música de fondo. Se presenta al día siguiente.
El usuario eligió: herramientas gratis (Python propio + Furnace si hace falta); nadie del equipo compone.

## Qué suena y dónde
| Momento | Tema |
|---|---|
| Intro (cuarto oscuro) | nada (solo la estática de la tele) |
| Título PRESIONÁ START | `title`: el tema principal con fuerza |
| Menú | `menu`: el mismo tema, tranquilo |
| Casa / lobby | `lobby`: versión relajada y alegre |
| Teletienda (casa o menú) | `shop`: jingle de comercial |
| Pelea | `round`: tema con melodía (~30 s) + capa `round_hot` que entra cuando quedan 2 o la ronda se alarga |
| Show de la tele (entretiempo / presentación) | nada de fondo: el show trae su cortina (`snd_tv_music`) |
| Podio | `podium`: versión triunfal |
| Pausa | la música se oye apagada (filtro pasa-bajos en el bus de música) |

Un solo tema con variantes = identidad del juego.

## Cómo
1. `Doc/arte/sonidos/musica.py`: mini tracker (temas como datos: tempo, acordes, melodía, instrumentos chiptune) → WAV.
   `snd_round_music` viejo pasa a `snd_round_music_desc`.
2. Sonidos de música: OGG comprimido y en streaming (poca memoria en el celular).
3. Director de música en `scr_audio`, DECLARATIVO: cada Step `music_wanted()` mira el estado del juego
   (cuarto, intro, tienda, show, partida, pausa) y `music_step()` hace el fundido si cambió. No hay que llamar
   nada desde cada pantalla; si se pide el tema que ya suena no se reinicia (menú ↔ casa conservan su tema propio).
4. Bus propio de música (emisor) con filtro LPF2 que se prende al pausar: los sonidos de la interfaz siguen claros.
5. LAN: cada equipo decide su música con el estado que ya recibe; no se manda nada.
6. Volumen: Música de Opciones en vivo (`audio_music_refresh`).
7. Autopruebas: tema esperado por estado, no reiniciar el mismo tema, fundido al cambiar, volumen, filtro de pausa.

Fuera: música por mapa, selector de canciones.
