// name: Digital Rain
// Falling columns of shifting green glyphs.

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float glyph(vec2 cell, vec2 f, float seed) {
    vec2 g = floor(f * vec2(5.0, 7.0));
    float on = step(0.5, hash(g + seed * 13.1 + cell * 1.7));
    vec2 inner = fract(f * vec2(5.0, 7.0));
    return on * step(0.15, inner.x) * step(0.15, inner.y);
}

void mainImage(out vec4 O, in vec2 F) {
    float cs = 18.0 * iResolution.y / 1080.0;
    vec2 cell = floor(F / cs);
    vec2 gf = (fract(F / cs) - 0.1) / 0.8;
    float inside = step(0.0, gf.x) * step(gf.x, 1.0) * step(0.0, gf.y) * step(gf.y, 1.0);
    float colH = hash(vec2(cell.x, 7.0));
    float rows = iResolution.y / cs;
    float head = mod(iTime * (6.0 + colH * 14.0) + colH * 200.0, rows + 40.0);
    float dy = cell.y - (rows - head);
    float trail = 12.0 + colH * 18.0;
    float b = (dy >= 0.0 && dy < trail) ? pow(1.0 - dy / trail, 1.5) : 0.0;
    float seed = floor(iTime * (2.0 + hash(cell) * 6.0));
    float g = glyph(cell, clamp(gf, 0.0, 0.999), seed) * inside;
    vec3 col = vec3(0.1, 1.0, 0.35) * g * b;
    if (dy >= 0.0 && dy < 1.0) col = vec3(0.8, 1.0, 0.85) * g;
    O = vec4(col + vec3(0.0, 0.03, 0.01), 1.0);
}
