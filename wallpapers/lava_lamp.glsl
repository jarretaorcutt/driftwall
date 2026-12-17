// name: Lava Lamp
// Warm metaballs merging and splitting.

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = (F - 0.5 * iResolution.xy) / iResolution.y;
    float ar = iResolution.x / iResolution.y;
    float t = iTime * 0.25;
    float f = 0.0;
    for (int i = 0; i < 9; i++) {
        float fi = float(i);
        vec2 c = vec2(sin(t * (0.5 + fi * 0.05) + fi * 2.1) * 0.42 * ar, sin(t * (0.4 + fi * 0.07) + fi * 1.3) * 0.42);
        float r = 0.11 + 0.05 * sin(fi * 3.7);
        vec2 d = uv - c;
        f += r * r / dot(d, d);
    }
    vec3 bg = mix(vec3(0.15, 0.0, 0.2), vec3(0.4, 0.05, 0.25), F.y / iResolution.y);
    float m = smoothstep(0.9, 1.1, f);
    vec3 blob = mix(vec3(1.0, 0.35, 0.1), vec3(1.0, 0.8, 0.2), clamp((f - 1.0) * 0.5, 0.0, 1.0));
    vec3 col = mix(bg, blob, m) + vec3(1.0, 0.3, 0.2) * clamp(f, 0.0, 1.0) * 0.25 * (1.0 - m);
    O = vec4(col, 1.0);
}
