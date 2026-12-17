// Buffer A for Ink Trails: last frame's ink, faded, plus this frame's brush strokes.
// iChannel0: bufa

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    vec3 prev = texture(iChannel0, uv).rgb * 0.988;
    vec3 add = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 p = iResolution.xy * (0.5 + vec2(0.38, 0.32) * vec2(sin(iTime * (0.31 + 0.07 * fi) + fi * 2.1), sin(iTime * (0.43 + 0.05 * fi) + fi * 1.3)));
        float a = smoothstep(iResolution.y * 0.025, 0.0, length(F - p));
        add += a * (0.5 + 0.5 * cos(6.2831 * (fi * 0.33 + vec3(0.0, 0.33, 0.67)) + iTime * 0.15));
    }
    if (iMouse.z > 0.0) add += smoothstep(iResolution.y * 0.035, 0.0, length(F - iMouse.xy)) * vec3(1.0, 0.55, 0.2);
    vec3 col = max(prev, add);
    if (iFrame < 2) col = vec3(0.0);
    O = vec4(col, 1.0);
}
