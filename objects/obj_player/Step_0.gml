if (net_is_client()) exit;   // LAN: en el cliente es una marioneta (no simula; scr_net_sync)
// --- obj_player → Step Event ---

if (state == PLAYER_STATE.DEAD) { dead_frames++; exit; }
// Durante un show (zoom a la TV o pantalla completa) nadie se mueve: los botones votan el SKIP. Igual
// votando en el podio (Revancha / Volver a la casa).
if (instance_exists(obj_show_director) || lobby_show_running() || podium_locked()) exit;
if (variable_struct_exists(global.match, "state") && global.match.state == MATCH_STATE.COUNTDOWN) exit;

if (ragdoll_cooldown > 0) ragdoll_cooldown--;

var _in = get_player_input(player_index);
if (player_input_blocked(player_index)) _in = input_empty();   // eligiendo perfil en la casa (scr_lobby_profiles)
if (state == PLAYER_STATE.RAGDOLL) {
    // El cuerpo lo mueve la física del cadáver; aquí solo se arrastra o se levanta.
    player_ragdoll_update(_in);
    exit;
}
if (using != noone) {
    // Usando algo: los controles manejan su menú y el cuerpo se queda quieto (la gravedad sigue).
    interact_handle_input(using, _in);
    _in = input_empty();
    if (state == PLAYER_STATE.SEATED) {
        // Sentado: pegado al asiento, sin físicas. (interact_handle_input pudo levantarlo.)
        player_seat_update();
        player_update_animation();
        exit;
    }
}
if (_in.ragdoll_pressed && player_ragdoll_can_enter()) {
    player_ragdoll_enter();
    exit;
}
player_update_item(_in);
aim_up = _in.up_held;
player_update_arm_raise();   
player_try_fire(_in);
if (ammo_pips_timer > 0) ammo_pips_timer--;

var _b0   = bbox_bottom;   // antes de moverse: para pisar cabezas (botas)
var _fall = vsp;
player_update_movement(_in);
player_try_stomp(_b0, _fall);
if (player_check_spikes()) exit;
player_update_state(id);
player_update_animation();
player_update_held_position();
if (DEBUG_TOOLS) player_debug_tune_shoulder();   // TEMPORAL
if (DEBUG_TOOLS) corpse_debug_tune_joint();      // TEMPORAL

if (y > room_height + ROOM_FALL_KILL_MARGIN) {
    player_die();
}


