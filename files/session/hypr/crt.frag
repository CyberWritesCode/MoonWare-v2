#version 300 es
// Static on purpose: no time input, so idle screens stay idle.
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;
void main() {
    vec2 c = v_texcoord - 0.5;
    float r = dot(c, c);
    vec2 split = c * r * 0.006;
    vec3 col = vec3(texture(tex, v_texcoord + split).r, texture(tex, v_texcoord).g, texture(tex, v_texcoord - split).b);
    float line = 0.90 + 0.10 * step(1.0, mod(gl_FragCoord.y, 3.0));
    float edge = smoothstep(0.62, 0.18, r);
    fragColor = vec4(col * line * mix(0.55, 1.04, edge), 1.0);
}
