/// @file scr_tv_data
/// Textos del canal TCTV. Por ahora, las noticias del zócalo. (En la Parte 7.2, con los diálogos de
/// los presentadores, los textos pasan a un archivo de datos para poder editarlos sin tocar código.)
/// Solo caracteres de Latin-1 (las fuentes tienen 0-255): nada de comillas tipográficas.

/// @desc Llamar UNA vez (obj_game_manager, Create), antes de tv_init.
function tv_data_init() {
    global.tv_news = [
        "El alcalde promete reciclar sus promesas de campaña",
        "Récord: mapache abre un bote 'a prueba de mapaches' en 4 segundos",
        "Pronóstico: 80% de probabilidad de lluvia de cáscaras de banana",
        "El camión de la basura llegará 'cuando llegue', confirma la alcaldía",
        "Encuentran una pizza entera en el vertedero: los científicos no se lo explican",
        "Entradas para el XV Torneo: agotadas, igual que la paciencia de los vecinos",
        "Se busca tapa de basurero con valor sentimental. Recompensa: media dona",
        "Zarigüeyas exigen ser tomadas en serio. Nadie les cree: se hacen las muertas",
        "Ola de calor en Trash City: el olor alcanza niveles históricos"
    ];
}
