// name: Nebula
// Slowly churning cosmic clouds.

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    mat2 m = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 5; i++) { v += a * noise(p); p = m * p * 2.02; a *= 0.5; }
    return v;
}

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = (F - 0.5 * iResolution.xy) / iResolution.y;
    float t = iTime * 0.02;
    vec2 q = vec2(fbm(uv * 2.0 + t), fbm(uv * 2.0 + vec2(5.2, 1.3) - t));
    vec2 r = vec2(fbm(uv * 2.0 + 3.0 * q + vec2(1.7, 9.2) + t * 1.5), fbm(uv * 2.0 + 3.0 * q + vec2(8.3, 2.8)));
    float n = fbm(uv * 2.0 + 3.0 * r);
    vec3 col = mix(vec3(0.05, 0.0, 0.12), vec3(0.6, 0.1, 0.5), clamp(n * n * 2.0, 0.0, 1.0));
    col = mix(col, vec3(0.1, 0.5, 0.9), clamp(length(q) * 0.6 - 0.2, 0.0, 1.0) * 0.6);
    col = mix(col, vec3(1.0, 0.8, 0.6), clamp(r.x * r.x * n * 1.5, 0.0, 1.0) * 0.5);
    col *= n * 1.6;
    float sh = hash(floor(F / 3.0));
    col += step(0.9965, sh) * (0.5 + 0.5 * sin(iTime * 3.0 + sh * 500.0));
    O = vec4(col, 1.0);
}
