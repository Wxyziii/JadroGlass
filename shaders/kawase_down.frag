// SPDX-License-Identifier: MIT
// Blur pyramid downsample: 13-tap anti-aliased filter (J. Jimenez, "Next Generation Post
// Processing in Call of Duty: Advanced Warfare", SIGGRAPH 2014). Renders at half the source
// resolution. Five overlapping 2x2 box groups weighted 0.5 / 4 x 0.125 suppress the
// aliasing (moiré blobs) a 5-tap Kawase kernel produces on high-frequency content such as
// checkerboards and text.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 texel;     // 1 / source texture size
    float offset;   // spread multiplier (1 = standard footprint)
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 uv = qt_TexCoord0;
    vec2 t = texel * max(offset, 0.5);
    vec4 a = texture(source, uv + t * vec2(-2.0, -2.0));
    vec4 b = texture(source, uv + t * vec2( 0.0, -2.0));
    vec4 c = texture(source, uv + t * vec2( 2.0, -2.0));
    vec4 d = texture(source, uv + t * vec2(-1.0, -1.0));
    vec4 e = texture(source, uv + t * vec2( 1.0, -1.0));
    vec4 f = texture(source, uv + t * vec2(-2.0,  0.0));
    vec4 g = texture(source, uv);
    vec4 h = texture(source, uv + t * vec2( 2.0,  0.0));
    vec4 i = texture(source, uv + t * vec2(-1.0,  1.0));
    vec4 j = texture(source, uv + t * vec2( 1.0,  1.0));
    vec4 k = texture(source, uv + t * vec2(-2.0,  2.0));
    vec4 l = texture(source, uv + t * vec2( 0.0,  2.0));
    vec4 m = texture(source, uv + t * vec2( 2.0,  2.0));
    vec4 sum = (d + e + i + j) * 0.125;
    sum += (a + b + f + g) * 0.03125;
    sum += (b + c + g + h) * 0.03125;
    sum += (f + g + k + l) * 0.03125;
    sum += (g + h + l + m) * 0.03125;
    fragColor = sum;
}
