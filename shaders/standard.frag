#version 440
// SPDX-License-Identifier: MIT
// Standard (non-Liquid-Glass) translucent material for the CONTENT layer: blur, saturation
// boost (vibrancy-style colour pass-through) and a semi-opaque fill. No refraction, no rim,
// no highlights, no shadow: it separates content regions without competing with the glass
// controls floating above it. Samples the same shared backdrop pyramid as Liquid Glass.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 effectSize;
    vec4 uvRect;
    vec4 cornerRadii;     // top-left, top-right, bottom-right, bottom-left (px)
    float blurAmount;     // 0..1 across sharp / small / wide blur levels
    vec4 fill;            // premultiplied-by-nothing rgb + fill opacity
    float saturation;
    float dpr;
};

layout(binding = 1) uniform sampler2D sharpTex;
layout(binding = 2) uniform sampler2D blurTex;
layout(binding = 3) uniform sampler2D wideTex;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float sdRoundBoxCorners(vec2 p, vec2 b, vec4 r)
{
    // r: tl, tr, br, bl ; p relative to centre, y down
    float rr = p.x > 0.0 ? (p.y > 0.0 ? r.z : r.y) : (p.y > 0.0 ? r.w : r.x);
    rr = clamp(rr, 0.0, min(b.x, b.y));
    vec2 q = abs(p) - b + rr;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;
}

vec3 sampleBackdrop(vec2 uv, float b)
{
    uv = 1.0 - abs(1.0 - abs(uv));
    if (b < 0.5)
        return mix(texture(sharpTex, uv).rgb, texture(blurTex, uv).rgb, b * 2.0);
    return mix(texture(blurTex, uv).rgb, texture(wideTex, uv).rgb, b * 2.0 - 1.0);
}

void main()
{
    vec2 p = qt_TexCoord0 * effectSize;
    float d = sdRoundBoxCorners(p - effectSize * 0.5, effectSize * 0.5, cornerRadii);
    float coverage = clamp(0.5 - d * dpr, 0.0, 1.0);
    if (coverage <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec3 c = sampleBackdrop(uvRect.xy + qt_TexCoord0 * uvRect.zw, blurAmount);
    float l = dot(c, LUMA);
    c = clamp(mix(vec3(l), c, saturation), 0.0, 1.0);
    c = mix(c, fill.rgb, fill.a);
    fragColor = vec4(c, 1.0) * coverage * qt_Opacity;
}
