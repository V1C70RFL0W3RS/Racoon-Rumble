 /// @description Constantes globales del juego. Único lugar donde viven los "números mágicos".
/// Organizado por sistema. Al agregar una macro, ponla en su sección (no al final del archivo).

// Activa los afinadores y la depuración temporal (hombro, cadáver). Poner en false para publicar.
#macro DEBUG_TOOLS false
#macro Release:DEBUG_TOOLS false
// Atajos de prueba en el menú (F4): saltar a cualquier parte del flujo (scr_debug_shortcuts). Release: no existen.
#macro DEBUG_SHORTCUTS true
#macro Release:DEBUG_SHORTCUTS false
// Autopruebas al arrancar (scr_selftest): resultado en la ventana Output. Release: no corren.
#macro DEBUG_SELFTEST true
#macro Release:DEBUG_SELFTEST false
#macro DEBUG_SC_KEY     vk_f4   // abre/cierra el panel de atajos
#macro DEBUG_SC_PAD     gp_select   // lo mismo con el mando: Back / Select / Share
#macro DEBUG_SC_PLAYERS 4       // los atajos completan con jugadores de relleno hasta este número
#macro DEBUG_DOT_HALF 1   // puntos de depuración: cuadro de (2 × esto + 1) px; 1 = 3x3, 2 = 5x5

// =============================================================================
// JUGADORES
// =============================================================================
#macro MAX_PLAYERS 8
#macro PLAYER_MAX_HP 1                  // 1 = un golpe mata (pilar de diseño)
enum PLAYER_STATE { IDLE, RUN, JUMP, FALL, CROUCH, SLIDE, HURT, DEAD, RAGDOLL, SEATED }

// --- Movimiento horizontal (Duck Game, biblia 4.3 y 4.3.1) ---
#macro PLAYER_MOVE_SPEED  3.1
#macro PLAYER_ACCEL       0.55     // igual en suelo y aire
#macro PLAYER_FRICTION    0.25     // igual en suelo y aire, se aplica CADA frame

// --- Salto, gravedad y flap ---
#macro PLAYER_GRAVITY         0.2
#macro PLAYER_JUMP_FORCE     -4.9
#macro PLAYER_JUMP_CUT_MULT   0.5
#macro PLAYER_MAX_FALL_SPEED  8
#macro PLAYER_FLAP_MAX_FALL   1
#macro PLAYER_FLAP_LIFT       0.15

// --- Agacharse y deslizarse (biblia 4.4.2) ---
#macro PLAYER_SLIDE_MIN_SPEED      1.0    // velocidad mínima para que "abajo" inicie un slide
#macro PLAYER_SLIDE_STOP_SPEED     0.3    // por debajo de esto el slide se considera detenido y pasa a agachado
#macro PLAYER_CROUCH_FRICTION_MULT 0.28   // fricción × esto en slide y crouch (0.25 × 0.28 = 0.07)

// --- Feel del salto ---
#macro PLAYER_COYOTE_FRAMES       7
#macro PLAYER_JUMP_BUFFER_FRAMES  4
#macro PLAYER_CORNER_CORRECT_PX   4     // NO es de Duck Game: ayuda extra, se puede quitar
#macro PLAYER_PLATFORM_DROP_FRAMES 4     // frames que ignora las plataformas (cajas) tras bajarse con abajo + saltar

// --- Animación ---
#macro PLAYER_RUN_ANIM_RATE     0.08    // frames de animación avanzados por cada píxel/step de velocidad
#macro PLAYER_JUMP_START_FRAMES 4       // steps que se muestra la pose de despegue

// --- Brazo ---
// Posición del hombro respecto al origin del jugador (pies, centro). Y negativa = hacia arriba.
#macro PLAYER_SHOULDER_X -2
#macro PLAYER_SHOULDER_Y -12
#macro PLAYER_ARM_LENGTH  4             // distancia del hombro a la mano (donde se agarra), en px. Antes 9; el sprite del brazo mide ~6 px
#macro PLAYER_HAND_OFFSET -1             // desvío de la mano perpendicular al brazo, en px: + = más abajo, - = más arriba (con el brazo al frente)
#macro PLAYER_ARM_WALL_MARGIN  4        // px extra al probar si lo sostenido toca una pared
#macro PLAYER_ARM_RAISE_SPEED  0.2      // qué tan rápido sube el brazo (0-1 por frame): 0.2 = ~5 frames

// --- Brazo al deslizar ---
#macro PLAYER_SLIDE_AIM_DEG       0     // ángulo del brazo CON arma al deslizar, relativo a hacia dónde mira (0 = de frente, + = arriba)
#macro PLAYER_SLIDE_ARM_FREE_DEG  0     // ángulo del brazo SIN arma al deslizar, mirando a la derecha (0 = adelante, 90 = arriba, 270 = colgando)

// =============================================================================
// INPUT
// =============================================================================
#macro INPUT_STICK_DEADZONE 0.25   // el stick debe pasar de esto para contar como movimiento (izquierda/derecha)
#macro INPUT_STICK_VERTICAL 0.5    // arriba/abajo piden más: correr en diagonal no agacha ni apunta arriba sin querer

// --- Mando (scr_player_input) ---
// DECISIÓN: el esquema de botones vive SOLO aquí. Reasignar botones en ajustes (más adelante) = cambiar
// estos valores por variables del jugador, sin tocar el resto del juego.
#macro INPUT_GAMEPAD_SLOTS  12            // ranuras que revisa GameMaker (Windows: 0-3 XInput, 4-11 el resto)
#macro INPUT_PAD_JUMP       gp_face1      // A / Cruz
#macro INPUT_PAD_GRAB       gp_face3      // X / Cuadrado
#macro INPUT_PAD_RAGDOLL    gp_face4      // Y / Triángulo
#macro INPUT_PAD_FIRE       gp_shoulderrb // RT / R2 (gatillo)
#macro INPUT_PAD_FIRE_ALT   gp_shoulderr  // RB / R1: también dispara
#macro INPUT_PAD_START      gp_start      // Start / Options
#macro INPUT_PAD_LEAVE      gp_select     // mantener en la casa = irse (Back / Select / Share)
#macro INPUT_PAD_JOIN       gp_face1      // unirse (el mismo que saltar)
#macro INPUT_PAD_CONFIRM    gp_face1      // menús: elegir
#macro INPUT_PAD_BACK       gp_face2      // menús: volver (B / Círculo)

// --- Controles táctiles (scr_touch) ---
// Tamaños en fracciones del LADO CORTO de la pantalla (u): se ven igual en cualquier celular.
#macro TOUCH_TOGGLE_KEY     vk_f9   // PC: prende/apaga los botones táctiles para probarlos con el mouse
#macro TOUCH_MAX_FINGERS    5       // dedos que se leen a la vez (multitouch)
#macro TOUCH_MARGIN         0.03    // separación de los bordes (× u): pegados al borde, tapan menos el mapa
#macro TOUCH_DPAD_R         0.16    // radio de la cruceta (× u)
#macro TOUCH_DPAD_HIT       1.45    // la cruceta toma dedos hasta este múltiplo de su radio
#macro TOUCH_DPAD_DEAD      0.22    // centro muerto de la cruceta (fracción de su radio)
#macro TOUCH_DPAD_DIAG      0.38    // sin(22.5°): umbral de cada eje (8 direcciones)
#macro TOUCH_BTN_R          0.068   // radio base de los botones de acción (× u)
#macro TOUCH_HIT_SCALE      1.25    // zona de toque de un botón = su radio × esto
#macro TOUCH_ALPHA          0.45    // opacidad de los botones sueltos (se ve el mapa y los jugadores detrás)...
#macro TOUCH_ALPHA_DOWN     0.85    // ...y apretados (el sprite además cambia al cuadro 1: hundido)
#macro TOUCH_SKIP_SHOW_FRAMES 180   // en los shows, SKIP aparece al tocar la pantalla y se esconde a los 3 s
#macro TOUCH_SKIP_FADE_FRAMES 12    // fundido de entrada y salida del botón SKIP
#macro TOUCH_VOTE_X         0.13    // flechas de la votación del podio: distancia a cada borde (fracción del ancho)...
#macro TOUCH_VOTE_H         0.12    // ...y tamaño del sprite (fracción del alto de la pantalla; escala entera)
#macro TOUCH_ICON_FILL      0.92    // fracción del ancho del sprite spr_touch_* que ocupa el botón redondo

// =============================================================================
// OBJETOS AGARRABLES (todo lo que hereda de obj_holdable: armas, piezas de cadáver...)
// =============================================================================
// --- Físicas sueltos en el mundo ---
#macro HOLDABLE_GRAVITY           0.2     // igual que la del jugador (biblia P10)
#macro HOLDABLE_MAX_HSP           12      // tope de velocidad horizontal (biblia 4.3)
#macro HOLDABLE_MAX_VSP           8       // tope de velocidad vertical
#macro HOLDABLE_GROUND_FRICTION   0.25    // fricción en el suelo
#macro HOLDABLE_AIR_FRICTION      0.175   // fricción en el aire (0.25 × 0.7)
#macro HOLDABLE_WALL_BOUNCE       0.4     // fracción de velocidad que conserva al rebotar en una pared
#macro HOLDABLE_BOUNCE_MIN_SPEED  1.5     // por debajo de esto no rebota: se posa
#macro HOLDABLE_SETTLE_RATE       0.25    // qué rápido se endereza al aterrizar (0 a 1)

// --- Desincrustar y colocar ---
#macro HOLDABLE_MAX_PUSHOUT       32      // máximo que se mueve un holdable ya incrustado para salir del mapa
#macro HOLDABLE_OVERLAP_PUSHOUT   96      // máximo de px que se busca un lugar libre si nace solapado

// --- Agarrar ---
#macro HOLDABLE_GRAB_RADIUS       24      // distancia máxima para agarrar

// --- Lanzar (en movimiento o hacia arriba) ---
#macro HOLDABLE_THROW_MIN_SPEED   0.5     // si abs(hsp) supera esto, "se está moviendo" → lanza
#macro HOLDABLE_THROW_SPEED       7.5     // velocidad horizontal ABSOLUTA al lanzar corriendo
#macro HOLDABLE_THROW_LIFT       -2       // impulso vertical al lanzar
#macro HOLDABLE_THROW_UP_SPEED    5       // velocidad al lanzar hacia arriba
#macro HOLDABLE_THROW_DIAG_SPEED  7       // velocidad al lanzar en diagonal (arriba + corriendo), a 45°
#macro HOLDABLE_CRUSH_BOUNCE      2.5     // saltito hacia arriba al caerle en la cabeza a un jugador (px/frame)
#macro HOLDABLE_THROW_SPIN        14      // grados por frame que gira al lanzarlo

// --- Soltar quieto ---
#macro HOLDABLE_DROP_SPEED        3       // impulso horizontal al soltarlo quieto (suave)
#macro HOLDABLE_DROP_LIFT        -2       // pequeño impulso hacia arriba, para un arco corto
#macro HOLDABLE_DROP_SPIN         3       // giro suave al soltarlo quieto

// =============================================================================
// ARMAS (lo que solo aplica a quien dispara)
// =============================================================================
// --- Retroceso (biblia P8) ---
#macro WEAPON_KICK_LIFT 0.333   // fracción del retroceso que empuja al jugador hacia arriba

// --- Disparo vacío (clic sin balas) ---
#macro WEAPON_DRY_FIRE_DELAY   18    // frames entre clics vacíos (también si es automática y se mantiene el botón)
#macro WEAPON_DRY_KICK         4     // grados que tironea el arma en cada clic vacío
#macro WEAPON_DRY_FLASH_FRAMES 5     // frames que se ve el destello gris en la boca del cañón

// --- Arma vacía: desaparece al quedar quieta (como Duck Game) ---
#macro WEAPON_EMPTY_DESPAWN_DELAY 60   // frames quieta en el piso, vacía y sin dueño, antes de empezar a desvanecerse
#macro WEAPON_DESPAWN_FADE_FRAMES 20   // frames del desvanecido; al terminar sale humo y se destruye
// --- Humo del cañón (calor del arma) ---
#macro WEAPON_HEAT_DECAY   0.004  // calor (0 a 1) que pierde el arma por frame
#macro WEAPON_SMOKE_DELAY  10     // frames sin disparar antes de que empiece a humear
#macro WEAPON_SMOKE_MIN    0.05   // por debajo de este calor ya no humea
#macro WEAPON_SMOKE_RATE   0.35   // probabilidad por frame de soltar humo con el calor al máximo

// --- Casquillos (obj_fx_shells) ---
#macro SHELL_LIFE        600    // frames que dura cada casquillo (10 s a 60 fps)
#macro SHELL_FADE        60     // últimos frames en los que se desvanece
#macro SHELL_GRAVITY     0.2
#macro SHELL_MAX_FALL    6
#macro SHELL_BOUNCE      0.45   // fracción de velocidad que conserva al rebotar
#macro SHELL_REST_SPEED  1.0    // si cae más lento que esto, se queda acostado en el piso
#macro SHELL_FRICTION    0.6    // velocidad horizontal que conserva en cada rebote contra el piso
#macro SHELL_COL_BRASS   make_colour_rgb(214, 170, 60)   // latón (pistola, SMG)
#macro SHELL_COL_RED     make_colour_rgb(178, 40, 40)    // cartucho de escopeta
#macro PROJECTILE_CONTACT_SEARCH 12     // px máximos que se busca el punto de impacto delante de la bala (mayor que media máscara)

// --- Puntitos de munición (accesibilidad, ver global.settings.show_ammo_pips) ---
#macro AMMO_PIPS_SHOW_FRAMES 90   // frames visibles tras disparar o agarrar (1.5 s a 60 fps)
#macro AMMO_PIPS_FADE_FRAMES 20   // últimos frames en los que se desvanecen
#macro AMMO_PIPS_PER_ROW     10   // puntitos por fila (la SMG de 30 ocupa 3 filas)
#macro AMMO_PIPS_SIZE        2    // lado de cada puntito, en px
#macro AMMO_PIPS_GAP         1    // separación entre puntitos, en px
#macro AMMO_PIPS_MARGIN_Y    3    // px entre la cabeza y la fila de abajo

// --- Spawners de objetos (obj_item_spawner, catálogo en scr_spawn_items) ---
enum SPAWN_GROUP { WEAPON, HAT, EQUIPMENT }   // grupos de las opciones aleatorias
#macro ITEM_SPAWNER_RESPAWN_FRAMES 300   // frames que espera un punto libre antes de generar otro objeto (5 s a 60 fps)
#macro ITEM_SPAWNER_CHECK_RADIUS   32    // px: si el objeto se aleja más que esto, el punto cuenta como libre

// =============================================================================
// CADÁVER
// =============================================================================
#macro CORPSE_INERTIA            0.5    // fracción de la velocidad del jugador que heredan (biblia 4.4.5)
#macro CORPSE_POP_SPEED         -2      // saltito hacia arriba al morir
#macro CORPSE_SPAWN_JOINT_Y      0      // altura del punto de unión sobre los pies al morir (a ojo: la cintura)
#macro CORPSE_SPAWN_PUSHOUT      24     // máximo que se mueve el cadáver entero al nacer
#macro CORPSE_SNAP_FACTOR        5      // si las piezas se separan más de 5 veces el largo del cuerpo, se reencuentran
#macro CORPSE_HIT_TUMBLE         0.25   // volteo al morir: fracción del empujón horizontal de la bala (el pecho recibe más)
#macro CORPSE_JOINT_INV_MASS     2      // masa inversa de la cintura (2 = la mitad de una pieza): más alto = más suelta
#macro CORPSE_JOINT_DAMPING      0.98   // la cintura pierde un poco de velocidad por frame (evita temblores)
#macro CORPSE_JOINT_RADIUS       6      // radio de la cintura contra el mapa = centro de una pieza tirada -> piso (bbox 22 - origen 16)
#macro CORPSE_FOLD_MIN           0.8    // las piezas no se acercan a menos de esta fracción de su distancia de reposo (≈ 60° de doblez)
#macro CORPSE_SPINE_STIFFNESS    0.12   // "columna": cuánto tiende a enderezarse por pasada (0 = trapo, 1 = tabla)
#macro CORPSE_WORN_BODY_X        0      // chaleco sobre la pieza superior: centro del torso respecto de su origen
#macro CORPSE_WORN_BODY_Y        3
#macro CORPSE_SOLVER_PASSES     3      // pasadas del solucionador por frame (más = más firme, más caro)
#macro CORPSE_AIR_FRICTION_MULT  0.3    // biblia 4.4.5 E: 70 % menos resistencia al aire
#macro CORPSE_BOUNCE             0.6    // rebota con el 60 % de su velocidad
#macro CORPSE_DRAW_SLACK         2      // px que puede estirarse el dibujo antes de recortarlo
#macro CORPSE_IMPACT_MULT        1      // cuánto lo mueve una bala (× AmmoDef.impact)
#macro CORPSE_BLOCK_CHANCE       0.5    // probabilidad de que CADA pieza detenga una bala (las dos juntas: 75 %)

// =============================================================================
// RAGDOLL ("hacerse el muerto", scr_player_ragdoll). El cuerpo usa la física del CADÁVER.
// =============================================================================
#macro RAGDOLL_COOLDOWN_FRAMES   24     // espera entre entrar y salir (0,4 s a 60 fps): no sirve de esquiva instantánea
#macro RAGDOLL_INERTIA           1      // fracción de la velocidad del jugador que hereda el cuerpo (1 = toda: sigue su arco)
#macro RAGDOLL_TUMBLE            0.35   // volteo al tirarse: fracción de hsp (la cabeza se adelanta a los pies)
#macro RAGDOLL_CRAWL_INTERVAL    16     // frames entre un saltito de arrastre y el siguiente (≈ lo que dura en el aire)
#macro RAGDOLL_CRAWL_IMPULSE     0.9    // empujón horizontal de cada saltito, IGUAL para las dos piezas (si no, gira)
#macro RAGDOLL_CRAWL_HOP_LEAD   -1.25   // saltito de la pieza que va adelante (hacia donde se mueve)
#macro RAGDOLL_CRAWL_HOP_TRAIL  -1.1    // saltito de la de atrás: apenas más bajo, para que la cintura se doble poco
#macro RAGDOLL_STRUGGLE_INTERVAL 8      // atrapado: frames entre una sacudida y la siguiente
#macro RAGDOLL_STRUGGLE_IMPULSE  1.8    // atrapado: empujón a la pieza que cuelga
#macro RAGDOLL_GETUP_HOP        -2.5    // saltito al levantarse

// =============================================================================
// EQUIPAMIENTO (scr_equipment, ADR-004). Lo puesto se guarda como DATOS en el jugador.
// =============================================================================
enum EQUIP_SLOT { HEAD, BODY, FEET, COUNT }
#macro EQUIP_NONE          -1     // equip_slot de lo que no se equipa (armas, cajas...)
#macro EQUIP_DROP_POP      -3     // al caerse (ragdoll, muerte), sale volando hacia arriba
#macro EQUIP_DROP_HSP_VAR   1.5   // ± velocidad horizontal al azar al caerse
#macro EQUIP_DROP_INERTIA   0.5   // fracción de la velocidad del jugador que hereda
#macro EQUIP_DROP_SPIN      12    // grados por frame que gira al caerse
#macro HAT_GRIP_Y          -3     // la mano lo sujeta 3 px sobre la base (origen abajo al centro)
#macro HAT_AIR_FRICTION_MULT 0.6  // un gorro "planea" un poco más que un arma
enum HAT_RARITY { NONE, COMMON, RARE, LEGENDARY }   // rareza de un gorro (scr_hats): define su precio
#macro HAT_PRICE_COMMON     60    // precios de la teletienda (plan_perfiles.md §6.7)
#macro HAT_PRICE_RARE       120
#macro HAT_PRICE_LEGENDARY  200
#macro SHOP_SLOTS           3     // teletienda: gorros que ofrece el vendedor
#macro SHOP_SAY_FRAMES      330   // teletienda: cada cuánto alterna el vendedor entre la oferta y una frase (5,5 s; antes 2,5 s: hablaba demasiado, pedido del usuario)
#macro SHOP_TURN_SECONDS    20    // teletienda después de la partida: tiempo de cada turno
#macro SHOP_BOX_PRICE       40    // caja sorpresa (Etapa 2: premio de la ruleta con ticket; no se vende en la teletienda)
#macro SHOP_COUNTER_X1      0.16  // teletienda: el mostrador va de aquí a 1 - esto (fracción del ancho del anuncio)
#macro SHOP_COUNTER_Y       0.56  // teletienda: arriba del mostrador (donde se apoyan los gorros), fracción del anuncio
#macro SHOP_COUNTER_H       0.12  // teletienda: alto del mostrador
#macro SHOP_VENDOR_H        0.40  // teletienda: alto del vendedor (fracción del anuncio)
#macro SHOP_SAY_W           0.8   // teletienda: ancho de lo que dice el vendedor (fracción del anuncio)
#macro SHOP_AD_X1           0.07  // el anuncio de la teletienda: de aquí a 1 - esto del ancho de la GUI
#macro SHOP_AD_Y1           0.05  // ...y de aquí a SHOP_AD_Y2 del alto (abajo se ve la casa: quién sigue comprando)
#macro SHOP_AD_Y2           0.78
#macro SHOP_AD_IN_FRAMES    48    // entrada del anuncio: raya, se abre la imagen, se va la estática
#macro SHOP_AD_OUT_FRAMES   36    // salida: estática, se cierra en una raya, se apaga
#macro SHOP_AD_CUT_FRAMES   16    // corte con estática entre un turno y el siguiente
#macro SHOP_AD_BG_TOP       $5A1E3C   // fondo del anuncio (BGR): violeta de teletienda
#macro SHOP_AD_BG           $2A0C18
#macro SHOP_AD_RAY          $C040E0   // rayos que giran detrás del vendedor (BGR: rosa)
#macro SHOP_TALK_MAX        45    // el vendedor mueve la boca a lo sumo estos frames por frase (0,75 s: frases cortas)
#macro SHOP_VOICE_EVERY     8     // un blip de voz cada tantos frames mientras habla
#macro SHOP_FX_BURST_FPS    30    // destello de compra (tira de pixelfx a 30 fps)
#macro SHOP_FX_CONFETTI_FPS 15    // confeti (la tira se importó con un cuadro de cada dos)
#macro SHOP_GLITCH_JITTER   2     // casa: cuánto tiembla (px) el mapache de quien sigue comprando
#macro SHOP_COUNTER_COL     $3A5A8C   // madera (BGR)
#macro SHOP_COUNTER_DARK    $1E3050
#macro SHOP_COUNTER_TOP     $6FA0D8
#macro HAT_WORN_DX          -1    // gorro puesto: 1 px más atrás que el casco (de pie, corriendo, saltando, agachado)
#macro HAT_WORN_DY           0
#macro ARMOR_BULLET_BLOCK    1    // balas que detiene un casco o un chaleco antes de romperse
#macro PLAYER_HEAD_ZONE_DEPTH 2   // centro de la cabeza: px "hacia adentro" desde la base del gorro
#macro PLAYER_HEAD_ZONE_RADIUS 5  // una bala que pasa a esta distancia del centro pega en la cabeza
#macro HELMET_FRAME_DENTED 1     // frame de spr_helmet abollado (por una caja o un pisotón)
#macro HELMET_COL_A  make_colour_rgb(98, 112, 58)    // pedazos del casco (verde oliva)
#macro HELMET_COL_B  make_colour_rgb(66, 76, 38)
#macro VEST_COL_A    make_colour_rgb(58, 70, 92)     // pedazos del chaleco (azul marino y caqui)
#macro VEST_COL_B    make_colour_rgb(128, 112, 78)
#macro BOOTS_COL      make_colour_rgb(104, 68, 40)   // pedazos de las botas
#macro BOOTS_COL_DARK make_colour_rgb(66, 42, 24)
#macro PLAYER_STOMP_MIN_FALL 1.5   // con botas, cayendo a esta velocidad o más sobre una cabeza, la pisa y mata
#macro PLAYER_STOMP_BOUNCE   4     // rebote al pisar una cabeza (como un salto corto)
#macro PLAYER_SPIKE_POP      3     // empujón hacia arriba del cadáver al morir en pinchos
// Objetos destructibles (cajas) que caen sobre pinchos. Velocidad al llegar = √(0.4 × altura en px):
// soltada desde la mano (~12 px) llega a ~2 → nada; 3 bloques (48 px) ~4,4 → 2 de daño (se raja);
// ~7 bloques (115 px) ~6,8 → 4 de daño → la caja (4 de vida) se rompe.
#macro SPIKE_BREAK_MIN_SPEED   3      // px/frame: más lento no le hace nada
#macro SPIKE_SPEED_PER_DAMAGE  1.25   // cada tanto más rápido, +1 de daño
// Zonas de un golpe: qué ranura lo puede detener (scr_equipment, equip_block_order).
enum HIT_ZONE { HEAD, BODY, TOP }

// =============================================================================
// CAJA (obj_crate)
// =============================================================================
#macro CRATE_HP           4      // vida: escopeta de cerca = 1 tiro, pistola/SMG = 4, Magnum = 2
#macro CRATE_IMPACT_MULT  0.5    // pesa más que un cadáver: las balas la mueven la mitad
#macro CRATE_WALL_BOUNCE  0.3
#macro CRATE_AIR_FRICTION_MULT 0.35   // fricción en el aire × esto (1 = como un arma; cadáver 0.3). Menor = vuela más lejos
#macro CRATE_GRIP_X      -6      // la mano la toma de un costado: la caja queda adelante
#macro CRATE_GRIP_Y       0
#macro CRATE_CRUSH_SPEED  3      // cayendo a esta velocidad (px/frame) o más sobre una cabeza, mata

// =============================================================================
// EFECTOS (partículas, ver scr_fx)
// =============================================================================
#macro FX_SMOKE_COUNT 8                 // partículas por bocanada de humo (fx_smoke_puff)
#macro FX_SPARK_COUNT 6                 // chispas por bala que choca con una pared
#macro FX_SPARK_SPREAD 55               // ± grados del abanico de chispas (alrededor del rebote)
#macro FX_MUZZLE_SPREAD 25              // ± grados del cono del fogonazo

#macro FX_DEBRIS_MAX 160               // tope de restos (casquillos + pelo) en pantalla; al pasarlo se borra el más viejo

// --- Pelo (al morir y al dispararle al cadáver). Son restos: chocan con el mapa ---
#macro FX_FUR_DEATH_COUNT  14     // mechones al morir de un disparo
#macro FX_FUR_DEATH_SPREAD 70     // ± grados alrededor de la dirección de la bala
#macro FX_FUR_HIT_COUNT    4      // mechones por bala que golpea una pieza del cadáver
#macro FX_FUR_HIT_SPREAD   50
#macro FX_FUR_BODY_Y      -8      // altura desde los pies de donde sale el pelo al morir (mitad del cuerpo)
#macro FX_FUR_LEN          3      // largo de cada mechón (px)
#macro FX_FUR_SPEED_MIN    1      // velocidad inicial (px/frame)
#macro FX_FUR_SPEED_MAX    3
#macro FX_FUR_DRAG         0.1    // fracción de velocidad que pierde por frame (el aire)
#macro FX_FUR_GRAVITY      0.05   // con el drag da una caída terminal de ~0.45 px/frame
#macro FX_FUR_SWAY         0.4    // vaivén al caer (px/frame); ~4 px de lado a lado
#macro FX_FUR_SWAY_RATE    6      // grados de fase por frame: un vaivén completo cada ~60 frames
#macro FX_FUR_SPIN         8      // ± grados por frame que gira en el aire
#macro FX_FUR_LIFE_MIN     150    // frames que dura cada mechón (incluye el tiempo en el piso)
#macro FX_FUR_LIFE_MAX     240
#macro FX_FUR_FADE         40     // últimos frames en que se desvanece

// --- Astillas (cajas). Son restos con física de casquillo ---
#macro FX_SPLINTER_HIT_COUNT   2      // astillas por bala que golpea una caja
#macro FX_SPLINTER_HIT_SPREAD  50
#macro FX_SPLINTER_BREAK_COUNT 14     // astillas al romperse
#macro FX_SPLINTER_SPEED_MIN   1
#macro FX_SPLINTER_SPEED_MAX   3.5
#macro FX_SPLINTER_LIFT        1      // impulso extra hacia arriba, para que salten
#macro FX_SPLINTER_LIFE        300    // frames (5 s)
#macro FX_ARMOR_SHARD_COUNT    10     // pedazos al romperse un casco o un chaleco
#macro FX_ARMOR_SHARD_SPREAD   70
#macro FX_WOOD_COL_LIGHT  make_colour_rgb(198, 134, 72)   // mismos tonos que spr_crate
#macro FX_WOOD_COL_DARK   make_colour_rgb(110, 62, 30)

// =============================================================================
// AUDIO (ver scr_audio)
// =============================================================================
#macro SFX_MIN_GAP_MS      30    // el MISMO sonido no se repite antes de esto (evita encimar copias)
#macro SFX_MAX_VOICES      4     // copias simultáneas del mismo sonido; al pasarlo se corta la más vieja
#macro SFX_GAIN_VAR        0.12  // variación de volumen al azar (0.12 ≈ hasta -1 dB): menos fatiga
#macro SFX_PRIORITY_NORMAL 1
#macro SFX_PRIORITY_HIGH   10    // sonidos que nunca deben cortarse (muerte)
// Música de fondo (director en scr_audio; temas en Doc/arte/sonidos/musica.py). Volumen = Música de Opciones × gain.
#macro MUSIC_FADE_MS          700    // fundido al cambiar de tema (el viejo se va mientras entra el nuevo)
#macro MUSIC_GAIN_TITLE       0.8
#macro MUSIC_TITLE_LOOP_S     3.2    // el título abre con una fanfarria que suena UNA vez; el loop empieza acá (lo imprime musica.py)
#macro MUSIC_GAIN_MENU        0.6    // el menú va suave: se navega con sonidos de la interfaz
#macro MUSIC_GAIN_LOBBY       0.55   // la casa: la tele del lobby habla encima
#macro MUSIC_GAIN_SHOP        0.6
#macro MUSIC_GAIN_PODIUM      0.8
#macro MUSIC_GAIN_ROUND_HOT   0.8    // capa frenética (sobre la de la pelea), a toda energía
// La pelea arranca FRENÉTICA justo en el ¡YA! (mismo tempo que el 3-2-1: 24 cuadros = 150 BPM) y se calma si dura mucho.
#macro MUSIC_CALM_AFTER_MS    20000  // hasta acá, energía completa
#macro MUSIC_CALM_FADE_MS     15000  // en este tiempo la capa frenética se va del todo
#macro MUSIC_CALM_MIN         0.7    // y la base queda a esta fracción de su volumen
#macro MUSIC_PAUSE_CUTOFF     700    // Hz: en la pausa la música se oye "detrás de la pared" (pasa-bajos)
#macro MUSIC_OPEN_CUTOFF      16000  // Hz: filtro abierto (sin pausa); arriba de esto se apaga el filtro
#macro MUSIC_CUTOFF_SPEED     0.18   // cuánto se acerca el filtro a su meta por Step (fundido de la pausa)
// Como en la tele: la música BAJA sola mientras habla un presentador (sus blips de voz) y vuelve al callarse.
#macro MUSIC_DUCK_GAIN        0.45   // volumen de la música mientras hablan (fracción)
#macro MUSIC_DUCK_HOLD_MS     250    // sigue baja este rato después del último blip (entre letras y espacios)
#macro MUSIC_DUCK_DOWN        0.12   // cuánto baja por Step (≈ 80 ms hasta el fondo: no se pisa la 1.ª sílaba)
#macro MUSIC_DUCK_UP          0.025  // cuánto sube por Step (≈ 0,4 s: vuelve suave)

// =============================================================================
// PARTIDA (rondas, lobby, intermission)
// =============================================================================
#macro LOBBY_JOIN_KEY            vk_space
// Inicio de ronda (scr_round_intro): 3, 2, 1 rápido, ¡YA! y música
#macro ROUND_COUNT_STEPS        3      // números de la cuenta
#macro ROUND_COUNT_STEP_FRAMES  24     // cuadros de cada número (0,4 s a 60 fps: frenético)
#macro ROUND_GO_MS              650    // cuánto se ve "¡YA!"
#macro ROUND_BEEP_SEMITONES     [0, 4, 7]   // 3, 2, 1 = Do, Mi, Sol (y ¡YA! el Do de arriba): acorde de la música de la pelea
#macro ROUND_MUSIC_GAIN         0.7    // música de la partida (x volumen de Música de Opciones)
#macro ROUND_RAYS               12     // rayos de color detrás del número
#macro ROUND_WIN_Y         0.42    // cartel del ganador de la ronda: altura del centro (fracción de la pantalla)
#macro ROUND_WIN_BAND_H    0.22    // alto de la franja oscura
#macro ROUND_WIN_TEXT_H    0.10    // alto de la letra
#macro ROUND_WIN_OPEN_MS   180     // la franja se abre en este tiempo
#macro ROUND_WIN_POP       0.9     // cuánto más grande entra el texto antes de rebotar
#macro ROUND_PHRASE_SEEDS  65536   // número de frase del cartel (cabe en u16 en la foto de la red)
#macro ROUND_COL_DRAW      make_colour_rgb(170, 170, 180)   // empate: gris
#macro ROUND_COL_3              make_colour_rgb(235, 70, 60)    // el 3 rojo
#macro ROUND_COL_2              make_colour_rgb(245, 150, 40)   // el 2 naranja
#macro ROUND_COL_1              make_colour_rgb(250, 215, 60)   // el 1 amarillo
#macro ROUND_COL_GO             make_colour_rgb(110, 235, 110)  // ¡YA! verde
#macro MATCH_ROUND_END_FRAMES    150    // pausa tras terminar la ronda (2.5 s a 60 FPS)
#macro MATCH_LAST_ALIVE_FRAMES   180    // con uno solo en pie, 3 s de espera: si también muere, es empate
#macro MAP_NAME_PREFIX           "rm_map_" // toda room con este prefijo entra al pool de mapas

// --- Registro de eventos (scr_match_events) ---
#macro MATCH_MULTI_KILL_MS        1500   // 2+ bajas del mismo asesino en este tiempo = MULTI_KILL
// "Puntaje de espectáculo": qué tan buen "mejor momento" es cada evento (más alto = mejor).
#macro MATCH_SCORE_KILL           30
#macro MATCH_SCORE_SELF_KILL      45     // morirse solo es gracioso
#macro MATCH_SCORE_STOMP          60
#macro MATCH_SCORE_FAKE_DEATH_WIN 70
#macro MATCH_SCORE_LAST_STANDING  75     // era el último en pie y murió igual (se quedó sin el punto)
#macro MATCH_SCORE_CRUSH          80
#macro MATCH_SCORE_MULTI_KILL     100    // + la cantidad de bajas de la racha

// --- Mejores momentos (scr_highlights, ADR-006) ---
// Memoria: cada foto es de TV_W x TV_H (≈ 225 KB). Búfer HL_RING fotos + cada clip (HL_RING + HL_AFTER)
// fotos: con 16 + 8 son ≈ 3,6 MB de búfer y ≈ 5,4 MB por clip (≈ 16 MB los 3 clips, solo en el entretiempo).
#macro HL_CAPTURE_EVERY 6      // una foto cada tantos frames (10 por segundo)
#macro HL_RING          16     // fotos guardadas del "antes" (1,6 s)
#macro HL_AFTER         8      // fotos del "después" del momento (0,8 s)
#macro HL_MAX_CLIPS     3      // clips por bloque
#macro HL_MIN_SCORE     MATCH_SCORE_KILL   // puntaje de espectáculo mínimo para guardar un clip
#macro HL_PLAY_FRAMES   12     // en la repetición, cada foto dura esto (el doble que al grabarla: cámara lenta)
#macro HL_CIRCLE_R      14     // radio del círculo del telestrador (px de la TV)

// Valores con que arranca la PC del host (global.match.lobby_settings).
#macro MATCH_DEFAULT_SCORE_TO_WIN     3
#macro MATCH_DEFAULT_ROUNDS_PER_BLOCK 3

// TEMPORAL: segundo teclado de testeo, para probar multijugador sin mando físico.
#macro LOBBY_JOIN_KEY_TEST vk_shift

// --- Lobby: PCs y ajustes del host ---
#macro LOBBY_HOST_INDEX   0      // en local, el host es el primero que se unió
// --- Tubo de llegada (obj_lobby_tube) ---
#macro LOBBY_TUBE_INTERVAL  40     // frames entre un jugador y el siguiente
#macro LOBBY_TUBE_HSP_MIN   3      // velocidad con que sale escupido (al azar entre MIN y MAX)
#macro LOBBY_TUBE_HSP_MAX   5
#macro LOBBY_TUBE_VSP      -2.5    // y un poco hacia arriba
#macro LOBBY_TUBE_PIPE_X    3      // tramo vertical del caño dentro de spr_lobby_tube: x, ancho y alto
#macro LOBBY_TUBE_PIPE_W    18     // de la porción que se repite hacia arriba hasta el techo
#macro LOBBY_TUBE_PIPE_H    6
#macro LOBBY_SCORE_MIN    1
#macro LOBBY_SCORE_MAX    20
#macro LOBBY_ROUNDS_MIN   1
#macro LOBBY_ROUNDS_MAX   10
#macro LOBBY_MAX_PLAYERS_MIN  1
#macro LOBBY_MAX_PLAYERS_MAX  8
#macro LOBBY_MAX_PLAYERS_DEFAULT 4

// --- Objetos que se usan (scr_interact) y su menú (scr_menu_options) ---
#macro INTERACT_RADIUS    24     // distancia máxima (desde el pecho) para usar una PC
#macro INTERACT_ANYONE   -2      // use_slot: cualquiera puede usarlo
#macro INTERACT_HOST     -1      // use_slot: solo el host
#macro MENU_REPEAT_DELAY  18     // frames manteniendo una dirección antes de que empiece a repetir
#macro MENU_REPEAT_RATE   6      // frames entre repeticiones
#macro MENU_COLOR         make_colour_rgb(60, 230, 90)   // verde de pantalla (como spr_lobby_pc)
#macro MENU_BG_ALPHA      0.85
#macro MENU_CTX_USER      -100   // contexto de opción = el player_index de quien usa el menú (ropero)
#macro INTERACT_MENU_DY   -34    // el menú de cada usuario se dibuja con su borde de abajo aquí (px sobre sus pies)
#macro SEAT_GETUP_HOP     -3     // saltito al levantarse de un asiento
// --- Sofá (obj_sofa) y arranque de la partida ---
#macro SOFA_PART_W         16     // ancho de cada pieza de spr_sofa (brazo, asiento, brazo)
#macro SOFA_SEAT_DY       -9      // los pies del jugador sentado, respecto de la base del sofá
#macro LOBBY_MIN_PLAYERS   2      // mínimo de jugadores sentados para empezar
#macro LOBBY_START_FRAMES  180    // cuenta regresiva con todos sentados (3 s)
#macro LOBBY_DIM_ALPHA     0.6    // cuánto se oscurece la sala al final de la cuenta
#macro LOBBY_RESPAWN_FRAMES 120   // muerto en el lobby: vuelve por el tubo a los 2 s
#macro LOBBY_LEAVE_FRAMES   60    // mantener "irse" (Select / Retroceso) 1 s para salir de la casa
#macro LOBBY_LEAVE_BAR_W    14    // barrita de "irse" sobre la cabeza: ancho (px del mundo)
#macro LOBBY_LEAVE_BAR_GAP  6     // y cuánto arriba de la cabeza
#macro STATUS_ICON_GAP      10    // ícono de estado (spr_status_icons): su centro, tantos px arriba de la cabeza
#macro STATUS_ICON_ALPHA_MIN 0.35 // titila entre esto y 1 (esperando, no quieto a propósito)
#macro STATUS_ICON_BLINK_SPEED 0.36   // grados por ms: una vuelta por segundo
#macro LOBBY_ZOOM_FRAMES   75     // la cámara tarda esto en "meterse" en la TV
enum LOBBY_PHASE { WAIT, ZOOM, SHOW }

// =============================================================================
// TV — canal TCTV (scr_tv, obj_tv, sh_crt)
// =============================================================================
#macro TV_W              320     // imagen del canal (igual que la vista base: se ve nítida a pantalla completa)
#macro TV_H              180
#macro TV_CRT_STRENGTH   0.8     // efecto de televisor viejo (0 = apagado)
#macro TV_GAME_CRT_STRENGTH 0.6  // lo mismo sobre la partida con "Marco de tele" (más suave: se juega mirándola)
// Letras de la TV: 8 px y 16 px EXACTOS. fnt_title está a 24 PUNTOS = 32 px (no 24): la escala se
// calcula midiendo la fuente al arrancar (tv_init), así queda nítida aunque se cambie el tamaño.
#macro TV_TEXT_PX        8       // alto de la letra chica en la TV (Press Start 2P: grilla de 8)
#macro TV_TEXT_SMALL     (global.tv.text_unit)       // escala para 8 px
#macro TV_TEXT_BIG       (global.tv.text_unit * 2)   // 16 px
#macro TV_TICKER_SCALE   (global.tv.text_unit)
#macro TV_TICKER_H       12      // alto del zócalo de noticias
#macro TV_TICKER_LABEL_W 74      // ancho de la etiqueta "NOTICIAS" (64 px de texto + margen)
#macro TV_TICKER_SPEED   0.6     // px por frame que avanza el zócalo
#macro TV_TICKER_GAP     0       // px de espera entre una noticia y la siguiente
#macro TV_COL_BRAND      make_colour_rgb(222, 92, 40)    // naranja del canal
#macro TV_COL_TICKER     make_colour_rgb(250, 206, 60)   // amarillo del zócalo
#macro TV_COL_GOLD       make_colour_rgb(240, 196, 70)
#macro TV_COL_SKY_TOP    make_colour_rgb(10, 12, 34)
#macro TV_COL_SKY_BOTTOM make_colour_rgb(40, 34, 80)
#macro TV_COL_STAND      make_colour_rgb(30, 26, 40)
#macro TV_COL_CROWD_A    make_colour_rgb(90, 84, 110)   // pelaje del público del estadio
// --- Estadio (tv_draw_stadium): gradas, torres de luces y cartel LED, en px de la TV ---
#macro TV_STAND_TOP      44      // donde empiezan las gradas (arriba, el cielo)
#macro TV_STAND_ROW      9       // alto de cada escalón (una fila de público; las cabezas tapan un poco la fila de atrás)
#macro TV_CROWD_GAP      7       // separación entre espectadores
#macro TV_WALL_Y         84      // muro con el cartel LED. Debajo empieza la cancha: los mapaches de las pruebas (TRIAL_GROUND_Y) quedan DENTRO del césped (profundidad)
#macro TV_WALL_H         10
#macro TV_LIGHT_X        14      // torres de luces, a esta distancia de los bordes
#macro TV_LIGHT_Y        30      // altura de los focos
#macro TV_AD_SPEED       0.5     // px por frame que corre el cartel LED
#macro TV_AD_GAP         16      // espacio entre anuncios
#macro TV_CHEER_DECAY    0.012   // cuánto se calma el público por frame después de un festejo
#macro TV_COL_GRASS      make_colour_rgb(40, 96, 50)     // césped: franja oscura...
#macro TV_COL_GRASS_LIGHT make_colour_rgb(56, 120, 62)   // ...y franja clara
#macro TV_FLOOR_BANDS     8       // pisos en perspectiva (tv_draw_floor_perspective): franjas...
#macro TV_FLOOR_POWER    1.6     // ...que se ensanchan hacia adelante (mayor = más profundidad)
#macro TV_FLOOR_LINE_FAR  18     // líneas que convergen: separación al fondo...
#macro TV_FLOOR_LINE_NEAR 46     // ...y adelante
#macro TV_COL_SHADE      make_colour_rgb(80, 80, 90)    // lo más oscuro de la sombra de los pisos (abajo)
#macro TV_DATA_FILE      "tv_es.json"   // textos del canal (Archivos Incluidos)
// --- Shows (scr_show) ---
#macro SHOW_TYPE_SPEED      0.6    // letras por frame que se escriben
#macro SHOW_VOICE_EVERY     2      // un "blip" de voz cada tantas letras
#macro SHOW_VOICE_PITCH_VAR 0.08   // variación de tono de cada blip (que no suene a robot)
#macro SHOW_HOLD_BASE       60     // frames que queda el texto completo en pantalla...
#macro SHOW_HOLD_PER_CHAR   1.2    // ...más esto por letra (los textos largos se leen más)
#macro SHOW_MOUTH_FRAMES    4      // frames por posición de la boca al hablar
#macro SHOW_BLINK_EVERY     180    // cada cuánto parpadea un presentador que no habla
#macro SHOW_BLINK_FRAMES    8
#macro SHOW_HOSTS_Y         118    // base de los bustos: el escritorio (y 112) tapa solo la parte de abajo y se ve la ropa
#macro SHOW_DIALOG_Y        130    // borde de arriba de la caja de diálogo (3 líneas de texto hasta el zócalo)
#macro SHOW_NAMEPLATE_H     10     // placa con el nombre de quien habla, apoyada arriba de la caja
#macro SHOW_SAFE_BOTTOM     (SHOW_DIALOG_Y - SHOW_NAMEPLATE_H)   // y 120: lo que importa en una escena va ARRIBA de esto (abajo lo tapa el diálogo)
#macro SHOW_LINE_H          10     // alto de cada línea de texto
#macro SHOW_LOBBY_CARD_FRAMES 480  // en la TV del lobby, la placa del torneo dura 8 s entre charlas
#macro SHOW_LOBBY_GAIN      0.35   // volumen de las voces en la TV del lobby
#macro SHOW_STING_FRAMES    150    // cortina del canal al empezar un show (2,5 s)
#macro SHOW_STATIC_FRAMES   20     // estática del cierre (antes de que se apague la tele)
#macro SHOW_POWER_OFF_FRAMES 36    // la tele se apaga (línea → punto)
#macro SHOW_CUT_FRAMES      6      // "corte de cámara" entre escenas: un golpe de estática
#macro SCREEN_FADE_SPEED    0.05   // fundido desde negro (≈ 25 frames)
#macro SCREEN_OFF_FRAMES    36     // la tele que se apaga (raya, punto, negro): 0,6 s (screen_turn_off)
#macro SCREEN_OFF_HOLD_MS   3000   // LAN: el cliente queda en negro como mucho esto, esperando la room nueva
#macro SHOW_MUSIC_GAIN      0.5    // la cortina va bajita: las voces tienen que entenderse
#macro SHOW_MUSIC_FADE_MS   700    // la música se desvanece en el cierre del show
#macro SHOW_STAGE_SCALE     2      // el presentador en el escenario del estadio, al doble
#macro SHOW_STAGE_W         140    // escenario del estadio (su frente baja hasta el piso)
#macro SHOW_LECTERN_W       90     // atril del locutor en el escenario (tapa donde termina el busto)
#macro SHOW_LECTERN_H       20     // tapa el final del busto (ancho como él) sin tapar la boca
#macro SHOW_CARD_SCALE      3      // el mapache en su tarjeta de competidor
#macro SHOW_CARD_SLIDE_FRAMES 20   // la tarjeta entra deslizándose
#macro SHOW_DIRECTOR_DEPTH  -10000 // el director de un show se crea con esta profundidad (no depende de las capas de la room)
#macro SHOW_REPLAY_X        57     // la repetición en la TV: un recuadro 16:9 que termina arriba de la placa del diálogo
#macro SHOW_REPLAY_Y        2
#macro SHOW_REPLAY_W        206
#macro SHOW_REPLAY_H        116    // 2 + 116 = 118 < SHOW_SAFE_BOTTOM
#macro SHOW_SUMMARY_TOPICS  2      // datos "de color" del bloque que comentan, además del goleador
#macro SHOW_FF_SPEED        8      // avance rápido (SKIP en el entretiempo): frames del show por frame del juego
#macro SHOW_FF_MUSIC_PITCH  1.6    // la música se acelera durante el avance rápido
#macro SHOW_FF_BAND_H       8      // alto de las bandas de ruido de la cinta
#macro SKIP_HAND_SPEED      0.12   // qué tan rápido sale/entra la manito con el cartel
#macro SKIP_HAND_TOP        0.12   // altura de la primera manito (fracción de la pantalla)
#macro SKIP_HAND_GAP        30     // separación vertical entre manitos del mismo lado (px del arte)
#macro SKIP_SHAKE_FRAMES    24     // con el cartel arriba, cada toque más lo agita esto
#macro SKIP_SHAKE_SPEED     40     // grados de "onda" por frame (qué tan rápido saluda)
#macro SKIP_WAVE_ANGLE      22     // grados que gira la mano con el cartel al saludar (de lado a lado)
#macro SKIP_ARM_X           2      // hombro del brazo (spr_player_arm) dentro de spr_skip_hand, lado izquierdo
#macro SKIP_ARM_Y           19     // altura de la muñeca (y del hombro) dentro de spr_skip_hand
#macro SKIP_GRIP_X          (SKIP_ARM_X + PLAYER_ARM_LENGTH)   // muñeca = donde la mano agarra el palo
#macro SHOW_COL_WALL_TOP    make_colour_rgb(46, 30, 70)
#macro SHOW_COL_WALL        make_colour_rgb(24, 18, 44)
#macro SHOW_COL_WALL_LINE   make_colour_rgb(58, 40, 86)
#macro SHOW_COL_DESK_TOP    make_colour_rgb(150, 150, 164)
#macro SHOW_COL_DESK        make_colour_rgb(52, 50, 64)
#macro SHOW_COL_DIM         make_colour_rgb(170, 170, 185)   // presentadores que no hablan, un poco más oscuros
#macro SUBTITLE_BG_ALPHA    0.7    // caja detrás de los subtítulos
#macro SUBTITLE_MAX_W_FRAC  0.55   // ancho máximo de un subtítulo (fracción del ancho de la pantalla)
// TV del lobby (obj_tv): pantalla dentro del sprite spr_tv (px respecto de su esquina de arriba a la izquierda)
#macro TV_SET_SCREEN_X   8
#macro TV_SET_SCREEN_Y   8
#macro TV_SET_SCREEN_W   96
#macro TV_SET_SCREEN_H   54

// =============================================================================
// PREMIACIÓN (Fase 8): pruebas del estadio, podio...
// =============================================================================
// --- Pruebas que muestran el puntaje (scr_score_trials). Medidas en px de la TV (320x180) ---
#macro TRIAL_FOCUS_FRAMES   30     // cada mapache: el reflector lo elige y se espera un momento...
#macro TRIAL_HOLD_FRAMES    40     // ...y al terminar de sumar, queda así antes de pasar al siguiente
#macro TRIAL_NOTHING_FRAMES 40     // si no sumó nada, un rato más de "silencio incómodo"
#macro TRIAL_RISE_MAX       96     // lo más que tarda un mapache en sumar todos sus puntos del bloque...
#macro TRIAL_POINT_MIN      14     // ...con cada punto entre esto...
#macro TRIAL_POINT_MAX      32     // ...y esto (frames por punto)
#macro TRIAL_TITLE_Y        20     // cartel con el nombre de la prueba (debajo del logo y del EN VIVO)
#macro TRIAL_GROUND_Y       (SHOW_SAFE_BOTTOM - 10)   // y 110: piso de las pruebas; debajo, 8 px para los nombres (J1..J8), todo arriba de la placa de Rocco
#macro TRIAL_TOP_Y          62     // lo más alto que llega la meta (deja lugar al cartel y al mapache arriba)
#macro TRIAL_LANE_MAX       44     // ancho máximo del carril de cada jugador
#macro TRIAL_CRATE_MIN      5      // torre: tamaño mínimo de una caja (con metas altas las cajas se achican)
#macro TRIAL_JUMP_H         12     // torre: salto del mapache al meter la caja nueva debajo
#macro TRIAL_CROWN_DY       36     // la corona del líder, sobre la cabeza (y el gorro) del mapache
#macro TRIAL_SHADOW_W       18     // sombra en el piso bajo cada mapache (profundidad)
#macro TRIAL_CHEER_POINT    0.6    // cuánto festeja el público con cada punto (1 = llegó a la meta)
#macro TRIAL_TRACK_X0       48     // carrera: largada (a la izquierda, el nombre y el mapache que empuja)...
#macro TRIAL_TRACK_X1       290    // ...y meta
#macro TRIAL_TRACK_Y0       72     // filas (carritos, escoba): lo más alto que llega la primera fila (arriba se ve el público)...
#macro TRIAL_ROW_MAX        14     // ...y separación máxima entre filas
#macro TRIAL_COL_TRACK      make_colour_rgb(58, 58, 70)   // asfalto del estacionamiento (carritos)
#macro TRIAL_COL_PAINT      make_colour_rgb(240, 200, 40) // pintura amarilla del estacionamiento
#macro TRIAL_COL_CONCRETE   make_colour_rgb(140, 140, 146) // baldosas del punto de reciclaje
#macro TRIAL_MARK_MIN_GAP   18     // escoba: separación mínima entre los números de distancia (px)
#macro TRIAL_TABLE_H        10     // pizza: alto de la mesa (tapa las piernas de los mapaches)
#macro TRIAL_BROOM_ARC      36     // escoba: altura del vuelo
#macro TRIAL_BIN_W          12     // contenedor: ancho del tubo
#macro TRIAL_BAG_ARC        14     // contenedor: cuánto sube la bolsa por encima del borde
#macro TRIAL_COL_TABLE      make_colour_rgb(120, 76, 44)   // madera de la mesa
#macro TRIAL_COL_CHEESE     make_colour_rgb(250, 200, 70)  // queso de la pizza y cerdas de la escoba
#macro TRIAL_COL_CRUST      make_colour_rgb(150, 96, 48)   // borde de la pizza y palo de la escoba
#macro TRIAL_COL_CHALK      make_colour_rgb(200, 200, 190) // línea de cal
#macro TRIAL_COL_BAG        make_colour_rgb(40, 80, 50)    // bolsa de basura
// --- Podio JUGABLE (rm_podium, scr_podium). Room de 320x180 (cámara cerca), tiles de 16 ---
// Los escalones (centro, ancho, alto) están en podium_step_x/w/top y COINCIDEN con los tiles de rm_podium.
#macro PODIUM_FLOOR_Y       160    // piso de la room (borde de arriba de los tiles del suelo)
#macro PODIUM_SLOT          16     // separación entre empatados en el mismo escalón
#macro PODIUM_TOP_DEPTH     3      // cara de arriba de los escalones: cuánto "se aleja" (profundidad)
#macro PODIUM_CAN_W         18     // bote de basura de los puestos 4.º-8.º...
#macro PODIUM_CAN_H         14     // ...de este alto: el mapache adentro asoma solo la cabeza
#macro PODIUM_POLE_W        4      // ancho del caño de los postes
#macro PODIUM_POLE_ABOVE    8      // cuánto sobresale el poste por arriba de la pancarta
#macro PODIUM_HINT_Y        0.85   // aviso "HOST: ENTER" (fracción de la pantalla): arriba del zócalo de noticias
#macro PODIUM_POLE_X        24     // postes de la pancarta (y bordes de la zona jugable: paredes en x 0-32 y 288-320)
#macro PODIUM_BANNER_Y      22     // pancarta con el nombre del campeón (debajo del logo TC15 y del EN VIVO de la TV)
#macro PODIUM_BANNER_H      38
#macro PODIUM_BANNER_SLICE  4      // la tela se dibuja en tiras de este ancho (para que flamee)
#macro PODIUM_BANNER_WAVE   2      // cuánto sube y baja la tela en el centro (px)
#macro PODIUM_PENNANT_W     8      // banderines bajo la pancarta
#macro PODIUM_SHADOW_PAD    6      // la sombra del podio sobresale esto a cada lado
#macro PODIUM_CHEER         0.6    // el público festeja todo el tiempo
#macro PODIUM_CONTINUE_FRAMES 90   // el host puede seguir pasado este tiempo (1,5 s)
#macro PODIUM_VOTE_FRAMES   180    // con todos votados, cuenta de 3 s (se puede cambiar el voto)
#macro PODIUM_CONFETTI_STREAM -6   // negativo = 1 papelito de cada color cada ~6 frames (suave)
#macro PODIUM_CONFETTI_DEPTH  -50  // el confeti cae por delante de todo
#macro PODIUM_ON_TV         true   // PRUEBA: el podio se ve "en la TV" (efecto CRT, logo, EN VIVO, zócalo); false = directo
#macro PODIUM_VOTE_TOP      0.72   // franja de la votación (fracción de la pantalla), debajo del periódico...
#macro PODIUM_VOTE_BOTTOM   0.90   // ...y arriba del zócalo de noticias
#macro PODIUM_VOTE_HEAD     0.055  // alto de las cabezas de mapache que muestran los votos (fracción de la pantalla)
#macro RACOON_HEAD_X        7      // recorte de la CABEZA dentro de spr_player_run (frame 0): x, y...
#macro RACOON_HEAD_Y        5
#macro RACOON_HEAD_W        17     // ...ancho y alto (de las orejas a la barbilla)
#macro RACOON_HEAD_H        14
// --- La Gaceta de Trash City (scr_gaceta). Medidas de la portada en sus propios px ---
#macro GACETA_W             400    // portada (se arma una vez como sprite y se escala en la interfaz)
#macro GACETA_H             280
#macro GACETA_LINE_BIG      18     // separación de renglones del titular...
#macro GACETA_LINE_SMALL    10     // ...y del texto chico
#macro GACETA_NOTE_GAP      8      // espacio entre notas (con un separador al medio)
#macro GACETA_FOOT_H        16     // pie de página (abajo de todo)
#macro GACETA_PHOTO_W       224    // ancho de la foto (alto: 16:9)
#macro GACETA_MAX_NOTES     3      // notas con estadísticas en la columna
#macro GACETA_FLASH_FRAMES  24     // destello de la cámara
#macro GACETA_SPIN_FRAMES   55     // el periódico entra girando
#macro GACETA_READ_FRAMES   150    // tiempo para leerlo antes de que aparezca la votación (2,5 s)
#macro GACETA_GUI_H         0.66   // alto del periódico en pantalla (fracción)...
#macro GACETA_GUI_Y         0.37   // ...y altura de su centro
#macro GACETA_COL_PAPER     make_colour_rgb(238, 231, 214)
#macro GACETA_COL_PAPER_DARK make_colour_rgb(216, 205, 182)
#macro GACETA_COL_INK       make_colour_rgb(32, 28, 24)
#macro GACETA_COL_FADED     make_colour_rgb(95, 85, 72)
#macro TROPHY_GRIP_Y        2      // trofeo: la mano lo toma un poco abajo del centro
#macro TROPHY_FLOOR_BOUNCE  0.3    // trofeo: rebota un poco al caer (es de lata)

// =============================================================================
// CÁMARA
// =============================================================================
// --- Vista base (todo valor de física y arte se piensa para esta escala; ADR-002) ---
#macro CAMERA_VIEW_W         320
#macro CAMERA_VIEW_H         180
#macro CAMERA_ASPECT         camera_aspect()   // el de la pantalla (16:9 en PC, más ancho en celular): el ancho sale de la altura
#macro CAMERA_ASPECT_BASE    (CAMERA_VIEW_W / CAMERA_VIEW_H)   // 16:9
#macro CAMERA_ASPECT_MAX     2.4     // celulares muy alargados: más que esto, franjas
#macro CAMERA_FIXED_ROOMS    [rm_lobby, rm_podium]   // rooms con cámara fija que encuadra la room entera

// --- Zoom y bordes (biblia 11.6) ---
#macro CAMERA_MIN_HEIGHT     60      // alto mínimo de la vista = zoom máximo (biblia: minSize)
#macro CAMERA_TOP_MARGIN     0      // px que la cámara puede mostrar sobre el techo de la room
#macro CAMERA_BORDER_MIN     60      // borde mínimo alrededor de los jugadores
#macro CAMERA_BORDER_MAX     90      // borde máximo (se alcanza con la vista ancha)
#macro CAMERA_BORDER_REF_W   740     // ancho de vista con el que el borde llega a su máximo

// --- Movimiento ---
#macro CAMERA_POS_LERP       0.05    // biblia: 0.05 para posición y tamaño
#macro CAMERA_ZOOM_LERP      0.05
#macro CAMERA_ZOOM_EASE      2.2     // zoom dirigido (scr_camera): >1 = empieza lento y acelera al final
#macro CAMERA_SNAP_DIST      0.5     // si el tamaño de la vista está a menos de esto del objetivo, se fija exacto
#macro CAMERA_HARD_MARGIN    24      // NO es de Duck Game: garantía extra para que nadie salga de la vista (bloque borrable en el Step de obj_camera_controller)
#macro ROOM_FALL_KILL_MARGIN 64      // px bajo el borde inferior de la room donde el jugador muere

// --- Resolución de dibujo interna (application surface) ---
// Múltiplo entero de la vista base 320x180: 1920x1080 = 6x, 1280x720 = 4x. Más alta = zoom más
// parejo, pero más trabajo para la GPU (en celulares conviene probar 1280x720).
// --- Ventana en PC (scr_window) ---
enum DISPLAY_MODE { WINDOW, BORDERLESS, FULLSCREEN }
// Margen para la barra de título y la barra de tareas al elegir el tamaño de la ventana:
#macro WINDOW_MARGIN_W 40
#macro WINDOW_MARGIN_H 100
#macro CAMERA_RENDER_W 1920
#macro CAMERA_RENDER_H 1080

// =============================================================================
// RED LAN (scr_net, ADR-007): el host simula, los clientes mandan input y dibujan
// =============================================================================
#macro NET_GAME_ID          "RACOON_RUMBLE"   // los anuncios de otros programas se ignoran
#macro NET_VERSION          15      // host y cliente con versiones distintas no se conectan
#macro NET_PORT_TCP         6510   // mensajes importantes (unirse, cambios de room, puntajes...)
#macro NET_PORT_UDP         6511   // input de los clientes y foto del mundo del host (UDP: lo último gana)
#macro NET_PORT_DISCOVERY   6512   // anuncios del host por broadcast (UDP) para encontrar la partida
#macro NET_MAX_CLIENTS      7      // equipos conectados al host (cada uno puede traer varios jugadores)
#macro NET_KEY_LOCALS       8      // device_index de un jugador remoto = socket * esto + su número local
#macro NET_BEACON_MS        1000   // cada cuánto el host se anuncia y cada lado avisa "sigo acá"
#macro NET_TIMEOUT_MS       6000   // sin noticias del otro lado en este tiempo = se cortó
#macro NET_HOST_EXPIRE_MS   3500   // una partida que deja de anunciarse sale de la lista
#macro NET_CONNECT_TIMEOUT_MS 4000
// --- Reconexión (un equipo que pierde el Wi-Fi o cierra el juego vuelve a SU lugar) ---
#macro NET_PASS_FILE        "red.ini"   // donde cada equipo guarda su "pase" (sirve aunque cierre el juego)
#macro NET_RECONNECT_MS     60000  // cliente: tras un corte, reintenta conectarse durante tanto tiempo
#macro NET_RECONNECT_EVERY_MS 2000 // y cada cuánto lo intenta
#macro NET_RECONNECT_DIM    0.6    // oscurecido de la pantalla mientras reconecta
#macro NET_REJOIN_WAIT_MS   15000  // host: si el equipo vuelve antes de que se note el corte, espera a soltar la
                                   // conexión vieja hasta esto; si no, lo une como jugador nuevo
#macro NET_BUFFER_SIZE      1024   // búfer de salida (crece solo si un mensaje es más grande)
#macro NET_SNAPSHOT_FRAMES  1      // el host manda la foto del mundo cada tantos frames (1 = 60 por segundo)
#macro NET_INTERP_FRAMES    3      // el cliente llega a la posición nueva en tantos frames: un poco más que el
                                   // intervalo entre fotos, así una foto atrasada por el Wi-Fi no hace saltar nada
#macro NET_TELEPORT_DIST    48     // si algo salta más que esto entre dos fotos, no se interpola (reapareció)

// --- Lista del menú (scr_ui_draw, ui_list) ---
#macro UI_LIST_ROW_FRAC     0.07   // alto de cada fila, en fracción del alto de la pantalla
#macro UI_LIST_ROW_MIN      30     // y como mínimo, en px (pantallas chicas: que se pueda tocar)
#macro UI_MOBILE_REF_H      360    // celular: la interfaz se agranda x1 cada tantos px de alto (1080 → x3)
#macro UI_STATUS_Y          0.26   // avisos "mando desconectado" / "se cortó la conexión": borde de abajo del primero (fracción del alto)
#macro UI_STATUS_STEP       0.05   // y separación entre avisos

// =============================================================================
// AJUSTES Y MENÚS (scr_settings, scr_text, scr_ui_menu; plan_menus.md, ADR-008)
// =============================================================================
#macro SETTINGS_FILE        "settings.json"   // en el área de guardado del juego (no en datafiles)
#macro SETTINGS_VERSION     1                 // subir si cambia el formato de forma incompatible
#macro SETTINGS_SAFE_MOBILE 0.04              // margen seguro por defecto en celular (fracción del lado corto)
#macro PROFILES_FILE        "profiles.json"   // perfiles de jugador (scr_profiles), en el área de guardado
#macro PROFILES_VERSION     1                 // versión del formato (una versión distinta igual se carga: ADR-009)
#macro PROFILE_MAX          8                 // perfiles por dispositivo
#macro PROFILE_NAME_MAX     12                // letras del nombre
#macro PROFILE_ID_MAX       1000000000        // ids más grandes = archivo editado: se descartan (los números grandes pierden precisión)
#macro PROFILE_START_HATS   ["gorra", "lana"] // gorros con los que empieza un perfil (IDs de scr_hats)
// --- Escala de la interfaz por milímetros (scr_ui_draw, ui_scale) ---
#macro UI_BODY_TARGET_MM    4.6    // celular: alto del texto de cuerpo en la pantalla, en mm (Xbox Accessibility Guidelines 101)
#macro UI_DPI_MIN           80     // DPI fuera de este rango = dato raro del sistema: se usa el respaldo por alto
#macro UI_DPI_MAX           800
// --- Motor de menús (scr_ui_menu) ---
#macro UI_MENU_TOP          0.30   // donde empiezan los botones (fracción del alto del rectángulo seguro)
#macro UI_MENU_W_PC         0.52   // ancho de la columna de botones en PC (fracción del ancho seguro)
#macro UI_MENU_CAN_LID      45     // tacho del menú (spr_menu_trashcan): px desde abajo hasta la tapa (ahí se para el mapache)
#macro UI_MENU_CAN_SCALE    0.66   // tacho del menú: su escala respecto de la del mapache
#macro UI_PLAQUE_X          0.03   // plaquita del perfil en PC: a la izquierda (fracción del ancho seguro)
#macro UI_PLAQUE_Y          0.30   // plaquita en PC: debajo de TC15 (fracción del alto seguro)
#macro UI_PLAQUE_Y_PHONE    0.36   // plaquita en el celular: a la izquierda, debajo del logo (sobre las placas LAN)
#macro UI_PLAQUE_W_PC       0.22   // plaquita en PC: ancho máximo (fracción del ancho seguro)
#macro PODIUM_REWARDS_W     0.6    // boleta del podio: ancho máximo (fracción de la GUI)
#macro PODIUM_REWARDS_H     0.35   // boleta del podio: alto máximo
#macro HOUSE_PICK_HOLD_FRAMES 2    // casa: frames sin input después de elegir perfil (Saltar no salta)
#macro PROFILE_NOTICE_MS    3000   // ficha: cuánto se ve "¡Ahora eres NOMBRE!"
#macro UI_PROFILE_NOTICE_Y  0.21   // ficha: dónde (fracción del alto de la GUI)
#macro UI_PROFILE_COL_X     0.62   // pantalla de Perfil: donde empieza la columna de botones (fracción del ancho seguro)
#macro UI_PROFILE_COL_X_TOUCH 0.50   // lo mismo en el celular: columna más ancha para que las pestañas se lean
#macro UI_PROFILE_TOP       0.24   // pantalla de Perfil: donde empiezan los botones y el contenido (fracción del alto seguro)
#macro UI_KEYBOARD_W        0.70   // teclado en pantalla: ancho (fracción del ancho seguro)
#macro UI_KEYBOARD_TOP      0.40   // teclado en pantalla: donde empiezan las teclas (fracción del alto seguro)
#macro KEYBOARD_STALE_MS    200    // teclado en pantalla: lo tecleado mientras no estaba arriba más de esto se descarta
#macro UI_KEYBOARD_NAME_Y   0.28   // teclado en pantalla: el nombre que se escribe (fracción del alto de la GUI)
#macro UI_MENU_W_PLATES     0.42   // ancho de la columna de placas (celular / táctil)
#macro UI_PLATES_TOP        0.26   // primera placa (fracción del alto seguro)
#macro UI_PLATES_BOTTOM     0.84   // y la última no pasa de aquí (arriba de las ayudas y del zócalo)
#macro UI_ROW_TEXT_MULT     1.8    // alto de un botón = alto del texto × esto...
#macro UI_ROW_TEXT_MULT_PHONE 1.8   // en el celular (las filas igual miden al menos UI_TOUCH_MIN_MM)
#macro UI_TOUCH_MIN_MM      8      // ...y con dedo, nunca menos de tantos mm (48 dp de Android ≈ 7,6 mm; antes 10 comía media pantalla)
#macro UI_ROW_GAP_MULT      0.25   // separación entre botones (fracción del alto del botón)
#macro UI_DEVICE_DECAY_MS   5000   // un dispositivo de menos prioridad toma las ayudas tras tanto tiempo sin uso del otro
#macro UI_BTN_TEXT          make_colour_rgb(230, 224, 255)   // texto de las opciones sin foco
// --- Pausa (scr_pause) ---
#macro PAUSE_HOST_CLOSE_FRAMES 10   // host que cierra la sala: frames entre avisar a los clientes y cerrar la red
#macro PAUSE_BARS_ALPHA        0.3  // barras de la carta de ajuste: transparentes (la partida se ve detrás)
#macro PAUSE_DIM_ALPHA         0.25 // oscurecido encima de las barras, para que se lea el texto
// --- Estilo TCTV de los menús (scr_ui_theme) ---
#macro UI_LOGO_SHADOW          make_colour_rgb(160, 40, 40)
#macro UI_TV_FRAME_BORDER      14     // borde del nine-slice de spr_menu_tv_frame (px del sprite)
#macro UI_TV_FRAME_REF_H       360    // el marco crece x1 cada tantos px de alto de pantalla
#macro UI_TV_DIM_ALPHA         0.55   // oscurecido de la tele en pantallas con mucho texto (unirse, cliente)
#macro UI_MENU_BEAM_ALPHA      0.12   // reflectores de Trash City
#macro UI_MENU_BEAM_COL        make_colour_rgb(255, 250, 200)
#macro UI_MENU_WINDOWS_FRAMES  150    // cada cuánto cambian las ventanas prendidas (frames)
#macro UI_MENU_RACCOON_EVERY   900    // cada cuánto cruza un mapache (frames)
#macro UI_MENU_RACCOON_SPEED   1.2    // px de la tele por frame
#macro UI_CREDITS_LINE_H       14     // separación de las líneas de los créditos (px de la tele)
#macro UI_CREDITS_SPEED        0.35   // velocidad a la que suben (px de la tele por frame)
#macro UI_CREDITS_AREA_Y       0.76   // botón "Volver" de los créditos (fracción del alto seguro)
#macro UI_HINT_Y               0.875  // ayudas de teclas del menú: arriba del zócalo de noticias de la tele
#macro UI_STATUS_LINE_Y        0.83   // aviso de red / "misma Wi-Fi" del menú
// Control remoto de la pausa (px de spr_pause_remote): panel de los botones y lugar de la mano.
#macro PAUSE_REMOTE_PANEL_X1     9
#macro PAUSE_REMOTE_PANEL_X2     54
#macro PAUSE_REMOTE_PANEL_Y1     26
#macro PAUSE_REMOTE_PANEL_BOTTOM 104
#macro PAUSE_REMOTE_PANEL_H      78   // BOTTOM - Y1
#macro PAUSE_REMOTE_LABEL_PAD    16   // aire a los costados de la etiqueta en el panel (px de la GUI)
#macro PAUSE_HAND_DX             8
#macro PAUSE_HAND_DY             104
#macro PAUSE_ARM_ROWS            3    // filas de abajo de spr_pause_hand que se estiran como antebrazo
#macro PAUSE_TILT_DEG            8    // inclinación del control (grados, antihorario)
#macro PAUSE_WOBBLE_KICK         2.5  // balanceo al mover el foco (grados)
#macro PAUSE_WOBBLE_SPRING       0.18 // resorte del balanceo
#macro PAUSE_WOBBLE_DAMP         0.78 // amortiguación del balanceo
#macro PAUSE_PRESS_PX            3    // cuánto se hunde al apretar (px del control)
#macro PAUSE_PRESS_DECAY         0.1  // y cuánto vuelve por frame
#macro UI_PLATE_EDGE           0.12   // placa elegida: borde naranja y corrimiento (fracción del alto del botón)
#macro UI_PLATE_TOUCH_ALPHA    0.5    // con táctil: placa oscura detrás de cada opción (dónde tocar)
#macro PAUSE_REMOTE_TOP        0.24   // el control remoto arranca a esta altura (fracción del alto): más abajo, en la mano
// --- Menú de la tele (OSD) de los submenús de la pausa (scr_ui_theme) ---
#macro UI_OSD_X1               0.08   // ancho del panel (fracción del ancho seguro)...
#macro UI_OSD_X2               0.50   // ...a la izquierda: el control remoto queda a la derecha
#macro UI_OSD_TOP              0.28   // primera fila (fracción del alto seguro)
#macro UI_OSD_OPEN_MS          140    // apertura tipo CRT
#macro UI_OSD_ALPHA            0.88
#macro UI_OSD_BG               make_colour_rgb(14, 22, 70)
#macro UI_OSD_BAR              make_colour_rgb(36, 70, 170)
#macro UI_OSD_EDGE             make_colour_rgb(130, 160, 255)
#macro UI_OSD_SEL              make_colour_rgb(0, 150, 110)
#macro UI_OSD_TEXT             make_colour_rgb(200, 212, 255)
// --- Placas del celular (scr_ui_widgets, ui_draw_plate) ---
#macro UI_PLATE_PRIMARY_MULT   1.3    // la placa principal (Jugar) es más alta
#macro UI_PLATE_BORDER         0.06   // borde (fracción del alto de la placa)
#macro UI_PLATE_SHADOW         0.10   // sombra sólida debajo = cuánto se hunde al apretar
#macro UI_PLATE_ICON           0.42   // alto del ícono (fracción del alto de la placa)
#macro UI_PLATE_FILL           make_colour_rgb(43, 35, 71)
#macro UI_PLATE_INK            make_colour_rgb(13, 9, 24)
enum UI_ICON { PLAY, HOST, JOIN, OPTIONS, CREDITS, QUIT, BACK, PROFILE, SHOP }   // cuadros de spr_ui_icons
// --- Lobby del menú principal en el celular (layout "lobby", scr_ui_menu) ---
#macro UI_LOBBY_TOP            0.14   // los íconos redondos arrancan aquí (debajo de "EN VIVO"), fracción del alto seguro
#macro UI_LOBBY_MARGIN         0.03   // margen a los bordes (fracción del ancho)
#macro UI_LOBBY_PLAY_W         0.33   // JUGAR: ancho (fracción del ancho)...
#macro UI_LOBBY_PLAY_H         2.2    // ...y alto (× el alto de fila)
#macro UI_LOBBY_BTN_W          0.28   // las otras placas: apiladas abajo a la izquierda...
#macro UI_LOBBY_BTN_H          1.3    // ...y más altas (× el alto de fila)
#macro UI_LOBBY_ICON           1.6    // diámetro de los botones redondos (× el alto de fila)
// --- Opciones (M5) ---
#macro UI_HOLD_FRAMES          60     // "Restaurar valores": mantener 1 s
#macro FX_FLASH_REDUCED        0.2    // con "Reducir destellos", los destellos de pantalla completa a esta opacidad
#macro UI_CAPTURE_MS           5000   // Controles: espera de "presioná una tecla" antes de cancelarse sola
// --- Editor de botones táctiles (M7, scr_touch) ---
#macro TOUCH_MIN_MM            10     // diámetro mínimo de un botón táctil (si el DPI es válido)
#macro TOUCH_EDIT_SIZE_MIN     0.75   // tamaño (× el de siempre)
#macro TOUCH_EDIT_SIZE_MAX     1.5
#macro TOUCH_EDIT_SIZE_STEP    0.125
#macro TOUCH_EDIT_ALPHA_MIN    0.2    // transparencia de los botones
#macro TOUCH_EDIT_ALPHA_MAX    0.9
#macro TOUCH_EDIT_ALPHA_STEP   0.1
#macro UI_LOBBY_LOGO_Y         0.16   // logo del lobby del celular, arriba a la izquierda (fracción del alto seguro)
#macro UI_LOBBY_MASCOT_X       0.47   // mapache del centro: x (fracción del ancho seguro)...
#macro UI_LOBBY_MASCOT_Y       0.84   // ...base del tacho...
#macro UI_LOBBY_MASCOT_H       0.30   // ...y alto del mapache (fracción del alto)
#macro UI_LOBBY_SAY_EVERY      300    // cada cuánto dice algo (frames)...
#macro UI_LOBBY_SAY_FRAMES     180    // ...y cuánto se ve el globo

// Lavado de cara de los menús (scr_ui_menu / scr_ui_draw)
#macro UI_PC_REF_H      450    // en PC la escala entera es alto/450: 1080p -> x2 (más grande y legible)
#macro UI_ROOM_TV_ON    1      // cada room arranca con la tele "prendiéndose" (screen_fade_draw)
#macro UI_PANEL_PAD     8      // margen del panel oscuro detrás de los botones (por la escala)
#macro UI_PANEL_ALPHA   0.72
#macro UI_CRUMBS_Y      0.065  // "OPCIONES  >" arriba del título
#macro UI_ENTER_MS      220    // entrada de cada botón
#macro UI_ENTER_STAGGER 45     // retraso entre botones
#macro UI_ENTER_DX      1.5    // cuánto se corre al entrar (en altos de botón)
#macro UI_SWITCH_MS     180    // estática al cambiar de pantalla
#macro UI_FOCUS_BOB     0.36   // velocidad del latido del foco (grados por ms)
#macro UI_MENU_BOTTOM_PC 0.80   // en PC los botones terminan aquí: abajo va la descripción de la opción
#macro UI_LOGO_MAX_W    0.60   // el título no pasa de este ancho de pantalla
#macro UI_DESC_Y        0.835  // descripción de la opción: abajo, sobre el zócalo de noticias
#macro UI_HINT_BOTTOM_Y 0.86   // ayuda de teclas: abajo a la izquierda, arriba del zócalo de noticias
#macro UI_HINT_X_MARGIN 0.03
#macro UI_ROUND_K       0.22   // esquinas de los botones: radio = alto x esto
#macro UI_PANEL_ROUND   6      // esquinas de los paneles (por la escala)
#macro UI_TV_SCREEN_R   12     // esquinas de la pantalla dentro del marco de la tele (px del sprite del marco)
#macro UI_TV_FRAME_COL  make_colour_rgb(52, 50, 56)   // color de spr_menu_tv_frame
#macro UI_HINT_LINE_Y   0.848  // ayuda en un renglón (la ficha): entre los paneles y el zócalo de noticias
#macro UI_BROWSE_TITLE_Y 0.15  // donde empieza el título de las pantallas (ui_menu_draw: ui_draw_logo)
#macro UI_TV_STRETCH_MIN 0.74
#macro UI_BACK_CORNER_Y  0.10   // celular: Volver arriba a la izquierda, debajo del logo TC15 (fracción del alto)
#macro UI_BACK_CORNER_PAD 6     // celular: separación del Volver con el borde de la pantalla de la tele (px x escala)
#macro UI_ROUND_LABEL_W 1.05   // nombre debajo de un botón redondo: ancho máximo respecto del diámetro
#macro UI_HOLD_REPEAT_DELAY 400   // mantener una letra o Borrar: espera antes de empezar a repetir (ms)
#macro UI_HOLD_REPEAT_MS    70    // ... y cada cuánto repite después (ms), como una tecla de verdad
#macro UI_KEYBOARD_TOP_NOPAD 0.08  // teclado sin mando (sin grilla de letras): la fila de botones baja esto (fracción del alto)
#macro UI_BACK_CORNER_W  2.6    // ...y su ancho, en altos del botón
#macro UI_PHONE_H_MM     68     // alto típico de un celular acostado (si el DPI que da el sistema no tiene sentido)
#macro UI_TOUCH_FIT_DP   40     // celular: lo menos que mide un botón cuando la lista no entra (48 dp si entra)
#macro UI_ROW_GAP_TIGHT  0.08   // ...y la separación entre filas en ese caso  // menú: si a la imagen 16:9 le sobra menos que esto del marco, se estira y lo llena
// Intro al abrir el juego (scr_boot_intro): cuarto oscuro, la cámara se acerca a la tele. En ms
#macro BOOT_INTRO_WAIT_FRAMES 10  // en negro unos cuadros antes de arrancar el reloj
#macro BOOT_INTRO_FADE     600    // sale de negro
#macro BOOT_INTRO_HOLD     1600   // el cuarto quieto, con estática en la tele, antes de acercarse
#macro BOOT_INTRO_ZOOM     2200   // lo que tarda la cámara en llegar a la pantalla
#macro BOOT_INTRO_CHANNEL  0.45   // en qué parte del acercamiento la tele cambia al menú
#macro BOOT_INTRO_BLINK_MS   500    // título: "PRESIONÁ START" parpadea (prendido/apagado, ms), como en los arcades
#macro BOOT_INTRO_BLINK_FAST 70     // ... y rápido después de apretar
#macro BOOT_INTRO_START_MS   700    // cuánto parpadea rápido antes de pasar al menú
#macro BOOT_INTRO_SWITCH_MS  350    // el cambio de canal del título al menú (estática que se va)
#macro BOOT_INTRO_TITLE_MIN_MS 300  // el título acepta START recién después de esto (ya terminó de aparecer)
#macro BOOT_INTRO_LOGO_Y     0.20   // título: arriba del logo (fracción del alto)
#macro BOOT_INTRO_PROMPT_Y   0.66   // título: el cartel que parpadea
#macro BOOT_INTRO_CREDIT_Y   0.80   // título: el crédito del canal
