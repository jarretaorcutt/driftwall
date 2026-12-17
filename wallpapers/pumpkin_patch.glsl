// name: Halloween - Pumpkin Patch
// Flickering jack-o'-lanterns under a harvest moon, with rising embers.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }

// Jack-o'-lantern in local space (body radius ~1). rgb = colour, a = coverage.
vec4 pumpkin(vec2 q, float t, float seed) {
    float d = length(q * vec2(0.82, 1.05)) - 1.0;
    float inside = smoothstep(0.03, -0.03, d);
    vec2 sq = q - vec2(0.05, 0.98);
    float stem = step(abs(sq.x + sq.y * 0.35), 0.11) * step(-0.15, sq.y) * step(sq.y, 0.32);

    vec2 e = vec2(abs(q.x) - 0.38, q.y - 0.22);
    float eye = step(e.y, 0.22 - abs(e.x) * 1.3) * step(-0.12, e.y);
    float nose = step(q.y, 0.1 - abs(q.x) * 1.6) * step(-0.07, q.y);
    float my = q.y + 0.42 - 0.3 * q.x * q.x;
    float band = step(abs(q.x), 0.68) * step(-0.15, my) * step(my, 0.15 - abs(q.x) * 0.1);
    float toothLow = step(my, -0.03) * step(0.55, fract(q.x * 3.2 + 0.2));
    float toothHigh = step(0.06, my) * step(0.55, fract(q.x * 3.2 + 0.7));
    float mouth = band * (1.0 - toothLow) * (1.0 - toothHigh);
    float carve = max(max(eye, nose), mouth) * inside;

    float flick = 0.7 + 0.3 * noise(vec2(t * 9.0 + seed * 17.0, seed * 3.0));
    float ribs = 0.5 + 0.5 * cos(q.x * 5.5);
    vec3 body = vec3(0.92, 0.42, 0.04) * (0.45 + 0.55 * ribs) * (0.55 + 0.45 * smoothstep(-1.0, 0.8, q.y));
    body += vec3(1.0, 0.5, 0.1) * 0.25 * flick * exp(-length(q) * 1.6);
    vec3 c = mix(body, vec3(1.0, 0.82, 0.35) * flick * 1.5, carve);
    c = mix(c, vec3(0.2, 0.25, 0.08), stem * (1.0 - inside));
    return vec4(c, max(inside, stem));
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime;

    vec3 col = mix(vec3(0.45, 0.16, 0.2), vec3(0.06, 0.03, 0.14), smoothstep(0.1, 1.0, uv.y));
    float sh = hash(floor(F / 3.0));
    col += step(0.996, sh) * smoothstep(0.45, 1.0, uv.y) * (0.5 + 0.5 * sin(t * 2.0 + sh * 200.0)) * 0.7;

    vec2 mc = vec2(ar * 0.22, 0.62);
    float md = length(p - mc);
    col += vec3(1.0, 0.55, 0.2) * exp(-max(md - 0.13, 0.0) * 5.0) * 0.4;
    col = mix(col, vec3(1.0, 0.72, 0.38) * (0.85 + 0.15 * fbm(p * 14.0)), smoothstep(0.133, 0.127, md));

    float far = 0.3 + 0.04 * sin(p.x * 3.0 + 1.0) + 0.03 * fbm(vec2(p.x * 4.0, 1.0));
    col = mix(col, vec3(0.08, 0.04, 0.1), step(uv.y, far));
    float near = 0.2 + 0.03 * sin(p.x * 2.2 + 4.0);
    col = mix(col, vec3(0.04, 0.025, 0.05), step(uv.y, near));

    // pumpkins, back to front
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float x = (0.12 + 0.17 * fi + 0.04 * (hash1(fi * 3.3) - 0.5)) * ar;
        float s = mix(0.045, 0.1, hash1(fi * 7.1));
        float y = near - 0.04 - s * 0.55 + 0.01 * hash1(fi * 2.2);
        col += vec3(1.0, 0.45, 0.08) * 0.25 * exp(-length((p - vec2(x, y)) / vec2(2.5, 1.0)) / s * 0.35);
        vec4 pk = pumpkin((p - vec2(x, y)) / s, t, fi);
        col = mix(col, pk.rgb, pk.a);
    }

    // embers drifting upward
    for (int i = 0; i < 30; i++) {
        float fi = float(i);
        float life = fract(hash1(fi * 1.3) + t * (0.05 + 0.05 * hash1(fi * 4.7)));
        vec2 ep = vec2(hash1(fi * 2.9) * ar + 0.05 * sin(t * 0.8 + fi * 3.0), 0.12 + life * 0.8);
        float d = length(p - ep);
        col += vec3(1.0, 0.55, 0.15) * smoothstep(0.006, 0.0, d) * (1.0 - life) * 1.5;
        col += vec3(1.0, 0.4, 0.1) * exp(-d * 90.0) * (1.0 - life) * 0.25;
    }

    float fog = fbm(vec2(p.x * 2.5 - t * 0.04, p.y * 6.0));
    col = mix(col, vec3(0.35, 0.25, 0.4), smoothstep(0.25, 0.0, uv.y) * smoothstep(0.4, 0.8, fog) * 0.4);
    col *= 1.0 - 0.3 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
