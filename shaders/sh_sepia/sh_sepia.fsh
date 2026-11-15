// sh_sepia: la foto del podio en La Gaceta de Trash City (scr_gaceta). Blanco y negro, virada a sepia,
// con grano fijo y bordes oscurecidos, como una foto de diario viejo. Siempre opaca (la imagen del juego
// puede traer alfa < 1).
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform vec2 u_res;   // tamaño de la foto en píxeles (para el grano)

void main()
{
    vec3 c = texture2D(gm_BaseTexture, v_vTexcoord).rgb;
    float g = dot(c, vec3(0.299, 0.587, 0.114));
    g = clamp((g - 0.5) * 1.15 + 0.52, 0.0, 1.0);          // un poco más de contraste
    vec3 sep = vec3(g * 1.07, g * 0.86, g * 0.62);           // viraje sepia
    vec2 px = floor(v_vTexcoord * u_res);
    float n = fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453);
    sep += (n - 0.5) * 0.10;                                  // grano
    vec2 d = v_vTexcoord - 0.5;
    sep *= 1.0 - dot(d, d) * 0.9;                             // viñeta
    gl_FragColor = vec4(clamp(sep, 0.0, 1.0), 1.0) * v_vColour;
}
