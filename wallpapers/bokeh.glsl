// name: Bokeh Drift
// Out-of-focus lights floating upward.

float hash(float n) { return fract(sin(n) * 43758.5453123); }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    float ar = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * ar, uv.y);
    vec3 col = mix(vec3(0.02, 0.03, 0.08), vec3(0.08, 0.04, 0.12), uv.y);
    for (int i = 0; i < 50; i++) {
        float fi = float(i);
        float h1 = hash(fi * 1.17), h2 = hash(fi * 2.31), h3 = hash(fi * 3.77), h4 = hash(fi * 5.13);
        float sz = mix(0.012, 0.09, h3 * h3);
        vec2 c = vec2(fract(h1 + iTime * 0.006 * (h4 - 0.5)) * (ar + 0.2) - 0.1 + sin(iTime * 0.3 + fi) * 0.02,
                      fract(h2 + iTime * (0.008 + 0.015 * h4)) * 1.2 - 0.1);
        float d = length(p - c);
        float disk = smoothstep(sz, sz * 0.88, d);
        float ring = smoothstep(sz * 0.7, sz, d) * disk;
        vec3 hue = 0.5 + 0.5 * cos(6.2831 * (h1 * 0.3 + vec3(0.0, 0.33, 0.67)) + 3.5);
        col += hue * (disk * 0.22 + ring * 0.3) *(0.6 + 0.4 * sin(iTime * (0.5 + h2) + fi)) * (1.2 - h3);
    }
    O = vec4(col, 1.0);
}
