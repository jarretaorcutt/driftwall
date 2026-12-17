// name: Synthwave Sunset
// Striped retro sun over an endless neon grid.

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = (F - 0.5 * iResolution.xy) / iResolution.y;
    float hor = -0.08;
    float sy = uv.y - hor;
    vec3 col = mix(vec3(0.95, 0.35, 0.55), vec3(0.07, 0.02, 0.2), clamp(sy * 2.2, 0.0, 1.0));

    if (sy > 0.0) {
        vec2 sc = vec2(0.0, hor + 0.2);
        float r = length(uv - sc);
        float gap = clamp((sc.y - uv.y + 0.02) * 4.5, 0.0, 1.2);
        float s = sin(uv.y * 110.0 - iTime * 1.5);
        float stripes = 1.0 - step(1.0 - gap, s);
        vec3 sunCol = mix(vec3(1.0, 0.15, 0.5), vec3(1.0, 0.9, 0.3), clamp((uv.y - sc.y + 0.22) / 0.44, 0.0, 1.0));
        col += vec3(1.0, 0.3, 0.6) * 0.3 * exp(-r * 5.0);
        col = mix(col, sunCol, smoothstep(0.222, 0.218, r) * stripes);
        float m = hor + 0.012 + 0.07 * abs(sin(uv.x * 3.3 + 1.0)) * (0.6 + 0.4 * sin(uv.x * 11.0)) * smoothstep(0.1, 0.6, abs(uv.x));
        col = mix(col, vec3(0.1, 0.02, 0.16), step(uv.y, m));
        col += vec3(1.0, 0.2, 0.7) * smoothstep(0.004, 0.0, abs(uv.y - m)) * 0.6 * smoothstep(0.1, 0.6, abs(uv.x));
    } else {
        float d = -sy;
        float z = 0.3 / d;
        vec2 g = vec2(uv.x * z * 1.6, z + iTime * 1.2);
        vec2 gf = abs(fract(g + 0.5) - 0.5);
        vec2 w = fwidth(g) * 1.3;
        float line = max(1.0 - smoothstep(0.0, w.x, gf.x), 1.0 - smoothstep(0.0, w.y, gf.y));
        col = vec3(0.03, 0.0, 0.07);
        col = mix(col, vec3(1.0, 0.2, 0.85), line * clamp(d * 5.0, 0.0, 1.0));
        col += vec3(0.9, 0.2, 0.6) * exp(-d * 25.0) * 0.6;
    }
    O = vec4(col, 1.0);
}
