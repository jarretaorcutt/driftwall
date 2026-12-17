// name: Halloween - Eyes in the Dark
// Glowing eyes open, blink and follow your mouse cursor.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.y;
    float t = iTime;
    vec2 mouse = iMouse.xy / iResolution.y;

    vec3 col = vec3(0.02, 0.01, 0.03) + vec3(0.06, 0.02, 0.08) * fbm(uv * 2.0 + vec2(t * 0.03, 0.0));

    float cs = 0.22;
    vec2 g = uv / cs;
    vec2 id = floor(g);
    vec2 f = fract(g) - 0.5;
    float h = hash(id);
    if (h > 0.62) {
        float rate = 0.05 + 0.08 * hash(id + 5.0);
        float life = fract(t * rate + h * 10.0);
        float open = smoothstep(0.0, 0.15, life) * smoothstep(1.0, 0.8, life);
        open *=mix(1.0, 0.05, step(0.97, fract(t * (0.15 + h * 0.2) + h * 3.0)));
        vec3 glow = h > 0.87 ? vec3(1.0, 0.15, 0.08) : (h > 0.75 ? vec3(0.4, 1.0, 0.2) : vec3(1.0, 0.8, 0.15));
        vec2 centre = (id + 0.5) * cs;
        vec2 look = clamp((mouse - centre) * 2.0, -1.0, 1.0);
        float sz = 0.6 + 0.4 * hash(id + 9.0);
        for (int k = 0; k < 2; k++) {
            float side = k == 0 ? -1.0 : 1.0;
            vec2 q = (f - vec2(side * 0.19, 0.0)) / (0.16 * sz);
            float lid = 0.55 * (1.0 - q.x * q.x) * open;
            float eye = step(abs(q.x), 1.0) * smoothstep(lid, lid - 0.06, abs(q.y)) * step(0.01, lid);
            vec2 pq = q - look * vec2(0.45, 0.2);
            float pupil = step(length(pq / vec2(0.16, 0.48)), 1.0);
            col += glow * exp(-length(q) * 1.8) * 0.15 * open;
            col = mix(col, glow * (0.8 + 0.2 * sin(t * 3.0 + h * 50.0)), eye);
            col = mix(col, vec3(0.0), eye * pupil);
        }
    }
    col *= 1.0 - 0.4 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
