// name: Halloween - Haunted Night
// Moonlit hill with a haunted house, bats, a graveyard and creeping fog.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.02 + vec2(1.7, 9.2); a *= 0.5; } return v; }
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }

float bat(vec2 p, float flap) {
    p.x = abs(p.x);
    float body = step(length(p * vec2(1.8, 1.0)), 0.13);
    float ears = step(p.y, 0.2 - p.x * 1.5) * step(0.08, p.y) * step(p.x, 0.09);
    float x = p.x;
    float yt = 0.06 + flap * 0.6 * x - 0.25 * x * x;
    float yb = yt - 0.32 * (1.0 - x) + 0.08 * abs(sin(x * 10.5)) - 0.02;
    float wing = step(x, 1.0) * step(p.y, yt) * step(yb, p.y) * step(0.05, x);
    return max(max(body, ears), wing);
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime;

    vec3 col = mix(vec3(0.35, 0.12, 0.25), vec3(0.03, 0.02, 0.08), smoothstep(0.0, 0.9, uv.y));
    col = mix(col, vec3(0.55, 0.2, 0.06), exp(-uv.y * 5.0) * 0.6);

    float sh = hash(floor(F / 3.0));
    col += step(0.997, sh) * smoothstep(0.3, 1.0, uv.y) * (0.5 + 0.5 * sin(t * 2.0 + sh * 300.0)) * 0.8;

    vec2 mc = vec2(ar * 0.72, 0.68);
    float md = length(p - mc), mr = 0.16;
    col += vec3(1.0, 0.75, 0.4) * exp(-max(md - mr, 0.0) * 6.0) * 0.45;
    col = mix(col, vec3(1.0, 0.92, 0.7) * (0.82 + 0.18 * fbm(p * 12.0)), smoothstep(mr + 0.003, mr - 0.003, md));

    float cl = fbm(vec2(p.x * 1.5 - t * 0.03, p.y * 4.0));
    col = mix(col, vec3(0.12, 0.08, 0.15), smoothstep(0.5, 0.75, cl) * smoothstep(0.35, 0.6, uv.y) * smoothstep(1.0, 0.75, uv.y) * 0.75);

    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float sp = 0.04 + 0.05 * hash1(fi * 3.1);
        float bx = mod(hash1(fi * 1.7) * ar * 1.3 + t * sp, ar + 0.6) - 0.3;
        float by = 0.45 + 0.4 * hash1(fi * 5.3) + 0.04 * sin(t * (1.0 + hash1(fi)) + fi * 2.0);
        float sz = 0.025 + 0.03 * hash1(fi * 7.7);
        float flap = sin(t * (10.0 + 4.0 * hash1(fi * 9.1)) + fi);
        vec2 q = (p - vec2(bx, by)) / sz;
        col = mix(col, vec3(0.02, 0.01, 0.03), bat(q, flap) * step(length(q), 1.5));
    }

    float hx = (p.x - 0.45) * 2.2;
    float hill = 0.16 + 0.12 * exp(-hx * hx) + 0.02 * noise(vec2(p.x * 6.0, 0.0));
    vec3 sil = vec3(0.015, 0.01, 0.025);
    vec2 hp = p - vec2(0.45, hill - 0.02);
    float house = step(box(hp - vec2(0.0, 0.09), vec2(0.11, 0.09)), 0.0);
    house = max(house, step(box(hp - vec2(-0.07, 0.2), vec2(0.03, 0.06)), 0.0));
    house = max(house, step(hp.y, 0.27 - abs(hp.x) * 0.9) * step(0.17, hp.y) * step(abs(hp.x), 0.13));
    house = max(house, step(hp.y, 0.36 - abs(hp.x + 0.07) * 3.0) * step(0.25, hp.y));

    vec2 wq = hp - vec2(0.0, 0.08);
    vec2 wc = vec2(floor(wq.x / 0.05 + 0.5), floor(wq.y / 0.06 + 0.5));
    vec2 wl = wq - wc * vec2(0.05, 0.06);
    float flick = 0.6 + 0.4 * noise(vec2(t * 6.0 + wc.x * 13.0, wc.y));
    float win = step(abs(wc.x), 1.5) * step(abs(wc.y), 0.5) * step(0.35, hash(wc + 3.0)) * step(box(wl, vec2(0.012, 0.016)), 0.0) * flick;
    win = max(win, step(length(hp - vec2(-0.07, 0.22)), 0.012) * (0.5 + 0.5 * sin(t * 3.0)));

    col = mix(col, sil, step(uv.y, hill));
    col = mix(col, sil, house);
    col = mix(col, vec3(1.0, 0.65, 0.2) * 1.2, win);
    col += vec3(1.0, 0.5, 0.1) * 0.08 * exp(-length(hp - vec2(0.0, 0.1)) * 8.0);

    float g2 = 0.08 + 0.015 * sin(p.x * 5.0);
    float stones = 0.0;
    for (int i = 0; i < 9; i++) {
        float fi = float(i);
        float sx = (fi + 0.5) / 9.0 * ar + (hash1(fi * 2.3) - 0.5) * 0.12;
        float sh2 = 0.05 + 0.04 * hash1(fi * 4.1), sw = 0.025 + 0.012 * hash1(fi * 6.7);
        vec2 s = p - vec2(sx, g2);
        float tilt = (hash1(fi * 8.8) - 0.5) * 0.3;
        s = mat2(cos(tilt), -sin(tilt), sin(tilt), cos(tilt)) * s;
        float stone;
        if (hash1(fi * 11.1) > 0.6) {
            stone = step(box(s - vec2(0.0, sh2 * 0.7), vec2(0.006, sh2 * 0.7)), 0.0);
            stone = max(stone, step(box(s - vec2(0.0, sh2), vec2(0.025, 0.006)), 0.0));
        } else {
            stone = step(box(s - vec2(0.0, sh2 * 0.5), vec2(sw, sh2 * 0.5)), 0.0);
            stone = max(stone, step(length((s - vec2(0.0, sh2)) / sw), 1.0));
        }
        stones = max(stones, stone);
    }
    col = mix(col, vec3(0.03, 0.02, 0.04), max(step(uv.y, g2), stones));

    float fog = fbm(vec2(p.x * 2.0 + t * 0.05, p.y * 5.0 - t * 0.02));
    col = mix(col, vec3(0.45, 0.4, 0.55), smoothstep(0.32, 0.0, uv.y) * smoothstep(0.35, 0.75, fog) * 0.55);

    col *= 1.0 - 0.35 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
