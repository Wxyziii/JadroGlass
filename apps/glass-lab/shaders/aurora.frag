// SPDX-License-Identifier: MIT
// Glass Lab "Aurora" wallpaper: slowly drifting colour fields on a deep base, derived from
// the JadroOS wallpaper tokens (wallpaperBase / Deep / GlowWarm / GlowCool / Ribbon).
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float time;
    float light;      // 0 dark palette, 1 light palette
};

vec3 pal(vec3 dark, vec3 lightc) { return mix(dark, lightc, light); }

float blob(vec2 p, vec2 c, float r)
{
    float d = length(p - c) / r;
    return exp(-d * d);
}

void main()
{
    vec2 uv = qt_TexCoord0;
    float aspect = size.x / max(size.y, 1.0);
    vec2 p = vec2(uv.x * aspect, uv.y);
    float t = time * 0.12;

    vec3 base = pal(vec3(0.055, 0.078, 0.141), vec3(0.863, 0.902, 0.949));
    vec3 deep = pal(vec3(0.106, 0.145, 0.278), vec3(0.616, 0.722, 0.863));
    vec3 warm = pal(vec3(0.416, 0.227, 0.361), vec3(0.965, 0.788, 0.659));
    vec3 cool = pal(vec3(0.114, 0.353, 0.451), vec3(0.718, 0.851, 0.910));
    vec3 ribbon = pal(vec3(0.416, 0.525, 0.784), vec3(1.0));

    vec3 c = mix(base, deep, uv.y);
    c = mix(c, warm, 0.85 * blob(p, vec2(aspect * (0.25 + 0.12 * sin(t * 1.3)), 0.30 + 0.10 * cos(t)), 0.45));
    c = mix(c, cool, 0.80 * blob(p, vec2(aspect * (0.75 + 0.10 * cos(t * 0.9)), 0.65 + 0.12 * sin(t * 1.1)), 0.50));
    c = mix(c, vec3(0.80, 0.35, 0.55), 0.45 * blob(p, vec2(aspect * (0.55 + 0.2 * sin(t * 0.7 + 1.0)), 0.15 + 0.08 * sin(t * 1.7)), 0.30));
    // A flowing ribbon of light across the screen.
    float wave = uv.y - (0.55 + 0.12 * sin(uv.x * 5.0 + t * 2.0) + 0.05 * sin(uv.x * 13.0 - t * 3.0));
    float band = exp(-pow(wave / 0.035, 2.0));
    c = mix(c, ribbon, 0.55 * band);
    // Fine grain so blur and refraction have texture to work with.
    float g = fract(sin(dot(floor(uv * size), vec2(12.9898, 78.233))) * 43758.5453);
    c += (g - 0.5) * 0.015;
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
