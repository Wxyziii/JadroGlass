// SPDX-License-Identifier: MIT
// Blur pyramid upsample: 9-tap 3x3 tent filter, renders at twice the source resolution.
// `offset` scales the tent radius (in source texels) and therefore the final blur radius.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 texel;     // 1 / source texture size
    float offset;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 uv = qt_TexCoord0;
    vec2 t = texel * max(offset, 0.5);
    vec4 sum = texture(source, uv) * 4.0;
    sum += (texture(source, uv + vec2(-t.x, 0.0)) + texture(source, uv + vec2(t.x, 0.0))
          + texture(source, uv + vec2(0.0, -t.y)) + texture(source, uv + vec2(0.0, t.y))) * 2.0;
    sum += texture(source, uv + vec2(-t.x, -t.y)) + texture(source, uv + vec2(t.x, -t.y))
         + texture(source, uv + vec2(-t.x, t.y)) + texture(source, uv + vec2(t.x, t.y));
    fragColor = sum / 16.0;
}
