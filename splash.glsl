// Driftwall loading screen: a puppy hops while jack-o'-lanterns light up as the loading bar.
// Not a wallpaper (lives next to the app, not in wallpapers/).

#include "retro.glsl"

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


void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.007;
    float st = floor(t * 6.0);
    p += (vec2(noise(p * 8.0 + st * 3.1), noise(p * 8.0 + st * 3.1 + 17.0)) - 0.5) * 0.002;

    vec3 col = mix(vec3(0.36, 0.22, 0.48), vec3(0.08, 0.06, 0.2), smoothstep(0.0, 1.0, p.y));
    starfield(col, p, ar, t, 0.45, 18);
    vec2 mc = vec2(ar * 0.13, 0.82);
    col += vec3(1.0, 0.85, 0.6) * exp(-max(length(p - mc) - 0.07, 0.0) * 6.0) * 0.25;
    fill(col, length(p - mc) - 0.07, vec3(1.0, 0.93, 0.72));
    float hill = p.y - (0.17 + 0.02 * sin(p.x * 4.0 + 1.0));
    fill(col, hill, vec3(0.2, 0.14, 0.3));

    // loading bar: five jack-o'-lanterns light up in turn
    float prog = clamp(t / 3.0, 0.0, 1.0);
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        vec2 jp = vec2(ar * (0.47 + fi * 0.105), 0.16);
        SC = 0.3;
        vec2 q = (p - jp) / SC;
        jack(col, q, t, fi);
        float lit = smoothstep(fi / 5.0, fi / 5.0 + 0.08, prog);
        col = mix(col, vec3(0.14, 0.1, 0.2), inside(sdEll(q, vec2(0.17, 0.12))) * (1.0 - lit) * 0.75);
        SC = 1.0;
    }

    // the puppy hops happily while it loads
    float hop = abs(sin(t * 4.5)) * 0.045;
    SC = 0.5;
    puppy(col, (p - vec2(ar * 0.22, 0.08 + hop)) / SC, t * 1.5);
    SC = 1.0;
    float shadow = sdEll(p - vec2(ar * 0.22, 0.085), vec2(0.13 - hop, 0.018));
    col = mix(col, col * 0.75, inside(shadow) * 0.5);

    // title card text (rendered by the app into iChannel0)
    vec2 tq = (p - vec2(ar * 0.43, 0.32)) / vec2(ar * 0.55, ar * 0.55 / 2.4);
    if (tq.x >= 0.0 && tq.x <= 1.0 && tq.y >= 0.0 && tq.y <= 1.0) {
        vec4 tx = texture(iChannel0, tq);
        col = mix(col, tx.rgb, tx.a);
    }

    finish(col, F, st);
    col *= smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(3.3, 3.7, t));
    O = vec4(col, 1.0);
}