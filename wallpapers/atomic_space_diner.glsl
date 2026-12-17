// name: Retro - Atomic Space Diner
// A 1950s chrome diner on an alien world. Saucers drift past a ringed planet.
// Rare event: a flying saucer lands beside the diner and drops off a visitor.

const vec3 INK = vec3(0.09, 0.07, 0.08);
const vec3 CREAM = vec3(0.96, 0.91, 0.78);
const vec3 ORANGE = vec3(0.94, 0.45, 0.13);
const vec3 RED = vec3(0.80, 0.18, 0.15);
const vec3 TEAL = vec3(0.27, 0.55, 0.52);
const vec3 MUSTARD = vec3(0.93, 0.72, 0.22);
const vec3 PURPLE = vec3(0.30, 0.18, 0.36);

float AA, LW, SC = 1.0;
vec2 FRAG;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }
float sdBox(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdRBox(vec2 p, vec2 b, float r) { return sdBox(p, b - r) - r; }
float sdSeg(vec2 p, vec2 a, vec2 b, float r) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - r; }
float sdEll(vec2 p, vec2 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-5); }
float sdTri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
    vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2, v0 = p - p0, v1 = p - p1, v2 = p - p2;
    vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
    vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
    vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
    float s = sign(e0.x * e2.y - e0.y * e2.x);
    vec2 d = min(min(vec2(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
}
float smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float halftone(float v) { vec2 q = rot(0.785) * FRAG / (iResolution.y / 140.0); float r = sqrt(clamp(v, 0.0, 1.0)) * 0.62; return smoothstep(r + 0.12, r - 0.12, length(fract(q) - 0.5)); }
float inside(float d) { return smoothstep(AA, -AA, d * SC); }
void fill(inout vec3 col, float d, vec3 c) { col = mix(col, INK, inside(d - LW / SC)); col = mix(col, c, inside(d)); }
void inkd(inout vec3 col, float d) { col = mix(col, INK, inside(d)); }
void dots(inout vec3 col, float d, vec3 c, float v) { col = mix(col, c, halftone(v) * inside(d)); }

// Stroke font, letter box 0.6 x 1.0. 0 E 1 A 2 T 3 S 4 R 5 I 6 Z 7 D 8 V 9 N
float letter(int c, vec2 p) {
    float d = 1e5;
    if (c == 0) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(sdSeg(p, vec2(0, 0.5), vec2(0.45, 0.5), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0))); }
    else if (c == 1) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0.3, 1), 0.0), sdSeg(p, vec2(0.3, 1), vec2(0.6, 0), 0.0)), sdSeg(p, vec2(0.12, 0.4), vec2(0.48, 0.4), 0.0)); }
    else if (c == 2) { d = min(sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0.3, 1), vec2(0.3, 0), 0.0)); }
    else if (c == 3) { d = min(min(sdSeg(p, vec2(0.6, 1), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0, 0.5), 0.0)), min(min(sdSeg(p, vec2(0, 0.5), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0.6, 0), 0.0)), sdSeg(p, vec2(0.6, 0), vec2(0, 0), 0.0))); }
    else if (c == 4) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(min(sdSeg(p, vec2(0.6, 1), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0, 0.5), 0.0)), sdSeg(p, vec2(0.2, 0.5), vec2(0.6, 0), 0.0))); }
    else if (c == 5) { d = min(sdSeg(p, vec2(0.3, 0), vec2(0.3, 1), 0.0), min(sdSeg(p, vec2(0.1, 0), vec2(0.5, 0), 0.0), sdSeg(p, vec2(0.1, 1), vec2(0.5, 1), 0.0))); }
    else if (c == 6) { d = min(sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0), min(sdSeg(p, vec2(0.6, 1), vec2(0, 0), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0))); }
    else if (c == 7) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.35, 1), 0.0)), min(min(sdSeg(p, vec2(0.35, 1), vec2(0.6, 0.7), 0.0), sdSeg(p, vec2(0.6, 0.7), vec2(0.6, 0.3), 0.0)), min(sdSeg(p, vec2(0.6, 0.3), vec2(0.35, 0), 0.0), sdSeg(p, vec2(0.35, 0), vec2(0, 0), 0.0)))); }
    else if (c == 8) { d = min(sdSeg(p, vec2(0, 1), vec2(0.3, 0), 0.0), sdSeg(p, vec2(0.3, 0), vec2(0.6, 1), 0.0)); }
    else if (c == 9) { d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0, 1), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 1), 0.0))); }
    return d;
}


void saucer(inout vec3 col, vec2 q, float t, float seed) {
    float dome = sdEll(q - vec2(0.0, 0.05), vec2(0.18, 0.15));
    dome = max(dome, -(q.y - 0.04));
    fill(col, dome, vec3(0.55, 0.85, 0.82));
    dots(col, dome, TEAL, clamp(q.x / 0.18 * 0.4 + 0.3, 0.0, 0.8));
    float disc = sdEll(q, vec2(0.45, 0.075));
    fill(col, disc, vec3(0.82, 0.82, 0.78));
    dots(col, disc, vec3(0.45, 0.47, 0.5), clamp(-q.y / 0.075 * 0.5 + 0.35, 0.0, 0.85));
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        vec2 lp = vec2(-0.33 + fi * 0.11, -0.01);
        float on = step(0.5, fract(fi / 3.0 - t * 2.0 + seed));
        vec3 lc = mix(vec3(0.5, 0.2, 0.15), mix(RED, MUSTARD, mod(fi, 2.0)), on);
        col = mix(col, lc, inside(length(q - lp) - 0.022));
    }
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 8.0);
    p += (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.003;

    vec3 col = mix(vec3(0.12, 0.36, 0.4), vec3(0.06, 0.06, 0.18), smoothstep(0.3, 1.0, p.y));
    col = mix(col, INK, halftone(smoothstep(0.5, 1.0, p.y) * 0.45) * 0.45);
    for (int i = 0; i < 22; i++) {
        float fi = float(i);
        vec2 q = p - vec2(hash1(fi * 1.3) * ar, 0.4 + 0.6 * hash1(fi * 2.7));
        float s = 0.011 * (0.6 + 0.4 * sin(t * (1.5 + hash1(fi)) + fi));
        col = mix(col, CREAM, inside(min(sdBox(q, vec2(s, s * 0.18)), sdBox(q, vec2(s * 0.18, s)))));
    }

    // ringed planet, drifting very slowly
    vec2 pc = vec2(ar * 0.22 + 0.04 * sin(t * 0.01), 0.72 + 0.02 * sin(t * 0.013));
    vec2 rq = rot(0.35) * (p - pc);
    float ringOuter = sdEll(rq, vec2(0.36, 0.07)), ringInner = sdEll(rq, vec2(0.26, 0.045));
    float ring = max(ringOuter, -ringInner);
    float planet = length(p - pc) - 0.17;
    fill(col, max(ring, -(rq.y)), MUSTARD);
    fill(col, planet, ORANGE);
    float bands = sin((rq.y + 0.02 * sin(rq.x * 20.0 + t * 0.2)) * 60.0);
    col = mix(col, RED, step(0.55, bands) * inside(planet));
    dots(col, planet, RED * 0.7, clamp(dot(p - pc, vec2(0.7, -0.7)) / 0.17 * 0.45 + 0.35, 0.0, 0.9));
    fill(col, max(ring, rq.y), MUSTARD);
    dots(col, max(ring, rq.y), ORANGE, 0.4);

    // small moon crossing the sky every few minutes
    vec2 m2 = vec2(mod(t * 0.006 + 0.65, 1.0) * (ar + 0.3) - 0.15, 0.88);
    float md = length(p - m2) - 0.05;
    fill(col, md, vec3(0.75, 0.6, 0.85));
    dots(col, md, PURPLE, clamp(dot(p - m2, vec2(0.7, -0.7)) / 0.05 * 0.45 + 0.35, 0.0, 0.9));

    // passing saucers
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float sp = 0.035 + 0.02 * fi;
        float x = mod(t * sp + fi * 0.6, 1.0) * (ar + 0.6) - 0.3;
        if (fi == 1.0) x = ar - x;
        vec2 sq = p - vec2(x, 0.55 + fi * 0.25 + 0.02 * sin(t * 1.5 + fi));
        SC = 0.17 - fi * 0.06;
        saucer(col, rot(0.08 * sin(t * 2.0 + fi)) * sq / SC, t, fi);
        SC = 1.0;
    }

    float mesa = p.y - (0.3 + 0.07 * smoothstep(0.02, 0.0, abs(fract(p.x * 1.3 + 0.2) - 0.5) - 0.18) + 0.015 * sin(p.x * 9.0));
    fill(col, mesa, vec3(0.16, 0.3, 0.33));
    float ground = p.y - (0.24 + 0.015 * sin(p.x * 5.0 + 1.0));
    fill(col, ground, vec3(0.45, 0.2, 0.35));
    dots(col, ground, PURPLE * 0.6, clamp((0.24 - p.y) * 3.0 + 0.2, 0.0, 0.8));
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        vec2 cp = vec2(hash1(fi * 4.1) * ar, 0.03 + 0.17 * hash1(fi * 6.3));
        float cr = sdEll(p - cp, vec2(0.05, 0.012) * (0.6 + hash1(fi)));
        fill(col, cr, vec3(0.3, 0.13, 0.25));
    }

    // UFO landing (rare event)
    float cyc = floor(t / 45.0), ph = fract(t / 45.0);
    float landing = step(0.45, hash1(cyc * 5.3));
    if (landing > 0.0 && ph > 0.2 && ph < 0.8) {
        float k = (ph - 0.2) / 0.6;
        float h = 1.0 - smoothstep(0.0, 0.3, k) + smoothstep(0.7, 1.0, k);
        vec2 up = vec2(ar * 0.86, 0.3 + h * 0.6);
        float beamOn = smoothstep(0.3, 0.35, k) * smoothstep(0.7, 0.65, k);
        float bd = sdTri(p, up, up + vec2(-0.09, -0.12), up + vec2(0.09, -0.12));
        col = mix(col, MUSTARD * 1.1, smoothstep(0.01, -0.01, bd) * beamOn * 0.55);
        vec2 al = p - vec2(ar * 0.86, 0.19);
        float alien = min(length(al - vec2(0.0, 0.045)) - 0.022, sdRBox(al - vec2(0.0, 0.012), vec2(0.014, 0.02), 0.01));
        alien = min(alien, sdSeg(al, vec2(-0.01, 0.065), vec2(-0.02, 0.085), 0.003));
        alien = min(alien, sdSeg(al, vec2(0.01, 0.065), vec2(0.02, 0.085), 0.003));
        if (beamOn > 0.5) {
            fill(col, alien, vec3(0.45, 0.85, 0.35));
            inkd(col, length(vec2(abs(al.x) - 0.009, al.y - 0.048)) - 0.005);
        }
        SC = 0.12;
        saucer(col, (p - up) / SC, t, 3.0);
        SC = 1.0;
    }

    // rocket car parked by the diner
    vec2 rc = vec2(ar * 0.2, 0.17);
    vec2 rq2 = p - rc;
    float rb = sdEll(rq2 - vec2(0.0, 0.04), vec2(0.16, 0.04));
    rb = min(rb, sdTri(rq2, vec2(-0.13, 0.05), vec2(-0.2, 0.13), vec2(-0.06, 0.06)));
    fill(col, rb, RED);
    dots(col, rb, RED * 0.6, clamp(-rq2.y / 0.04 * 0.3 + 0.35, 0.0, 0.85));
    fill(col, max(sdEll(rq2 - vec2(0.02, 0.07), vec2(0.06, 0.045)), -(rq2.y - 0.07)), vec3(0.6, 0.88, 0.85));
    fill(col, length(rq2 - vec2(-0.08, 0.0)) - 0.025, INK * 2.0);
    fill(col, length(rq2 - vec2(0.09, 0.0)) - 0.025, INK * 2.0);
    float flame = sdTri(rq2, vec2(-0.16, 0.03), vec2(-0.16, 0.06), vec2(-0.21 - 0.02 * sin(t * 20.0), 0.045));
    fill(col, flame, MUSTARD);

    // the diner
    vec2 dc = vec2(ar * 0.58, 0.3);
    vec2 dq = p - dc;
    float dinerD = sdRBox(dq, vec2(0.42, 0.12), 0.1);
    fill(col, dinerD, CREAM);
    col = mix(col, TEAL, inside(max(dinerD, dq.y + 0.04)));
    col = mix(col, RED, inside(max(dinerD, abs(dq.y + 0.035) - 0.012)));
    dots(col, dinerD, vec3(0.6, 0.62, 0.6), clamp(dq.x / 0.42 * 0.35 + 0.3, 0.0, 0.8));
    fill(col, sdRBox(dq - vec2(0.0, 0.13), vec2(0.36, 0.015), 0.01), vec3(0.75, 0.75, 0.72));

    // windows with customers, a waitress and a steaming coffee
    float waitX = 0.25 * sin(t * 0.25);
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        vec2 wc = vec2(-0.3 + fi * 0.13, 0.03);
        if (i == 2) continue;
        float w = sdRBox(dq - wc, vec2(0.05, 0.04), 0.012);
        fill(col, w, vec3(1.0, 0.82, 0.4));
        col = mix(col, vec3(1.0, 0.92, 0.6), inside(max(w, dq.y - wc.y - 0.0)) * 0.5);
        if (hash1(fi * 7.7) > 0.35) {
            vec2 hp = dq - wc - vec2(0.012 * sin(t * 0.7 + fi), -0.02);
            float pers = min(length(hp - vec2(0.0, 0.025)) - 0.016, sdRBox(hp, vec2(0.026, 0.02), 0.012));
            col = mix(col, vec3(0.35, 0.18, 0.3), inside(max(pers, w)));
        }
    }
    vec2 wq = dq - vec2(waitX, 0.0);
    float waitress = min(length(wq - vec2(0.0, 0.05)) - 0.014, sdTri(wq, vec2(-0.025, -0.04), vec2(0.025, -0.04), vec2(0.0, 0.04)));
    float winMask = 1e5;
    for (int i = 0; i < 5; i++) { float fi = float(i); if (i == 2) continue; winMask = min(winMask, sdRBox(dq - vec2(-0.3 + fi * 0.13, 0.03), vec2(0.05, 0.04), 0.012)); }
    col = mix(col, vec3(0.6, 0.15, 0.2), inside(max(waitress, winMask)) * 0.85);
    // door with porthole
    float door = sdRBox(dq - vec2(-0.04, -0.04), vec2(0.035, 0.075), 0.01);
    fill(col, door, RED);
    fill(col, length(dq - vec2(-0.04, -0.005)) - 0.018, vec3(1.0, 0.85, 0.45));
    // coffee cup in the far-right window with steam
    vec2 cq = dq - vec2(0.22, 0.0);
    fill(col, sdRBox(cq, vec2(0.012, 0.01), 0.003), CREAM);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float y = fract(t * 0.25 + fi / 3.0);
        vec2 sp = cq - vec2(0.006 * sin(y * 12.0 + fi * 2.0 + t), 0.015 + y * 0.05);
        col = mix(col, vec3(1.0, 0.97, 0.88), inside(length(sp) - 0.004 * (1.0 - y)) * (1.0 - y));
    }

    // rooftop atom sign + neon EATS
    vec2 ac = dc + vec2(-0.25, 0.25);
    fill(col, sdBox(p - vec2(ac.x, dc.y + 0.17), vec2(0.006, 0.05)), vec3(0.3, 0.3, 0.32));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 oq = rot(fi * 1.047 + t * 0.4) * (p - ac);
        float orbit = abs(sdEll(oq, vec2(0.07, 0.022))) - 0.0035;
        col = mix(col, mix(TEAL, vec3(0.6, 1.0, 0.95), 0.5 + 0.5 * sin(t * 3.0 + fi)), inside(orbit));
    }
    fill(col, length(p - ac) - 0.014, RED);
    vec2 sgc = dc + vec2(0.12, 0.22);
    fill(col, sdBox(p - vec2(sgc.x, dc.y + 0.16), vec2(0.006, 0.04)), vec3(0.3, 0.3, 0.32));
    float bd2 = sdRBox(p - sgc, vec2(0.13, 0.05), 0.02);
    fill(col, bd2, vec3(0.12, 0.1, 0.16));
    int word[4] = int[4](0, 1, 2, 3);
    float txt = 1e5;
    float lit = 0.0;
    float chase = floor(mod(t * 1.5, 6.0));
    for (int i = 0; i < 4; i++) {
        vec2 lp = (p - sgc - vec2(-0.1 + float(i) * 0.055, -0.03)) / 0.06;
        float d = letter(word[i], lp) * 0.06;
        float on = (chase >= 4.0) ? step(4.5, chase) : step(float(i), chase);
        on *= 0.8 + 0.2 * step(0.1, hash1(floor(t * 14.0) + float(i)));
        if (d < txt) { txt = d; lit = on; }
    }
    vec3 neon = mix(vec3(0.35, 0.15, 0.2), vec3(1.0, 0.4, 0.55), lit);
    col = mix(col, neon, smoothstep(0.006, 0.0035, txt));
    col += vec3(1.0, 0.3, 0.5) * exp(-txt * 120.0) * 0.4 * lit;

    // alien cacti
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 kp = p - vec2(ar * (0.05 + fi * 0.27 + 0.05 * hash1(fi)), 0.05 + 0.04 * hash1(fi * 2.0));
        float kh = 0.07 + 0.05 * hash1(fi * 3.0);
        float k = sdSeg(kp, vec2(0.0), vec2(0.0, kh), 0.012);
        k = min(k, sdSeg(kp, vec2(0.0, kh * 0.4), vec2(0.03, kh * 0.6), 0.008));
        k = min(k, sdSeg(kp, vec2(0.03, kh * 0.6), vec2(0.03, kh * 0.85), 0.008));
        fill(col, k, vec3(0.2, 0.55, 0.45));
        float bulb = length(kp - vec2(0.0, kh + 0.012)) - 0.012;
        col += vec3(1.0, 0.5, 0.8) * exp(-max(bulb, 0.0) * 60.0) * 0.4 * (0.6 + 0.4 * sin(t * 2.0 + fi * 2.0));
        fill(col, bulb, vec3(1.0, 0.6, 0.85));
    }

    col *= 0.92 + 0.08 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.035;
    col *= 1.0 - 0.25 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
