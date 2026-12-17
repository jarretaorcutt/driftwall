// name: Halloween - Spider Web
// A swaying cobweb with dew drops and a spider bobbing on its thread.

float hash1(float n) { return fract(sin(n) * 43758.5453); }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    float t = iTime;

    vec3 col = mix(vec3(0.12, 0.05, 0.16), vec3(0.01, 0.01, 0.03), length(uv - vec2(0.7, 0.7)));
    vec2 mc = vec2(ar * 0.78, 0.72);
    col += vec3(0.9, 0.6, 0.3) * exp(-length(p - mc) * 2.5) * 0.25;
    col = mix(col, vec3(1.0, 0.85, 0.6), smoothstep(0.1, 0.095, length(p - mc)));

    // web anchored to the top-left corner
    vec2 c = vec2(0.32 * ar, 0.62);
    vec2 q = p - c;
    float sway = 0.03 * sin(t * 0.6) + 0.01 * sin(t * 1.7);
    q = mat2(cos(sway), -sin(sway), sin(sway), cos(sway)) * q;
    q.y += 0.03 * sin(q.x * 2.0 + t * 0.8) * length(q);
    float r = length(q);
    float a = atan(q.y, q.x);
    float N = 14.0;
    float seg = 6.2831853 / N;
    float phi = (fract(a / seg) - 0.5) * seg;
    float spoke = abs(phi) * r;
    float R = 0.75;
    float web = smoothstep(0.0025, 0.0, spoke) * step(r, R);
    float spacing = 0.045;
    float v = r * cos(phi) / spacing;
    float ringIdx = floor(v + 0.5);
    float ring = abs(fract(v + 0.5) - 0.5) * spacing;
    web = max(web, smoothstep(0.0022, 0.0, ring) * step(r, R) * step(0.04, r) * step(0.5, hash1(ringIdx * 3.0 + floor(a / seg) * 7.0) + 0.45));
    col += vec3(0.75, 0.78, 0.85) * web * 0.55;

    // dew drops glinting on the rings
    vec2 dg = vec2(ringIdx, floor(a / seg * 3.0));
    float dh = hash(dg);
    float drop = step(0.82, dh) * smoothstep(0.006, 0.0, length(vec2(ring, (fract(a / seg * 3.0) - 0.5) * seg / 3.0 * r))) * step(r, R);
    col += vec3(0.8, 0.9, 1.0) * drop * (0.5 + 0.5 * sin(t * 2.0 + dh * 40.0));

    // spider bobbing on a thread
    float sx = c.x + 0.25;
    float sy = 0.55 + 0.18 * sin(t * 0.35) + 0.01 * sin(t * 3.0);
    float swing = 0.015 * sin(t * 0.9);
    vec2 sp = p - vec2(sx + swing, sy);
    col += vec3(0.7) * smoothstep(0.0015, 0.0, abs(p.x - sx - swing * (1.0 - p.y) / (1.0 - sy))) * step(sy, p.y) * 0.5;
    float body = step(length(sp * vec2(1.0, 0.85)), 0.03);
    body = max(body, step(length(sp - vec2(0.0, -0.035)), 0.022));
    vec2 lp = vec2(abs(sp.x), sp.y);
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float ang = 0.9 - fi * 0.45 + 0.1 * sin(t * 4.0 + fi);
        vec2 dir = vec2(cos(ang), sin(ang));
        float along = dot(lp, dir);
        float off = abs(dot(lp, vec2(-dir.y, dir.x)) + 0.02 * along * along * 60.0);
        body = max(body, step(off, 0.004) * step(0.0, along) * step(along, 0.075));
    }
    col = mix(col, vec3(0.01), body);
    col = mix(col, vec3(1.0, 0.1, 0.05), step(length(lp - vec2(0.008, -0.045)), 0.004));

    col *= 1.0 - 0.3 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
