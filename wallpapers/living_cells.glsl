// name: Living Cells
// Glowing Voronoi cells that slowly drift and divide.

vec2 hash2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.y * 5.0;
    vec2 i = floor(uv), f = fract(uv);
    float md = 8.0, md2 = 8.0;
    vec2 mid = vec2(0.0);
    for (int y = -1; y <= 1; y++)
        for (int x = -1; x <= 1; x++) {
            vec2 g = vec2(float(x), float(y));
            vec2 o = 0.5 + 0.4 * sin(iTime * 0.4 + 6.2831 * hash2(i + g));
            vec2 r = g + o - f;
            float d = dot(r, r);
            if (d < md) { md2 = md; md = d; mid = i + g; } else if (d < md2) md2 = d;
        }
    float edge = sqrt(md2) - sqrt(md);
    vec3 base = 0.5 + 0.5 * cos(6.2831 * (hash2(mid).x * 0.25 + vec3(0.55, 0.65, 0.75)) + iTime * 0.1);
    vec3 col = base * 0.25 * (1.0 - sqrt(md));
    col += vec3(0.3, 0.8, 1.0) * smoothstep(0.08, 0.0, edge) * 0.9;
    col += vec3(0.4, 0.9, 1.0) * smoothstep(0.12, 0.0, sqrt(md)) * 0.6;
    O = vec4(col, 1.0);
}
