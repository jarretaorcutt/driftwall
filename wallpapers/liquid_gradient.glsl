// name: Liquid Gradient
// Slow, soft flowing colour field. Very light on the GPU.

void mainImage(out vec4 O, in vec2 F) {
    vec2 p = F / iResolution.xy * 2.0 - 1.0;
    p.x *= iResolution.x / iResolution.y;
    float t = iTime * 0.12;
    for (int i = 1; i < 6; i++) {
        float fi = float(i);
        p += vec2(0.6 / fi * sin(fi * p.y + t + 0.3 * fi), 0.6 / fi * cos(fi * p.x + t * 1.3 + 0.5 * fi));
    }
    float a = 0.5 + 0.5 * sin(p.x), b = 0.5 + 0.5 * cos(p.y);
    vec3 col = mix(mix(vec3(0.98, 0.45, 0.55), vec3(0.35, 0.3, 0.95), a), mix(vec3(0.1, 0.8, 0.8), vec3(1.0, 0.8, 0.4), a), b);
    col *= 0.85 + 0.15 * sin(p.x * p.y);
    col += (fract(sin(dot(F, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.03;
    O = vec4(col, 1.0);
}
