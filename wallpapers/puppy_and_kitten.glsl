// name: Halloween - Puppy & Kitten
// A gray pitbull puppy and a black kitten in a witch hat in a moonlit pumpkin patch,
// with a friendly ghost, bats and fireflies.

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


const vec3 PUP = vec3(0.47, 0.5, 0.6);
const vec3 PUPD = vec3(0.34, 0.36, 0.45);
const vec3 WHITE = vec3(0.98, 0.97, 0.95);
const vec3 PINK = vec3(0.97, 0.55, 0.65);
const vec3 CAT = vec3(0.13, 0.11, 0.17);

// Extra letters: 10 P 11 U 12 M 13 K 14 G
float letter2(int c, vec2 p) {
    if (c < 10) return letter(c, p);
    float d = 1e5;
    if (c == 10) d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(sdSeg(p, vec2(0.6, 1), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0, 0.5), 0.0)));
    else if (c == 11) d = min(sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0), min(sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 1), 0.0)));
    else if (c == 12) d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.3, 0.5), 0.0)), min(sdSeg(p, vec2(0.3, 0.5), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0.6, 1), vec2(0.6, 0), 0.0)));
    else if (c == 13) d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0.6, 1), vec2(0, 0.45), 0.0), sdSeg(p, vec2(0.2, 0.6), vec2(0.6, 0), 0.0)));
    else if (c == 14) d = min(min(sdSeg(p, vec2(0.6, 1), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0)), min(min(sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 0.45), 0.0)), sdSeg(p, vec2(0.6, 0.45), vec2(0.3, 0.45), 0.0)));
    return d;
}

void sign(inout vec3 col, vec2 q, int w[7], int n) {
    fill(col, sdBox(q - vec2(0.0, -0.06), vec2(0.008, 0.07)), vec3(0.45, 0.28, 0.17));
    float board = sdRBox(q, vec2(0.025 + float(n) * 0.0145, 0.03), 0.008);
    fill(col, board, vec3(0.72, 0.5, 0.3));
    float txt = 1e5;
    float x0 = -float(n) * 0.0145 + 0.003;
    for (int i = 0; i < 7; i++) {
        if (i >= n) break;
        txt = min(txt, letter2(w[i], (q - vec2(x0 + float(i) * 0.029, -0.0125)) / 0.025) * 0.025);
    }
    col = mix(col, INK, smoothstep(0.0035, 0.002, txt));
}

void jack(inout vec3 col, vec2 p, float t, float seed) {
    float d = sdEll(p, vec2(0.14, 0.105));
    d = smin(d, sdEll(p - vec2(-0.07, 0.0), vec2(0.09, 0.1)), 0.02);
    d = smin(d, sdEll(p - vec2(0.07, 0.0), vec2(0.09, 0.1)), 0.02);
    float flick = 0.75 + 0.25 * noise(vec2(t * 8.0 + seed * 7.0, seed));
    col += ORANGE * 0.4 * flick * exp(-max(d, 0.0) * 20.0) * step(0.0, d);
    fill(col, sdSeg(p, vec2(0.0, 0.08), vec2(0.02, 0.14), 0.016), vec3(0.4, 0.55, 0.25));
    fill(col, d, vec3(0.97, 0.52, 0.16));
    col = mix(col, vec3(1.0, 0.7, 0.35), inside(sdEll(p - vec2(-0.06, 0.05), vec2(0.035, 0.02))) * 0.6);
    float rib = abs(abs(p.x) - 0.06 * (1.0 - p.y * p.y / 0.014)) - 0.003;
    col = mix(col, vec3(0.8, 0.35, 0.1), inside(max(rib, d + 0.015)));
    vec3 glow = mix(MUSTARD, vec3(1.0, 0.95, 0.7), flick);
    vec2 e = vec2(abs(p.x) - 0.05, p.y - 0.025);
    float eyes = sdTri(e, vec2(-0.025, -0.012), vec2(0.025, -0.012), vec2(0.0, 0.028)) - 0.006;
    float smile = max(sdEll(p - vec2(0.0, -0.03), vec2(0.07, 0.04)), -sdEll(p - vec2(0.0, -0.008), vec2(0.08, 0.035)));
    fill(col, min(eyes, smile), glow);
}

void puppy(inout vec3 col, vec2 q, float t) {
    float wag = sin(t * (9.0 + 6.0 * step(0.8, fract(t / 20.0))));
    fill(col, sdSeg(q, vec2(0.2, 0.12), vec2(0.42, 0.2 + 0.08 * wag), 0.035), PUP);
    float body = sdEll(q - vec2(0.0, 0.27), vec2(0.27, 0.27));
    body = smin(body, sdEll(q - vec2(0.0, 0.45), vec2(0.2, 0.22)), 0.05);
    body = min(body, sdEll(q - vec2(-0.21, 0.12), vec2(0.12, 0.1)));
    body = min(body, sdEll(q - vec2(0.21, 0.12), vec2(0.12, 0.1)));
    fill(col, body, PUP);
    col = mix(col, WHITE, inside(max(sdEll(q - vec2(0.0, 0.36), vec2(0.11, 0.2)), body)));
    for (int i = 0; i < 2; i++) {
        float s = float(i) * 2.0 - 1.0;
        float leg = sdRBox(q - vec2(s * 0.09, 0.14), vec2(0.055, 0.15), 0.04);
        fill(col, leg, PUP);
        col = mix(col, WHITE, inside(max(leg, q.y - 0.12)));
        fill(col, sdEll(q - vec2(s * 0.09, 0.025), vec2(0.075, 0.045)), WHITE);
        inkd(col, sdSeg(q, vec2(s * 0.09 - 0.02, 0.0), vec2(s * 0.09 - 0.02, 0.03), 0.003));
        inkd(col, sdSeg(q, vec2(s * 0.09 + 0.02, 0.0), vec2(s * 0.09 + 0.02, 0.03), 0.003));
    }
    fill(col, sdTri(q, vec2(-0.13, 0.6), vec2(0.13, 0.6), vec2(0.0, 0.46)) - 0.01, ORANGE);
    fill(col, sdRBox(q - vec2(0.0, 0.62), vec2(0.15, 0.028), 0.02), vec3(0.58, 0.32, 0.78));
    vec2 tagp = q - vec2(0.0, 0.585);
    tagp = rot(0.25 * sin(t * 3.0)) * tagp;
    fill(col, length(tagp - vec2(0.0, -0.03)) - 0.022, MUSTARD);

    vec2 hq = q - vec2(0.0, 0.8);
    hq = rot(0.12 * sin(t * 0.6) + 0.15 * step(0.85, fract(t / 20.0 + 0.1))) * hq;
    float flop = 0.06 * sin(t * 0.6);
    float earL = sdEll(rot(0.7 + flop) * (hq - vec2(-0.2, 0.1)), vec2(0.1, 0.055));
    float earR = sdEll(rot(-0.7 + flop) * (hq - vec2(0.2, 0.1)), vec2(0.1, 0.055));
    float head = sdEll(hq, vec2(0.23, 0.18));
    head = smin(head, sdEll(hq - vec2(-0.12, -0.06), vec2(0.13, 0.11)), 0.04);
    head = smin(head, sdEll(hq - vec2(0.12, -0.06), vec2(0.13, 0.11)), 0.04);
    // White face with a single gray patch over her left eye that
    // sweeps up over that side of her head (viewer's right).
    fill(col, head, WHITE);
    float pa = atan(hq.y - 0.06, hq.x - 0.11);
    float spot = smin(sdEll(hq - vec2(0.095, 0.035), vec2(0.095, 0.1)), sdEll(hq - vec2(0.11, 0.15), vec2(0.12, 0.07)), 0.05);
    spot = smin(spot, sdEll(hq - vec2(0.19, 0.03), vec2(0.07, 0.12)), 0.04);
    spot += 0.006 * sin(pa * 5.0 + 1.0);
    float muzzle = sdEll(hq - vec2(0.0, -0.085), vec2(0.13, 0.085));
    spot = max(spot, -(sdEll(hq - vec2(0.0, -0.1), vec2(0.115, 0.075))));
    col = mix(col, PUP, inside(max(spot, head)));
    fill(col, earL, PUPD);
    fill(col, earR, PUPD);
    col = mix(col, PINK, inside(sdEll(vec2(abs(hq.x) - 0.15, hq.y + 0.07), vec2(0.035, 0.02))) * 0.45);
    float pant = 0.5 + 0.5 * sin(t * 6.0);
    float tongue = sdEll(hq - vec2(0.0, -0.15 - 0.012 * pant), vec2(0.032, 0.04));
    fill(col, max(tongue, -(hq.y + 0.12)), PINK);
    inkd(col, max(abs(length(vec2(abs(hq.x) - 0.025, hq.y + 0.095)) - 0.025) - 0.004, hq.y + 0.095));
    fill(col, sdEll(hq - vec2(0.0, -0.04), vec2(0.047, 0.032)), vec3(0.32, 0.28, 0.32));
    col = mix(col, WHITE, inside(length(hq - vec2(-0.015, -0.03)) - 0.009) * 0.8);
    float blink = mix(1.0, 0.1, step(0.96, fract(t * 0.21)));
    vec2 e = vec2(abs(hq.x) - 0.085, hq.y - 0.035);
    inkd(col, sdEll(e, vec2(0.033, 0.04 * blink)));
    if (blink > 0.5) col = mix(col, WHITE, inside(length(e - vec2(-0.01, 0.014)) - 0.01));
}

void kitten(inout vec3 col, vec2 q, float t) {
    float sw = sin(t * 1.3);
    vec2 a = vec2(0.17, 0.05);
    float tail = 1e5;
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        float ang = 0.1 + fi * (0.32 + 0.2 * sw);
        vec2 b = a + 0.07 * vec2(cos(ang), sin(ang));
        tail = min(tail, sdSeg(q, a, b, 0.035 - fi * 0.002));
        a = b;
    }
    fill(col, tail, CAT);
    float body = sdEll(q - vec2(0.0, 0.26), vec2(0.21, 0.26));
    body = min(body, sdEll(q - vec2(-0.08, 0.03), vec2(0.07, 0.045)));
    body = min(body, sdEll(q - vec2(0.08, 0.03), vec2(0.07, 0.045)));
    fill(col, body, CAT);
    vec2 hq = q - vec2(0.0, 0.62);
    hq = rot(0.05 * sin(t * 0.5)) * hq;
    float head = sdEll(hq, vec2(0.2, 0.165));
    vec2 eq = vec2(abs(hq.x), hq.y);
    float ear = sdTri(eq, vec2(0.06, 0.12), vec2(0.2, 0.26), vec2(0.19, 0.05)) - 0.01;
    fill(col, min(head, ear), CAT);
    col = mix(col, PINK * 0.8, inside(sdTri(eq, vec2(0.1, 0.13), vec2(0.18, 0.22), vec2(0.17, 0.09))));
    col = mix(col, vec3(0.24, 0.2, 0.32), inside(max(sdEll(hq - vec2(-0.07, 0.08), vec2(0.07, 0.035)), head)) * 0.7);

    float slow = step(0.9, fract(t / 17.0));
    float open = mix(mix(1.0, 0.1, step(0.965, fract(t * 0.19 + 0.3))), 0.15, slow);
    vec2 e = vec2(abs(hq.x) - 0.085, hq.y + 0.0);
    fill(col, sdEll(e, vec2(0.058, 0.062 * open + 0.002)), vec3(0.98, 0.78, 0.22));
    inkd(col, sdEll(e, vec2(0.02 + 0.006 * sin(t * 0.7), 0.05 * open)));
    if (open > 0.5) col = mix(col, WHITE, inside(length(e - vec2(-0.02, 0.025)) - 0.012));
    col = mix(col, PINK, inside(sdTri(hq, vec2(-0.022, -0.055), vec2(0.022, -0.055), vec2(0.0, -0.08))));
    col = mix(col, vec3(0.75, 0.72, 0.8), inside(max(abs(length(vec2(abs(hq.x) - 0.022, hq.y + 0.085)) - 0.022) - 0.004, hq.y + 0.085)));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float wh = sdSeg(eq, vec2(0.1, -0.06 + fi * 0.015), vec2(0.27, -0.04 + fi * 0.035 - 0.02), 0.002);
        col = mix(col, vec3(0.9, 0.88, 0.95), inside(wh) * 0.85);
    }
    vec2 hat = rot(-0.25) * (hq - vec2(0.04, 0.14));
    fill(col, sdEll(hat, vec2(0.17, 0.03)), PURPLE);
    float cone = sdTri(hat, vec2(-0.1, 0.01), vec2(0.1, 0.01), vec2(0.03 + 0.03 * sin(t * 1.1), 0.28)) - 0.01;
    fill(col, cone, PURPLE);
    col = mix(col, ORANGE, inside(max(cone, abs(hat.y - 0.045) - 0.018)));
    col = mix(col, MUSTARD, inside(length(hat - vec2(0.03, 0.045)) - 0.012));
}

void ghostPal(inout vec3 col, vec2 p, float t) {
    float head = length(p - vec2(0.0, 0.07)) - 0.12;
    float hem = p.y + 0.16 - 0.02 * sin(p.x * 42.0 - t * 4.0);
    float body = max(sdBox(p - vec2(0.0, -0.05), vec2(0.12 - p.y * 0.18, 0.13)), -hem);
    float d = smin(head, body, 0.03);
    fill(col, d, WHITE);
    col = mix(col, vec3(0.85, 0.85, 0.92), inside(max(d, -(p.x - 0.05))) * 0.35);
    vec2 e = vec2(abs(p.x) - 0.04, p.y - 0.08);
    inkd(col, sdEll(e, vec2(0.018, 0.028)));
    col = mix(col, WHITE, inside(length(e - vec2(-0.005, 0.01)) - 0.006));
    col = mix(col, PINK, inside(sdEll(vec2(abs(p.x) - 0.07, p.y - 0.04), vec2(0.018, 0.01))) * 0.5);
    SC *= 0.45;
    jack(col, (p - vec2(0.0, -0.06)) / 0.45, t, 9.0);
    SC /= 0.45;
    vec2 a1 = vec2(abs(p.x), p.y);
    fill(col, sdEll(rot(0.6) * (a1 - vec2(0.075, -0.03)), vec2(0.04, 0.022)), WHITE);
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0065;
    float st = floor(t * 6.0);
    p += (vec2(noise(p * 8.0 + st * 3.1), noise(p * 8.0 + st * 3.1 + 17.0)) - 0.5) * 0.0025;

    vec3 col = mix(vec3(0.33, 0.2, 0.45), vec3(0.08, 0.06, 0.2), smoothstep(0.2, 1.0, p.y));
    for (int i = 0; i < 24; i++) {
        float fi = float(i);
        vec2 q = p - vec2(hash1(fi * 1.3) * ar, 0.45 + 0.55 * hash1(fi * 2.7));
        float s = 0.012 * (0.6 + 0.4 * sin(t * (1.5 + hash1(fi)) + fi));
        col = mix(col, vec3(1.0, 0.95, 0.75), inside(min(sdBox(q, vec2(s, s * 0.22)), sdBox(q, vec2(s * 0.22, s))) - 0.002));
    }
    vec2 mc = vec2(ar * 0.64, 0.66);
    col += vec3(1.0, 0.85, 0.6) * exp(-max(length(p - mc) - 0.2, 0.0) * 5.0) * 0.25;
    fill(col, length(p - mc) - 0.2, vec3(1.0, 0.93, 0.72));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 cc = mc + vec2(-0.08 + fi * 0.09, 0.07 - fi * 0.06);
        col = mix(col, vec3(0.97, 0.85, 0.6), inside(length(p - cc) - (0.03 - fi * 0.006)));
    }
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        vec2 bp = vec2(mod(t * (0.04 + 0.02 * fi) + fi * 0.7, 1.0) * (ar + 0.4) - 0.2, 0.82 + 0.08 * fi + 0.02 * sin(t * 2.0 + fi));
        vec2 q = (p - bp) / 0.05;
        q.x = abs(q.x);
        float flap = sin(t * 10.0 + fi * 2.0);
        float b = min(length(q) - 0.3, sdTri(q, vec2(0.2, 0.0), vec2(1.0, 0.25 + flap * 0.4), vec2(0.7, -0.25 + flap * 0.2)));
        fill(col, b * 0.05, CAT);
    }

    vec2 gp = vec2(ar * 0.14 + 0.02 * sin(t * 0.35), 0.62 + 0.03 * sin(t * 1.1));
    SC = 1.1; ghostPal(col, (p - gp) / SC, t); SC = 1.0;

    float hill = p.y - (0.2 + 0.035 * sin(p.x * 2.5 + 0.5) + 0.015 * sin(p.x * 7.0));
    fill(col, hill, vec3(0.22, 0.15, 0.33));
    float hill2 = p.y - (0.11 + 0.02 * sin(p.x * 3.5 + 2.0));
    fill(col, hill2, vec3(0.17, 0.12, 0.27));
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float x = ar * (0.05 + fi * 0.22 + 0.04 * hash1(fi));
        float vine = abs(p.y - (0.14 + 0.02 * sin(p.x * 30.0 + fi))) - 0.003;
        col = mix(col, vec3(0.3, 0.55, 0.3), inside(max(vine, abs(p.x - x - 0.06) - 0.07)));
        SC = 0.35 + 0.15 * hash1(fi * 3.0);
        if (abs(x - ar * 0.64) > 0.18 && abs(x - ar * 0.36) > 0.15) jack(col, (p - vec2(x, 0.14)) / SC, t, fi);
        SC = 1.0;
    }

    SC = 1.0; jack(col, (p - vec2(ar * 0.64, 0.24)) / SC, t, 20.0);
    SC = 0.42; kitten(col, (p - vec2(ar * 0.64, 0.335)) / SC, t); SC = 1.0;
    SC = 0.5; puppy(col, (p - vec2(ar * 0.36, 0.03)) / SC, t); SC = 1.0;


    for (int i = 0; i < 14; i++) {
        float fi = float(i);
        vec2 fp = vec2(fract(hash1(fi * 2.1) + 0.01 * sin(t * 0.3 + fi)) * ar, 0.08 + 0.35 * fract(hash1(fi * 3.7) + t * 0.01 * (hash1(fi) - 0.5)));
        fp += 0.02 * vec2(sin(t * 0.7 + fi * 3.0), cos(t * 0.9 + fi * 2.0));
        float tw = 0.5 + 0.5 * sin(t * (2.0 + hash1(fi * 5.0) * 2.0) + fi);
        float d = length(p - fp);
        col += vec3(1.0, 0.9, 0.4) * (smoothstep(0.005, 0.0, d) + exp(-d * 70.0) * 0.35) * tw;
    }

    col *= 0.95 + 0.05 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.025;
    col *= 1.0 - 0.22 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
