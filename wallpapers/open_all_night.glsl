// name: Retro - Open All Night
// A buzzing neon OPEN sign in a rain-streaked diner window, on a brick wall.
// Built with the shared library: #include "retro.glsl" (wallpapers/lib/retro.glsl).

#include "retro.glsl"

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 8.0);

    vec2 b = vec2(p.x * 11.0 + 0.5 * mod(floor(p.y * 22.0), 2.0), p.y * 22.0);
    vec2 bf = fract(b);
    float mortar = clamp(step(bf.x, 0.06) + step(bf.y, 0.1), 0.0, 1.0);
    vec3 col = mix(vec3(0.3, 0.11, 0.12) * (0.65 + 0.35 * hash(floor(b))), vec3(0.12, 0.08, 0.1), mortar);
    col = mix(col, INK, halftone(0.35) * 0.35);

    vec2 c = vec2(ar * 0.5, 0.52);
    float win = sdRBox(p - c, vec2(0.6, 0.33), 0.02);
    fill(col, sdRBox(p - c, vec2(0.63, 0.36), 0.03), vec3(0.18, 0.18, 0.2));
    fill(col, win, vec3(0.05, 0.06, 0.11));
    vec2 rq = vec2(p.x * 140.0 + p.y * 18.0, p.y * 2.5 + t * 1.2);
    float streak = step(0.92, hash(floor(rq))) * smoothstep(0.5, 0.0, abs(fract(rq.x) - 0.5) * 2.0 - 0.5);
    col += vec3(0.4, 0.5, 0.7) * streak * 0.12 * inside(win);

    int open[14] = int[14](15, 10, 0, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1);
    int night[14] = int[14](1, 16, 16, -1, 9, 5, 14, 20, 2, -1, -1, -1, -1, -1);
    float buzz = step(0.04, hash1(floor(t * 14.0))) * (0.75 + 0.25 * step(0.5, fract(t * 0.13)));
    float w1 = textWidth(4, 0.17);
    neon(col, textLine(p - c - vec2(-w1 * 0.5, -0.05), open, 4, 0.17), vec3(1.0, 0.22, 0.32), buzz, 0.013);
    float w2 = textWidth(9, 0.06);
    float flick = step(0.5, fract(t / 7.0 + 0.3)) * 0.4 + 0.6;
    neon(col, textLine(p - c - vec2(-w2 * 0.5, -0.2), night, 9, 0.06), vec3(0.3, 1.0, 0.85), flick, 0.007);
    col += vec3(1.0, 0.25, 0.3) * 0.08 * buzz * exp(-length((p - c) * vec2(0.6, 1.0)) * 2.0);

    finish(col, F, st);
    O = vec4(col, 1.0);
}
