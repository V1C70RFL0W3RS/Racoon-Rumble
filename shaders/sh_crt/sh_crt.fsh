// sh_crt: aspecto de televisor viejo para el canal TCTV (scr_tv). Un solo pase, barato también en
// celular. u_strength = 0 lo apaga (opción de accesibilidad / rendimiento a futuro).
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform vec2  u_res;        // tamaño de la imagen del canal (320x180)
uniform float u_time;       // segundos (para el parpadeo)
uniform float u_strength;   // 0..1: cuánto efecto

void main()
{
    // Curvatura leve del tubo: se "abomba" hacia los bordes.
    vec2 c = v_vTexcoord * 2.0 - 1.0;
    c *= 1.0 + u_strength * 0.06 * (c.yx * c.yx);
    vec2 uv = c * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0) * v_vColour;   // fuera de la pantalla curva
        return;
    }

    // Aberración de color: rojo y azul un poco corridos a los costados.
    float off = u_strength * 0.75 / u_res.x;
    vec3 col = vec3(texture2D(gm_BaseTexture, uv + vec2(off, 0.0)).r,
                    texture2D(gm_BaseTexture, uv).g,
                    texture2D(gm_BaseTexture, uv - vec2(off, 0.0)).b);

    // Líneas de barrido: una por fila de la imagen original.
    float scan = 0.5 + 0.5 * sin(uv.y * u_res.y * 6.2831853);
    col *= mix(1.0, 0.78 + 0.22 * scan, u_strength);

    // Viñeta (bordes más oscuros) y parpadeo muy leve.
    col *= 1.0 - u_strength * 0.30 * dot(c, c);
    col *= 1.0 - u_strength * 0.025 * (0.5 + 0.5 * sin(u_time * 37.0));

    gl_FragColor = vec4(col, 1.0) * v_vColour;
}
