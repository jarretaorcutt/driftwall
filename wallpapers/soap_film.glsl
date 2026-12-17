// name: Soap Film
// Iridescent thin-film flow: neon streaks draining down a bubble wall. Moderate GPU cost.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }

// lime > green > cyan > blue > indigo crease > magenta > pink > orange edge
vec3 film(float t) {
    t = fract(t);
    vec3 c0 = vec3(0.62, 1.00, 0.10), c1 = vec3(0.05, 0.95, 0.55), c2 = vec3(0.05, 0.78, 0.95), c3 = vec3(0.10, 0.35, 0.95);
    vec3 c4 = vec3(0.12, 0.04, 0.38), c5 = vec3(0.95, 0.10, 0.85), c6 = vec3(1.00, 0.30, 0.65), c7 = vec3(1.00, 0.65, 0.25);
    if (t < 0.14) return mix(c0, c1, t / 0.14);
    if (t < 0.28) return mix(c1, c2, (t - 0.14) / 0.14);
    if (t < 0.44) return mix(c2, c3, (t - 0.28) / 0.16);
    if (t < 0.56) return mix(c3, c4, (t - 0.44) / 0.12);
    if (t < 0.64) return mix(c4, c5, smoothstep(0.0, 1.0, (t - 0.56) / 0.08));
    if (t < 0.82) return mix(c5, c6, (t - 0.64) / 0.18);
    if (t < 0.92) return mix(c6, c7, (t - 0.82) / 0.10);
    return mix(c7, c0, (t - 0.92) / 0.08);
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.y;
    uv.y = 1.0 - uv.y;
    float t = iTime * 0.6 + 20.0;

    vec2 p = uv + vec2(0.08 * sin(t * 0.11), 0.06 * cos(t * 0.09));

    // drainage streaks, stretched along y and creeping downward
    vec2 s = vec2(p.x * 5.5, p.y * 0.9 - t * 0.12);
    float streak = fbm(s + 1.5 * fbm(s * 0.7 + t * 0.05));

    // large flow warp
    vec2 w = vec2(fbm(p * 1.1 + vec2(0.0, t * 0.07)), fbm(p * 1.1 + vec2(5.2, 1.3 - t * 0.06)));
    vec2 q = p + (w - 0.5) * 1.4;

    // converging feather centres
    float sink = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 c = vec2(1.1 + 0.55 * fi + 0.12 * sin(t * 0.13 + fi * 2.0), 0.55 + 0.10 * sin(t * 0.1 + fi * 1.7));
        sink += 0.55 * exp(-length((q - c) * vec2(1.0, 0.55)) * 1.6);
    }

    float fine = fbm(vec2(q.x * 38.0, q.y * 1.6 - t * 0.25));
    float h = q.x * 0.50 + q.y * 0.05 + (streak - 0.5) * 0.30 + (fine - 0.5) * 0.05 + sink * 0.40;
    h -= t * 0.035;
    float v = h * 3.6;

    vec3 col = film(v);
    col *= mix(0.72, 1.0, smoothstep(0.0, 0.06, abs(fract(v) - 0.56)));


    vec2 n = F / iResolution.xy - 0.5;
    col *= 1.0 - dot(n, n) * 0.55;
    O = vec4(col, 1.0);
}
