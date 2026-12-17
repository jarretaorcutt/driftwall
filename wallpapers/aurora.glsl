// name: Aurora
// Northern lights over a starry mountain range.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 1.7; a *= 0.5; } return v; }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime * 0.05;

    vec3 col = mix(vec3(0.02, 0.05, 0.1), vec3(0.005, 0.01, 0.04), uv.y);
    float sh = hash(floor(F / 3.0));
    col += step(0.996, sh) * (0.5 + 0.5 * sin(iTime * 2.0 + sh * 300.0)) * 0.7 * uv.y;

    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float x = p.x * 1.1 + fi * 1.7;
        float base = 0.5 + 0.07 * fi + 0.18 * (fbm(vec2(x * 0.7 + t * (1.0 + fi * 0.3), t * 0.5 + fi)) - 0.5);
        float d = uv.y - base;
        float curtain = exp(-max(d, 0.0) * 5.0) * smoothstep(-0.03, 0.05, d);
        float rays = 0.35 + 0.65 * fbm(vec2(x * 7.0, t * 4.0 + fi * 5.0));
        vec3 c = mix(vec3(0.1, 1.0, 0.55), vec3(0.6, 0.25, 1.0), clamp(d * 2.5 + fi * 0.15, 0.0, 1.0));
        col += c * curtain * rays * 0.5;
    }

    float m = 0.17 + 0.09 * fbm(vec2(p.x * 1.4, 3.0)) + 0.03 * noise(vec2(p.x * 9.0, 1.0));
    col = mix(col, vec3(0.005, 0.012, 0.02), smoothstep(m + 0.003, m - 0.003, uv.y));
    float m2 = 0.09 + 0.05 * fbm(vec2(p.x * 2.2, 7.0));
    col = mix(col, vec3(0.0, 0.004, 0.008), smoothstep(m2 + 0.003, m2 - 0.003, uv.y));
    O = vec4(col, 1.0);
}
