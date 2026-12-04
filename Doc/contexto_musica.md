# Contexto: música de fondo (3 dic 2026)

Pedido: un compañero sentía que faltaba música de fondo. El usuario eligió herramientas gratis (nadie del equipo
compone): Python propio y Furnace instalado por si hace falta (`herramientas\furnace`, ver CLAUDE.md).

## Qué suena
| Momento | Tema | Notas |
|---|---|---|
| Cuarto oscuro de la intro | — | solo la estática |
| Título PRESIONÁ START | `snd_mus_title` | 8 bits (pedido del usuario: "como los juegos viejos"): fanfarria una vez y loop desde `MUSIC_TITLE_LOOP_S`; no va en streaming (punto de loop exacto) |
| Menú | `snd_mus_menu` | 8 bits tranquilo |
| Casa | `snd_mus_lobby` | swing, relajada |
| Teletienda (casa o menú) | `snd_mus_shop` | jingle de comercial (al usuario le recuerda al camión de los helados; las candidatas "¡Llame ya!" y "elegante" no le gustaron: sigue la original). Michi habla menos: cambia de frase cada 5,5 s (`SHOP_SAY_FRAMES`, antes 2,5 s) y mueve la boca 0,75 s como mucho (`SHOP_TALK_MAX`) |
| Show de la tele | `snd_tv_music` (la del show) | PREVIA DE TORNEO (el usuario eligió entre 2 candidatas, previa o épica, después de investigar la música de transmisiones deportivas): base con empuje a 128, bajo que camina, golpes de bronces 8 bits en los acentos, sin melodía continua, redoble y golpe cada 4 compases. Descartadas: `snd_tv_music_marcha_desc` (tapaba las voces), `snd_tv_music_teletipo_desc` ("parecía un reloj"), `snd_tv_music_suave_desc` (no sonaba a torneo); la épica queda en musica.py (`news_epico`) sin generarse |
| Pelea | `snd_mus_round` + capa `snd_mus_round_hot` | 150 BPM en Do como el 3-2-1 (24 cuadros = 0,4 s); los pitidos suenan Do-Mi-Sol (`ROUND_BEEP_SEMITONES`) y la música entra de golpe en el ¡YA!, frenética; desde `MUSIC_CALM_AFTER_MS` la capa se va en `MUSIC_CALM_FADE_MS` y la base baja a `MUSIC_CALM_MIN` (pedido del usuario) |
| Cuenta 3-2-1 y cartel del ganador | — | pitidos y fanfarria propios |
| Podio | `snd_mus_podium` | FIESTA DEL CAMPEÓN (elegida por el usuario entre ceremonia y fiesta): 140 BPM, el tema con una cuadrada brillante, palmas y un "¡hey!" del público cada 4 compases. La fanfarria lenta quedó como `snd_mus_podium_desc` |
| Pausa | (la que suene) | pasa-bajos `LPF2` en el bus de música: "detrás de la pared" |
| Hablan los presentadores o el vendedor | (la que suene) | como en la tele: el bus de música baja a `MUSIC_DUCK_GAIN` en ~80 ms con cada blip de voz (`music_duck`) y vuelve en ~0,4 s al callarse |

## Cortos con el tema (opción elegida por el usuario: "Noticiero y fanfarrias")
- `snd_tv_jingle`: las 4 primeras notas del tema (Mi Sol La Sol) + acorde que tiembla y timbal.
- `snd_round_win`: el mismo comienzo, rápido, que sube al Do con platillo.
- `snd_round_draw`: arranca el tema y se tuerce: wa-wa-waaa.
- Los viejos quedaron como `*_desc` (`importar_fx.py desc`); los nuevos se cambian con `importar_fx.py reemplazar`.

## Cómo está hecho
- `Doc/arte/sonidos/musica.py <salida> [funcion ...]`: mini tracker (con nombres de función genera solo esas, para probar candidatas). El tema (melodía A/B en corcheas, acordes) es texto; cada pantalla es
  una función de arreglo que reusa piezas (`add_melody`, `add_bass`, `add_arp`, `add_shimmer`, `add_drums`). Loops
  perfectos (lo que se pasa vuelve al inicio del loop). Volumen percibido igualado por RMS.
- `importar_fx.py musica`: carpeta Sounds/Music, estéreo 32 kHz, OGG en streaming (compression 3).
- `scr_audio`: director DECLARATIVO. `music_wanted()` resume el estado y `music_pick()` (regla pura, con autopruebas)
  decide el tema; `music_set()` hace el fundido y no reinicia el tema que ya suena; `music_step()` (Step del manager)
  aplica la energía de la pelea, corta los fundidos terminados y mueve el filtro de la pausa.
- Toda la música (también la cortina de los shows) sale por un emisor con bus propio: el filtro de la pausa no toca la interfaz.
- LAN: nada por la red; cada equipo decide con el estado que ya tiene. El cambio de tema se escribe en el registro
  (`música: "round"`).
- `snd_round_music` viejo → `snd_round_music_desc`.

## Autopruebas (519)
Reglas de tema por estado, energía de la pelea, cada tema con su sonido, no reiniciar el mismo tema, fundido del viejo,
punto de loop del título, volumen de Opciones, la música baja rápido con las voces y vuelve suave.

## Falta / ideas
- Escucharlo en el celular (streaming en Android).
- Música por mapa (los temas son datos: un arreglo más en musica.py y una entrada en `music_themes`).
