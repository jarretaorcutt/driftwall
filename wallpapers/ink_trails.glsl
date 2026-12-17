// name: Classic - Ink Trails
// Glowing brushes leave slowly fading trails. Click and drag on the desktop to paint.
// Multi-pass: the trails live in ink_trails.bufa.glsl (Shadertoy Buffer A).
// iChannel0: bufa

void mainImage(out vec4 O, in vec2 F) {
    vec2 uv = F / iResolution.xy;
    vec3 ink = texture(iChannel0, uv).rgb;
    vec3 bg = mix(vec3(0.03, 0.03, 0.06), vec3(0.07, 0.05, 0.1), uv.y);
    vec3 col = bg + ink * 0.9 + ink * ink * 0.4;
    col *= 1.0 - 0.3 * length(uv - 0.5);
    O = vec4(col, 1.0);
}
