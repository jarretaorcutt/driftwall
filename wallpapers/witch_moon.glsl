// name: Halloween - Witch's Moon
// A witch on a broomstick crosses a giant moon above a crooked village.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.02 + 1.3; a *= 0.5; } return v; }
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float tri(vec2 p, vec2 a, vec2 b, vec2 c) {
    vec2 e0 = b - a, e1 = c - b, e2 = a - c;
    float s0 = e0.x * (p.y - a.y) - e0.y * (p.x - a.x);
    float s1 = e1.x * (p.y - b.y) - e1.y * (p.x - b.x);
    float s2 = e2.x * (p.y - c.y) - e2.y * (p.x - c.x);
    return (s0 >= 0.0 && s1 >= 0.0 && s2 >= 0.0) || (s0 <= 0.0 && s1 <= 0.0 && s2 <= 0.0) ? 1.0 : 0.0;
}

// Witch silhouette facing +x, roughly unit sized.
float witch(vec2 q, float t) {
    float s = 0.0;
    s = max(s, step(box(q - vec2(0.05, -0.05), vec2(0.9, 0.025)), 0.0));                         // broom handle
    s = max(s, tri(q, vec2(-0.75, -0.05), vec2(-1.25, 0.12 + 0.03 * sin(t * 6.0)), vec2(-1.25, -0.22))); // bristles
    s = max(s, tri(q, vec2(-0.45, -0.05), vec2(0.15, -0.05), vec2(-0.05, 0.45)));                // cloak
    s = max(s, tri(q, vec2(-0.5, 0.0), vec2(-0.1, 0.2), vec2(-0.85, 0.15 + 0.06 * sin(t * 5.0))));// cape flutter
    s = max(s, step(length(q - vec2(0.02, 0.52)), 0.11));                                         // head
    s = max(s, tri(q, vec2(0.08, 0.68), vec2(0.16, 0.58), vec2(0.05, 0.6)));                      // nose
    s = max(s, step(box(q - vec2(-0.02, 0.62), vec2(0.22, 0.02)), 0.0));                          // hat brim
    s = max(s, tri(q, vec2(-0.15, 0.62), vec2(0.12, 0.62), vec2(-0.25, 1.05)));                   // hat cone
    s = max(s, tri(q, vec2(0.05, 0.3), vec2(0.35, -0.02), vec2(0.4, 0.04)));                      // arm
    return s;
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime;

    vec3 col = mix(vec3(0.1, 0.18, 0.32), vec3(0.01, 0.02, 0.07), smoothstep(0.0, 1.0, uv.y));
    float sh = hash(floor(F / 3.0));
    col += step(0.996, sh) * (0.5 + 0.5 * sin(t * 2.0 + sh * 300.0)) * 0.8;

    vec2 mc = vec2(ar * 0.5, 0.55);
    float md = length(p - mc), mr = 0.3;
    col += vec3(0.9, 0.85, 0.6) * exp(-max(md - mr, 0.0) * 4.0) * 0.4;
    float craters = fbm((p - mc) * 7.0);
    col = mix(col, vec3(0.98, 0.94, 0.75) * (0.75 + 0.25 * craters), smoothstep(mr + 0.003, mr - 0.003, md));

    float cl = fbm(vec2(p.x * 1.4 - t * 0.025, p.y * 3.5 + 2.0));
    col = mix(col, vec3(0.08, 0.1, 0.18), smoothstep(0.52, 0.78, cl) * smoothstep(0.3, 0.55, uv.y) * 0.8);

    // the witch loops across every ~40 seconds, on a gentle arc through the moon
    float cycle = fract(t / 40.0);
    float wx = mix(-0.4, ar + 0.4, cycle);
    float wy = 0.55 + 0.12 * sin(cycle * 3.14159 * 2.0 + 0.5) + 0.01 * sin(t * 2.0);
    float tilt = 0.12 * cos(cycle * 6.28318) + 0.03 * sin(t * 2.0);
    vec2 wq = (p - vec2(wx, wy)) / 0.09;
    wq = mat2(cos(tilt), sin(tilt), -sin(tilt), cos(tilt)) * wq;
    col = mix(col, vec3(0.01, 0.01, 0.02), witch(wq, t));

    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        vec2 bp = vec2(mod(hash1(fi) * ar + t * (0.05 + 0.04 * hash1(fi * 3.0)), ar + 0.4) - 0.2, 0.5 + 0.4 * hash1(fi * 5.0));
        vec2 q = (p - bp) / (0.012 + 0.01 * hash1(fi * 7.0));
        float flap = sin(t * 12.0 + fi * 2.0);
        q.x = abs(q.x);
        float b = step(length(q * vec2(1.5, 1.0)), 0.25) + step(q.y, flap * 0.6 * q.x + 0.1) * step(0.1 - 0.5 * (1.0 - q.x) + 0.15 * abs(sin(q.x * 9.0)), q.y) * step(q.x, 1.0);
        col = mix(col, vec3(0.01), clamp(b, 0.0, 1.0));
    }

    // crooked village rooftops
    float ground = 0.1;
    float town = 0.0, lights = 0.0;
    float cell = 0.16;
    float id = floor(p.x / cell);
    float lx = p.x - id * cell;
    float h = hash1(id * 4.7);
    float hh = 0.07 + 0.09 * h;
    float lean = (h - 0.5) * 0.15;
    float px = lx - cell * 0.5 - (p.y - ground) * lean;
    float bw = cell * (0.3 + 0.12 * hash1(id * 2.1));
    town = step(abs(px), bw) * step(p.y, ground + hh);
    town = max(town, step(p.y, ground + hh + 0.06 - abs(px) * 0.9) * step(ground + hh - 0.01, p.y) * step(abs(px), bw + 0.02));
    town = max(town, step(abs(px - bw * 0.5), 0.008) * step(p.y, ground + hh + 0.06));
    vec2 wg = vec2(px / 0.03, (p.y - ground) / 0.035);
    vec2 wi = floor(wg);
    float lit = step(0.55, hash(wi + id * 13.0)) * step(abs(px), bw - 0.012) * step(0.3, wg.y) * step(wg.y, hh / 0.035 - 0.4);
    lights = lit * step(box(fract(wg) - 0.5, vec2(0.25, 0.3)), 0.0) * (0.75 + 0.25 * noise(vec2(t * 3.0, id + wi.x)));
    col = mix(col, vec3(0.015, 0.015, 0.03), max(town, step(p.y, ground)));
    col = mix(col, vec3(1.0, 0.75, 0.35), lights);

    col *= 1.0 - 0.3 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
