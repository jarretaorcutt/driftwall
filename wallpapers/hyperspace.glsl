// name: Hyperspace
// Streaking stars rushing past.

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = (F - 0.5 * iResolution.xy) / iResolution.y;
    float a = atan(uv.y, uv.x) / 6.2831853 + 0.5;
    float r = length(uv);
    vec3 col = vec3(0.0, 0.0, 0.02) + vec3(0.1, 0.15, 0.4) * exp(-r * 3.0) * 0.4;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float bins = 220.0 + fi * 90.0;
        float ab = a * bins;
        float id = floor(ab);
        float fa = fract(ab) - 0.5;
        float h = hash(vec2(id, fi));
        float z = fract(h * 7.13 + iTime * 0.12 * (0.3 + 0.7 * h));
        float sr = z * z * 1.3;
        float len = 0.01 + z * z * 0.3;
        float radial = smoothstep(sr - len, sr, r) * smoothstep(sr + 0.004, sr, r);
        float lateral = abs(fa) * 6.2831853 * r / bins;
        float w = 0.0012 + 0.0025 * z;
        float keep = step(0.55, fract(h * 93.1));
        col += vec3(0.6 + 0.4 * z, 0.8, 1.0) * radial * smoothstep(w, 0.0, lateral) * keep * (0.4 + z * 1.8);
    }
    O = vec4(col, 1.0);
}
