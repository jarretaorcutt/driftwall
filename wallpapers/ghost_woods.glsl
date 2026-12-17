// name: Halloween - Ghost Woods
// Sheet ghosts drifting through a misty forest.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }

float segment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// One row of bare trees: tapered, slightly bent trunks with a few angled branches.
float trees(vec2 p, float layer) {
    float cell = 0.2 + layer * 0.07;
    float id = floor(p.x / cell);
    float h = hash1(id * 7.3 + layer * 31.0);
    if (h < 0.25) return 0.0;
    vec2 q = vec2(p.x - (id + 0.5) * cell - (hash1(id * 3.1 + layer) - 0.5) * cell * 0.4, p.y);
    q.x -= 0.006 * sin(q.y * 6.0 + h * 6.0) + (h - 0.6) * 0.05 * q.y;
    float scale = 0.6 + layer * 0.25;
    float w = (0.004 + 0.006 * h) * scale * (1.6 - q.y * 0.9);
    float cover = smoothstep(w, w * 0.5, abs(q.x)) * step(q.y, 0.75 + 0.25 * h);
    for (int k = 0; k < 4; k++) {
        float fk = float(k);
        float side = mod(fk + floor(h * 10.0), 2.0) * 2.0 - 1.0;
        vec2 a = vec2(0.0, 0.32 + fk * 0.11 + 0.05 * h);
        vec2 b = a + vec2(side * (0.07 + 0.04 * hash1(id + fk)), 0.06 + 0.04 * hash1(id * 2.0 + fk)) * scale;
        float bw = w * 0.45 * (1.0 - fk * 0.15);
        cover = max(cover, smoothstep(bw, bw * 0.4, segment(q, a, b)));
    }
    return cover;
}

vec2 ghost(vec2 q, float t) {
    float head = step(length(q - vec2(0.0, 0.3)), 0.5);
    float bottom = -0.65 + 0.08 * sin(q.x * 13.0 + t * 5.0);
    float width = 0.5 + 0.08 * (0.3 - q.y);
    float body = step(abs(q.x), width) * step(bottom, q.y) * step(q.y, 0.3);
    float shape = max(head, body);
    vec2 e = vec2(abs(q.x) - 0.18, q.y - 0.36);
    float eyes = step(length(e / vec2(0.075, 0.12)), 1.0);
    float mouth = step(length((q - vec2(0.0, 0.08)) / vec2(0.07, 0.1)), 1.0);
    return vec2(shape, max(eyes, mouth) * shape);
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime;

    vec3 col = mix(vec3(0.16, 0.24, 0.26), vec3(0.02, 0.04, 0.07), smoothstep(0.0, 1.0, uv.y));
    vec2 mc = vec2(ar * 0.5, 0.78);
    col += vec3(0.6, 0.8, 0.85) * exp(-length(p - mc) * 3.0) * 0.35;
    col = mix(col, vec3(0.85, 0.95, 0.95), smoothstep(0.082, 0.078, length(p - mc)));

    for (int l = 0; l < 3; l++) {
        float fl = float(l);
        float tr = trees(p + vec2(fl * 1.37 + t * 0.003 * (fl + 1.0), 0.0), fl);
        vec3 tc = mix(vec3(0.1, 0.15, 0.17), vec3(0.01, 0.015, 0.02), fl / 2.0);
        col = mix(col, tc, tr);
        float mist = fbm(vec2(p.x * 2.0 + t * (0.02 + fl * 0.015), p.y * 3.0 + fl * 4.0));
        col = mix(col, vec3(0.45, 0.6, 0.62), smoothstep(0.45, 0.85, mist) * (0.35 - fl * 0.08) * smoothstep(0.9, 0.1, uv.y));

        if (l == 1) {
            for (int i = 0; i < 5; i++) {
                float fi = float(i);
                float sp = 0.03 + 0.03 * hash1(fi * 4.4);
                float gx = mod(hash1(fi * 2.7) * (ar + 0.6) + t * sp * (hash1(fi) > 0.5 ? 1.0 : -1.0), ar + 0.6) - 0.3;
                float gy = 0.25 + 0.45 * hash1(fi * 6.1) + 0.035 * sin(t * (0.8 + hash1(fi * 8.0)) + fi * 2.0);
                float sz = 0.06 + 0.05 * hash1(fi * 9.9);
                vec2 q = (p - vec2(gx, gy)) / sz;
                vec2 g = ghost(q, t + fi);
                float a = (0.55 + 0.25 * sin(t * 0.7 + fi * 3.0));
                col += vec3(0.5, 0.9, 0.9) * exp(-length(q) * 1.4) * 0.12;
                col = mix(col, vec3(0.85, 0.97, 1.0), g.x * a);
                col = mix(col, vec3(0.02, 0.04, 0.06), g.y * a);
            }
        }
    }

    float ground = 0.07 + 0.015 * sin(p.x * 4.0);
    col = mix(col, vec3(0.01, 0.015, 0.02), step(uv.y, ground));
    float fog = fbm(vec2(p.x * 3.0 - t * 0.05, p.y * 8.0));
    col = mix(col, vec3(0.5, 0.65, 0.66), smoothstep(0.22, 0.0, uv.y) * smoothstep(0.3, 0.8, fog) * 0.6);
    col *= 1.0 - 0.35 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
