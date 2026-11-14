# ADR-006: Mejores momentos por clips de fotos (superficies → sprites)

## Estado
Aceptada (Fase 7, Parte 5.2)

## Contexto
El show de entretiempo muestra 1 a 3 "mejores momentos" del bloque de rondas, comentados por Lalo y
Gertrudis. Hace falta poder volver a ver algo que ya pasó, en PC y en celular, sin que el juego pierda
fluidez ni memoria, y sin que el juego tenga que saber que existe la TV.

## Alternativas consideradas
- **Repetición real** (grabar el estado o los inputs de todo cada frame y volver a simularlo): exacta y
  con cámara libre, pero cara, frágil (cualquier cambio de física rompe las repeticiones; los números al
  azar tienen que ser deterministas) y mucho trabajo.
- **Grabar video** de la pantalla: no hay forma práctica y liviana en GameMaker multiplataforma.
- **Clips de fotos (elegida)**: un búfer circular de fotos chicas de la pantalla; cuando pasa algo bueno,
  esas fotos (el "antes") más algunas siguientes (el "después") se guardan como un sprite, como un GIF.

## Decisión
- `scr_highlights`. Cada `HL_CAPTURE_EVERY` (6) frames, la `application_surface` se copia achicada
  a la siguiente de `HL_RING` (16) superficies de 320×180, con la vista de la cámara y la posición de cada
  jugador. La copia se hace en el Draw GUI de `obj_game_manager`: la imagen ya está completa y sin interfaz.
- Escucha el registro de eventos (`match_events_listen`, ver `scr_match_events`): un evento con
  **puntaje de espectáculo** ≥ `HL_MIN_SCORE` copia el búfer a un clip (GPU → GPU, `surface_copy`) y suma
  `HL_AFTER` (8) fotos más. Un evento mejor durante ese tiempo **mejora** el mismo clip (baja → racha).
- El clip se pasa a **sprite de a una foto por frame** (`sprite_add_from_surface`) y cada superficie se libera:
  no hay un tirón el frame de la baja, y los sprites no se pierden como las superficies.
- Máximo `HL_MAX_CLIPS` (3) por bloque; uno mejor reemplaza al de menor puntaje (`sprite_delete`).
  Al empezar el bloque siguiente se borran todos. El búfer se libera al empezar el entretiempo.
- La repetición (`highlight_clip_draw`) va en cámara lenta (`HL_PLAY_FRAMES` por foto) con un círculo rojo
  ("telestrador") sobre el protagonista: su posición guardada en cada foto, o donde estaba al morir.

## Consecuencias
### Positivas
- Barato: una copia achicada cada 6 frames; nada que dependa de la física.
- Memoria estable y acotada (≈ 3,6 MB de búfer + ≈ 5,4 MB por clip, solo durante el bloque).
- Desacoplado: si se borra `scr_highlights`, el juego y las estadísticas siguen iguales.
- Preparado para celular: las superficies se comprueban siempre (`surface_exists`); si se pierde una foto
  de un clip antes de convertirse, ese clip se descarta y nada se rompe.

### Negativas / trade-offs aceptados
- 10 fotos por segundo: la repetición es "a saltos" (se acepta: es el estilo GIF y en cámara lenta luce).
- La cámara de la repetición es la que había: no se puede mover ni acercar.
- La imagen es la de la pantalla del host (en red, los clientes recibirían el sprite o no verían clips).
- El `FAKE_DEATH_WIN` se detecta al terminar la ronda: su clip muestra el final, no el momento del ragdoll.
