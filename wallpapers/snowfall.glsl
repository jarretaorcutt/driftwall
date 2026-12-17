// name: Snowfall Night
// Gentle snow over moonlit hills.

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    vec3 col = mix(vec3(0.15, 0.2, 0.35), vec3(0.02, 0.03, 0.1), uv.y);
    float md = length(p - vec2(ar * 0.78, 0.78));
    col += vec3(0.9, 0.9, 1.0) * smoothstep(0.06, 0.055, md) + vec3(0.3, 0.35, 0.5) * exp(-md * 6.0) * 0.5;
    float h1 = 0.22 + 0.05 * sin(p.x * 2.0 + 1.0) + 0.03 * sin(p.x * 5.0);
    float h2 = 0.12 + 0.04 * sin(p.x * 3.0 + 4.0) + 0.02 * sin(p.x * 9.0);
    col = mix(col, vec3(0.5, 0.56, 0.72), smoothstep(h1 + 0.002, h1 - 0.002, uv.y));
    col = mix(col, vec3(0.72, 0.78, 0.9), smoothstep(h2 + 0.002, h2 - 0.002, uv.y));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float sc = 8.0 + fi * 7.0;
        vec2 q = p * sc + vec2(sin(iTime * 0.3 + fi) + iTime * 0.2, iTime * (1.6 - fi * 0.2));
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash(id + fi * 10.0);
        vec2 o = vec2(h - 0.5, fract(h * 13.7) - 0.5) * 0.7;
        float size = 0.06 + 0.06 * fract(h * 7.1);
        col += smoothstep(size, size * 0.3, length(f - o)) * step(0.35, h) * (1.0 - fi * 0.2);
    }
    O = vec4(col, 1.0);
}
