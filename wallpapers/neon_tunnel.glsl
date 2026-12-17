// name: Neon Tunnel
// Endless rainbow grid tunnel.

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = (F - 0.5 * iResolution.xy) / iResolution.y;
    float a = atan(uv.y, uv.x);
    float r = length(uv);
    float z = 0.3 / r + iTime * 0.6;
    vec2 g = vec2(a / 6.2831853 * 10.0 + iTime * 0.03, z * 2.0);
    vec2 gf = abs(fract(g) - 0.5);
    vec2 w = fwidth(g);
    float lines = max(smoothstep(0.5 - w.x * 1.5, 0.5, gf.x), smoothstep(0.5 - w.y * 1.5, 0.5, gf.y));
    vec3 hue = 0.5 + 0.5 * cos(6.2831 * (z * 0.05 + vec3(0.0, 0.33, 0.67)));
    float fog = smoothstep(0.0, 0.35, r);
    O = vec4(hue * lines * fog * 1.4 + hue * 0.07 * fog, 1.0);
}
