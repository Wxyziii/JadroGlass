// SPDX-License-Identifier: MIT
// JadroGlass optical material — the single fragment shader behind every glass shape.
//
// Compiled into four QSB variants (see qml/Jadro/Glass/CMakeLists.txt):
//   JG_QUALITY=3 Ultra    : refraction + per-channel dispersion + micro-roughness scatter
//   JG_QUALITY=2 High     : refraction + per-channel dispersion
//   JG_QUALITY=1 Balanced : refraction, single sample
//   JG_QUALITY=0 Fallback : conventional blur + tint + rim. NO refraction (Low profile).
//
// Coordinates: p is in logical pixels of the effect rectangle (the glass item expanded by
// its effect margin). The shared backdrop texture is addressed through uvRect.
//
// Optical model (per pixel):
//   1. Scene SDF = smooth union of up to 8 rounded rectangles (merging glass).
//   2. Rim height profile h(s) = (1 - (1 - s)^k)^(1/k), s = depth inside edge / bezel width,
//      k = mix(2, 6, edgeCurvature). Slope -> surface normal N.
//   3. Refraction (thin prism): offset = (n - 1) * rim slope * thickness, pulled inward,
//      capped at 2.5 * thickness. Strongest at the edge, fading across the whole bevel.
//   4. Interior magnification, frost (blur pyramid), roughness, dispersion (rim: along the
//      normal; body: lateral, growing with distance from the centre).
//   5. Lighting: directional rim specular, glossy Blinn-Phong lobe, Schlick Fresnel
//      reflection of the surroundings, touch illumination.
//   6. Adaptive luminance/contrast/saturation and tint; two-layer elevation shadow outside.
//
// Apple model (each a 0..1 blend from the model above to the one measured against iOS 27
// screen recordings by retro7/liquid-glass-windows, MIT, https://github.com/retro7/liquid-glass-windows):
//   rimProfile      : rim displacement 2 * refraction * bezel * (1 - t / bezel)^1.35 along the
//                     inward normal; strong enough to mirror the content just inside the rim.
//   cornerSmoothing : superellipse corners, Lp norm with p = mix(2, 3, v) (continuous corners).
//   hairline        : 1 px edge light with two opposite highlights on the light axis, faint
//                     sheen and an edge-darkening band, added in linear light.
//   tintLayer       : flat translucent glass colour mixed in display space.
// The CPU reference in src/geometry/glassgeometry.cpp must stay numerically identical.
#version 440

#ifndef JG_QUALITY
#define JG_QUALITY 2
#endif

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 effectSize;
    vec4 uvRect;
    vec4 shape0; vec4 shape1; vec4 shape2; vec4 shape3;
    vec4 shape4; vec4 shape5; vec4 shape6; vec4 shape7;
    vec4 radii0; vec4 radii1;
    float shapeCount;
    float smoothing;
    float refraction;
    float ior;
    float thickness;
    float bezel;
    float curvature;
    float magnification;
    float dispersion;
    float blurAmount;
    float roughness;
    float transparency;
    float glassOpacity;
    float shadowStrength;
    float specular;
    float fresnel;
    float lightAngle;
    vec4 tint;
    float adaptivity;
    float contrast;
    float saturation;
    float dpr;
    vec2 pressPoint;
    float pressAmount;
    float pressRadius;
    float presence;
    float debugView;
    float shadowReach;   // effect margin in px: the shadow must fade out inside it
    float rimProfile;
    float cornerSmoothing;
    float hairline;
    float tintLayer;
};

layout(binding = 1) uniform sampler2D sharpTex;
layout(binding = 2) uniform sampler2D blurTex;
layout(binding = 3) uniform sampler2D wideTex;

const float MIN_S = 0.002;      // keep in sync with glassgeometry.cpp
const float MAX_SLOPE = 40.0;   // keep in sync with glassgeometry.cpp
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const float RIM_FALLOFF = 1.35; // profile model, keep in sync with glassgeometry.cpp

// ---------------------------------------------------------------- geometry
// Rounded box; the corner is a superellipse |x|^n + |y|^n = r^n (n = 2 circular, n = 3
// close to Apple's continuous corner). Circles and capsule ends stay round: the exponent
// returns to 2 as r reaches the half size. Keep in sync with Geometry::sdRoundBox.
float sdRoundBox(vec2 p, vec2 b, float r, float n)
{
    r = clamp(r, 0.0, min(b.x, b.y));
    n = mix(n, 2.0, smoothstep(0.8, 1.0, r / max(min(b.x, b.y), 1e-4)));
    vec2 q = abs(p) - b + r;
    vec2 m = max(q, 0.0);
    float l = length(m);
    if (n > 2.001 && m.x > 0.0 && m.y > 0.0)
        l = pow(pow(m.x, n) + pow(m.y, n), 1.0 / n);
    return l + min(max(q.x, q.y), 0.0) - r;
}

float smin(float a, float b, float k)
{
    if (k <= 0.0)
        return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

float shapeSdf(vec2 p, vec4 s, float r)
{
    vec2 half_ = s.zw * 0.5;
    return sdRoundBox(p - (s.xy + half_), half_, r, 2.0 + clamp(cornerSmoothing, 0.0, 1.0));
}

// Scene SDF; also returns a soft-weighted centre of the shapes near p (for magnification).
float sceneSdf(vec2 p, out vec2 centre)
{
    float d = shapeSdf(p, shape0, radii0.x);
    float w = exp(-max(d, 0.0) * 0.05);
    vec2 c = (shape0.xy + shape0.zw * 0.5) * w;
    float ws = w;
#define JG_ADD(S, R, I) \
    if (shapeCount > I) { \
        float di = shapeSdf(p, S, R); \
        d = smin(d, di, smoothing); \
        float wi = exp(-max(di, 0.0) * 0.05); \
        c += (S.xy + S.zw * 0.5) * wi; ws += wi; \
    }
    JG_ADD(shape1, radii0.y, 1.5)
    JG_ADD(shape2, radii0.z, 2.5)
    JG_ADD(shape3, radii0.w, 3.5)
    JG_ADD(shape4, radii1.x, 4.5)
    JG_ADD(shape5, radii1.y, 5.5)
    JG_ADD(shape6, radii1.z, 6.5)
    JG_ADD(shape7, radii1.w, 7.5)
    centre = c / max(ws, 1e-4);
    return d;
}

float sceneSdf(vec2 p)
{
    vec2 c;
    return sceneSdf(p, c);
}

// ---------------------------------------------------------------- sampling
vec2 toUv(vec2 p)
{
    return uvRect.xy + (p / effectSize) * uvRect.zw;
}

vec3 sampleBackdrop(vec2 uv, float b)
{
    // Rims pull content from beyond the capture edge (e.g. a sidebar at the window edge).
    // Mirror it there instead of smearing the last row of pixels, like the content
    // extension behind macOS sidebars.
    uv = 1.0 - abs(1.0 - abs(uv));
    if (b < 0.002)
        return texture(sharpTex, uv).rgb;
    if (b < 0.5)
        return mix(texture(sharpTex, uv).rgb, texture(blurTex, uv).rgb, b * 2.0);
    return mix(texture(blurTex, uv).rgb, texture(wideTex, uv).rgb, b * 2.0 - 1.0);
}

float hash(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float valueNoise(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

vec3 adjustColour(vec3 c)
{
    float l = dot(c, LUMA);
    c = mix(vec3(l), c, saturation);
    c = (c - 0.5) * contrast + 0.5;
    return clamp(c, 0.0, 1.0);
}

// ---------------------------------------------------------------- main
void main()
{
    vec2 p = qt_TexCoord0 * effectSize;
    vec2 centre;
    float d = sceneSdf(p, centre);
    float coverage = clamp(0.5 - d * dpr, 0.0, 1.0);
    float fade = glassOpacity * clamp(presence * 1.6, 0.0, 1.0) * qt_Opacity;

    // Drop shadow (model after ybouane/liquidglass, MIT): a wide gaussian plus a tight
    // contact term, offset 1 px down. Spread is limited to the effect margin so it is never
    // clipped. Drawn only outside the glass.
    float shadowA = 0.0;
    if (shadowStrength > 0.0) {
        float spread = clamp(shadowReach * 0.45, 1.0, 10.0);
        float ds = max(sceneSdf(p - vec2(0.0, 1.0)) - 1.0, 0.0);
        float outer = exp(-ds * ds / (spread * spread)) * 0.65;
        float contact = exp(-ds * 0.08 / max(spread * 0.04, 0.01)) * 0.35;
        shadowA = (outer + contact) * shadowStrength * 0.6;
    }
    if (coverage <= 0.0) {
        fragColor = vec4(0.0, 0.0, 0.0, shadowA) * fade;
        return;
    }

    // Outward unit normal of the shape outline (SDF gradient).
    const float e = 0.5;
    vec2 grad = vec2(sceneSdf(p + vec2(e, 0)) - sceneSdf(p - vec2(e, 0)),
                     sceneSdf(p + vec2(0, e)) - sceneSdf(p - vec2(0, e)));
    vec2 n2 = grad / max(length(grad), 1e-5);

    float t = max(-d, 0.0);                           // depth inside the edge (px)
    float bz = max(bezel, 1.0);
    float k = mix(2.0, 6.0, clamp(curvature, 0.0, 1.0));
    float s = clamp(t / bz, MIN_S, 1.0);
    float om = 1.0 - s;
    float base = max(1.0 - pow(om, k), 1e-9);
    float h = pow(base, 1.0 / k);                     // normalized rim height
    float slope = pow(om, k - 1.0) * pow(base, 1.0 / k - 1.0);
    float thick = thickness * presence;
    // Height gradient (points inward on the rim: the surface rises toward the interior).
    vec2 gradH = -n2 * min(thick * slope / bz, MAX_SLOPE);

    // Interactive press: a gaussian bulge under the finger (more height = more lensing).
    // Kept separately as well: it is added on top of either rim model.
    vec2 dp = p - pressPoint;
    float sigma = max(pressRadius, 4.0);
    float bump = pressAmount * exp(-dot(dp, dp) / (2.0 * sigma * sigma));
    vec2 gradBump = -dp / (sigma * sigma) * bump * thick * 0.6;

#if JG_QUALITY >= 3
    // Micro-roughness: perturb the normal with fine value noise (frosted scatter).
    if (roughness > 0.0) {
        vec2 q = p * 0.45;
        float n0 = valueNoise(q);
        vec2 ng = vec2(valueNoise(q + vec2(0.7, 0.0)) - n0, valueNoise(q + vec2(0.0, 0.7)) - n0);
        gradBump += ng * roughness * 1.6;
    }
#endif
    gradH += gradBump;

    vec3 N = normalize(vec3(-gradH, 1.0));
    float frost = clamp(blurAmount + roughness * 0.35, 0.0, 1.0);
    // The bevel stays clearer than the interior: light crossing the steep rim travels a short
    // path and is bent strongly, so frosted glass still shows crisp, lensed content at its
    // edge. This is what makes a frosted panel read as a thick glass slab, not a blur overlay.
    // The Apple model (rimProfile) frosts evenly up to the edge, as measured.
    float frostHere = frost * mix(mix(0.28, 1.0, smoothstep(0.0, 1.0, s)), 1.0, clamp(rimProfile, 0.0, 1.0));
    float edgeW = 1.0 - smoothstep(0.0, max(bz, 8.0), t);   // bevel weight

#if JG_QUALITY >= 1
    // Thin-prism refraction: a surface tilted with slope m deviates light by about
    // (n - 1) * m, and the glass floats `thickness` px above the content, so the content
    // under a rim point appears shifted by (n - 1) * m * thickness, pulled from the interior.
    // Linear in the slope (no saturation), so the whole bevel band visibly bends what is
    // behind it, strongest at the edge. Keep in sync with Geometry::displacementAt.
    float prism = (max(ior, 1.0) - 1.0) * thick * refraction;
    float dmax = 2.5 * max(thick, 1.0);
    vec2 disp = gradH * prism;
    vec2 dispP = vec2(0.0);
    float dl = length(disp);
    if (dl > dmax)
        disp *= dmax / dl;
    // Measured profile (retro7/liquid-glass-windows, MIT): an inward push along the edge normal
    // that is largest at the edge and gone one bezel width in. At about two bezel widths the
    // rim band shows a mirror image of the content just inside it, the signature of the real
    // material along iOS 27 tab bars. The press bulge is added unchanged.
    if (rimProfile > 0.0) {
        dispP = -n2 * (2.0 * refraction * bz * pow(1.0 - s, RIM_FALLOFF) * presence);
        vec2 db = gradBump * prism;
        float dbl = length(db);
        if (dbl > dmax)
            db *= dmax / dbl;
        disp = mix(disp, dispP + db, clamp(rimProfile, 0.0, 1.0));
    }
    // Interior lens magnification toward the (merged) shape centre.
    disp += (centre - p) * magnification * smoothstep(0.0, bz, t) * presence;

    vec3 col;
#if JG_QUALITY >= 2
    // Chromatic aberration: red and blue are split along the surface normal, strongest in
    // the bevel and zero on the flat interior (N.xy = 0).
    vec2 caD = N.xy * dispersion * 36.0 * (edgeW * 0.7 + 0.3);
    // Lateral chromatic aberration across the body: like a real lens, the colour split also
    // grows with distance from the optical centre, so the whole element fringes, not only
    // its rim (where the normal term above dominates).
    // Capped at 80 px of lever arm so tall panels (sidebars) fringe evenly instead of
    // splitting into separate colour copies at their far ends.
    vec2 fromC = p - centre;
    float lc = length(fromC);
    caD += fromC / max(lc, 1.0) * min(lc, 80.0) * dispersion * 0.3 * presence;
    // Apple model: the colours are spread along the rim displacement only (red bent a little
    // less, blue a little more), so the fringe sits on the edge and the middle stays clean.
    caD = mix(caD, -dispP * dispersion, clamp(rimProfile, 0.0, 1.0));
    if (dispersion > 0.001) {
        col.r = sampleBackdrop(toUv(p + disp + caD), frostHere).r;
        col.g = sampleBackdrop(toUv(p + disp), frostHere).g;
        col.b = sampleBackdrop(toUv(p + disp - caD), frostHere).b;
    } else {
        col = sampleBackdrop(toUv(p + disp), frostHere);
    }
#else
    col = sampleBackdrop(toUv(p + disp), frostHere);
#endif
#else
    // Fallback: plain frosted backdrop, no displacement.
    vec2 disp = vec2(0.0);
    vec3 col = sampleBackdrop(toUv(p), max(frost, 0.6));
#endif

    col = adjustColour(col);

    // Adaptive luminance: read the average brightness behind the glass from the widest
    // blur level and push the material the opposite way for legibility.
    float bgLum = dot(texture(wideTex, toUv(effectSize * 0.5)).rgb, LUMA);
    float localLum = dot(texture(wideTex, toUv(p)).rgb, LUMA);
    float lumMix = mix(bgLum, localLum, 0.5);
    col -= (lumMix - 0.45) * adaptivity * 0.22;

    // Frosted fill (opaque part of the material) and transparency.
    vec3 fillBase = texture(wideTex, toUv(p)).rgb;
    vec3 fill = mix(fillBase, vec3(lumMix > 0.5 ? 0.92 : 0.16), 0.45);
    col = mix(fill, col, transparency);

    // Tint keeps luminance structure (glass tinted, not painted).
    float l = dot(col, LUMA);
    vec3 tinted = mix(col, tint.rgb * (0.35 + 0.9 * l), tint.a);
    if (tintLayer > 0.0) {
        // Flat translucent layer mixed in display space, like a UI compositor (fitted to the
        // iOS 27 dark tab bar: 72 % of an sRGB grey of 0.124). A touch more over backdrops that
        // fight the labels: dark glass (light labels) over bright content and vice versa.
        float lumLin = dot(pow(col, vec3(2.2)), LUMA);
        float pol = smoothstep(0.65, 0.35, dot(tint.rgb, LUMA)); // 1 = dark glass
        float need = mix(smoothstep(0.70, 0.08, lumLin), smoothstep(0.12, 0.80, lumLin), pol);
        float amt = tint.a * mix(0.85, 1.0, pol) * (1.0 + 0.12 * need);
        vec3 layer = mix(col, tint.rgb, min(amt, 0.94));
        tinted = mix(tinted, layer, clamp(tintLayer, 0.0, 1.0));
    }
    col = tinted;

    // ------------------------------------------------------------ lighting
    // Model after ybouane/liquidglass (MIT): the glass is mostly the clean refracted content,
    // slightly brightened with depth, a soft Fresnel whitening (max 20 %), a faint top-biased
    // 1.5 px inner stroke and optional multi-light Blinn-Phong specular. No glow bands.
    float ang = radians(lightAngle);
    vec2 L2 = vec2(cos(ang), sin(ang));              // screen space, y down; -135 = top-left
    float dn = dot(n2, L2);
    float depthW = smoothstep(0.0, bz, t);
    float rim = 1.0 - smoothstep(0.0, 1.5, t);       // for the debug view
    vec3 unlit = col;
    col *= 1.0 + 0.06 * depthW;
    // Rim shading: the steep bevel reflects less light toward the viewer, so the inner edge
    // reads slightly grey (strongest on the side away from the light). This keeps glass
    // defined over white content instead of washing out.
    float bevelW = (1.0 - h);
    col *= 1.0 - 0.12 * bevelW * bevelW * (0.55 + 0.45 * max(-dn, 0.0));

    float fres = pow(1.0 - abs(N.z), 4.0) * fresnel;
    vec3 V = vec3(0.0, 0.0, 1.0);
    vec3 L1 = normalize(vec3(L2 * 0.8, 1.0));
    vec3 La = normalize(vec3(-L2 * 0.58, 1.0));
    vec3 L3 = normalize(vec3(L2 * 0.3, 1.0));
    vec3 L4 = normalize(vec3(L2 * 0.9, 0.4));
    float spec = pow(max(dot(N, normalize(L1 + V)), 0.0), 90.0)
               + pow(max(dot(N, normalize(La + V)), 0.0), 50.0) * 0.3
               + pow(max(dot(N, L3), 0.0), 6.0) * 0.1
               + pow(max(dot(N, normalize(L4 + V)), 0.0), 120.0) * 0.6;
    spec *= specular * 0.35;
    // Crisp rim highlight, as on iOS / macOS: a thin bright line along the edge, strongest
    // where the outline faces the light, faint on the opposite side. No glow band.
    float rimLine = 1.0 - smoothstep(0.0, 1.0 + 0.6 / max(dpr, 0.5), t);
    spec += rimLine * specular * (0.10 + 0.75 * pow(max(dn, 0.0), 2.0) + 0.30 * pow(max(-dn, 0.0), 2.0));

    float edgeHL = 0.05 + 0.25 * specular;
    float stroke = smoothstep(1.0, 1.5, t) * (1.0 - smoothstep(2.5, 3.0, t));
    stroke *= 0.4 + 0.6 * (0.5 + 0.5 * dn);
    float rimHL = edgeW * edgeHL * 0.22;
    float innerGlow = (1.0 - smoothstep(0.0, 5.0, t)) * edgeHL * 0.15;
    float envRefl = (0.5 - N.y * 0.5) * fres * 0.08;
    col += vec3(spec + rimHL + innerGlow + stroke * edgeHL * 0.55 + envRefl);
    col = mix(col, vec3(1.0), clamp(fres * 0.2, 0.0, 1.0));

    if (hairline > 0.0) {
        // Measured edge light (retro7/liquid-glass-windows, MIT): a hairline on the outermost
        // pixel that fades within about 2 px, equally bright on the sides facing towards and
        // away from the light (two opposite highlights), nothing where the edge runs along the
        // light; a faint sheen inside and a faint dark band about 3 px in that gives the edge
        // its thickness. Added in linear light (Qt blends in display space).
        float dirT = pow(abs(dn), 2.5);
        float hs = specular * 0.75;
        float u = 1.0 - s;
        vec3 lin = pow(max(unlit, 0.0), vec3(2.2));
        lin += hs * exp(-t / 0.7) * (0.02 + 0.60 * dirT);
        lin += hs * u * u * u * (0.015 + 0.042 * dirT);
        lin *= 1.0 - 0.08 * hs * clamp(1.0 - abs(t - 3.0) / 2.5, 0.0, 1.0) * (1.0 - dirT);
        col = mix(col, pow(max(lin, 0.0), vec3(1.0 / 2.2)), clamp(hairline, 0.0, 1.0));
    }

    // Touch illumination: the glass lights up softly under the press point.
    col += pressAmount * 0.10 * exp(-dot(dp, dp) / (2.0 * sigma * sigma * 1.5));
    col = clamp(col, 0.0, 1.0);

    // ------------------------------------------------------------ debug views
    if (debugView > 0.5) {
        if (debugView < 1.5)
            col = vec3(0.5 + disp / 60.0, 0.5);
        else if (debugView < 2.5)
            col = N * 0.5 + 0.5;
        else if (debugView < 3.5)
            col = vec3(h, h * (1.0 - rim), rim);
        else
            col = vec3(lumMix);
    }

    vec4 glass = vec4(col * coverage, coverage);
    fragColor = (glass + vec4(0.0, 0.0, 0.0, shadowA) * (1.0 - coverage)) * fade;
}
