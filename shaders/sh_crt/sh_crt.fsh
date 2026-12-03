// sh_crt: aspecto de televisor viejo para el canal TCTV (scr_tv). Un solo pase, barato también en
// celular. u_strength = 0 lo apaga (opción de accesibilidad / rendimiento a futuro).
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform vec2  u_res;        // tamaño de la imagen del canal (320x180)
uniform float u_time;       // segundos (para el parpadeo)
uniform float u_strength;   // 0..1: cuánto efecto
uniform float u_curve;      // 1 = tubo curvo; 0 = plano (menú: la imagen llena el marco justo)
uniform vec3  u_edge;       // color de lo que la curva deja afuera (negro; en el menú, el del marco)

void main()
{
    // Curvatura leve del tubo: se "abomba" hacia los bordes.
    // DECISIÓN: se muestrea HACIA AFUERA (factor >= 1): toda la imagen entra en la pantalla y solo las
    // esquinas de la pantalla quedan negras. (Dividir por 1 + k la agrandaba y cortaba los bordes.)
    vec2 c = v_vTexcoord * 2.0 - 1.0;
    c *= 1.0 + u_strength * u_curve * 0.06 * (c.yx * c.yx);
    vec2 uv = c * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        // Fuera de la pantalla curva. En el menú se pinta del color del marco: así las esquinas quedan
        // como el borde redondeado de una tele vieja (en negro se veían cuadraditos).
        gl_FragColor = vec4(u_edge, 1.0) * v_vColour;
        return;
    }

    // Aberración de color: rojo y azul apenas corridos a los costados (poca: corre las letras).
    float off = u_strength * 0.4 / u_res.x;
    vec3 col = vec3(texture2D(gm_BaseTexture, uv + vec2(off, 0.0)).r,
                    texture2D(gm_BaseTexture, uv).g,
                    texture2D(gm_BaseTexture, uv - vec2(off, 0.0)).b);

    // Líneas de barrido sobre los píxeles REALES de la pantalla (una oscura cada 3): siempre parejas,
    // se vea la TV chica o grande. (Por fila de la imagen original, al achicarla, hacían "muaré".)
    float scan = step(2.0, mod(gl_FragCoord.y, 3.0));
    col *= 1.0 - u_strength * 0.18 * scan;

    // Viñeta (bordes más oscuros) y parpadeo muy leve.
    col *= 1.0 - u_strength * 0.30 * dot(c, c);
    col *= 1.0 - u_strength * 0.025 * (0.5 + 0.5 * sin(u_time * 37.0));

    gl_FragColor = vec4(col, 1.0) * v_vColour;
}
