// SPDX-License-Identifier: MIT
#include "glassgeometry.h"

#include <algorithm>
#include <cmath>

namespace JadroGlass::Geometry {

namespace {
// Must match the constants in shaders/glass.frag.
constexpr double kMinS = 0.002;
constexpr double kMaxSlope = 40.0;
} // namespace

double sdRoundBox(QPointF p, QSizeF halfSize, double r, double n)
{
    const double minHalf = std::min(halfSize.width(), halfSize.height());
    r = std::clamp(r, 0.0, minHalf);
    // Circles and capsule ends stay round (shader: smoothstep(0.8, 1.0, r / min half size)).
    const double x = std::clamp((r / std::max(minHalf, 1e-4) - 0.8) / 0.2, 0.0, 1.0);
    n += (2.0 - n) * x * x * (3.0 - 2.0 * x);
    const double qx = std::abs(p.x()) - halfSize.width() + r;
    const double qy = std::abs(p.y()) - halfSize.height() + r;
    const double ox = std::max(qx, 0.0), oy = std::max(qy, 0.0);
    double l = std::sqrt(ox * ox + oy * oy);
    if (n > 2.001 && ox > 0 && oy > 0)
        l = std::pow(std::pow(ox, n) + std::pow(oy, n), 1.0 / n);
    return l + std::min(std::max(qx, qy), 0.0) - r;
}

double cornerExponent(double cornerSmoothing)
{
    return 2.0 + std::clamp(cornerSmoothing, 0.0, 1.0);
}

double smoothMin(double a, double b, double k)
{
    if (k <= 0)
        return std::min(a, b);
    const double h = std::max(k - std::abs(a - b), 0.0) / k;
    return std::min(a, b) - h * h * k * 0.25;
}

double profileExponent(double curvature)
{
    return 2.0 + 4.0 * std::clamp(curvature, 0.0, 1.0);
}

double profileHeight(double s, double k)
{
    s = std::clamp(s, 0.0, 1.0);
    return std::pow(1.0 - std::pow(1.0 - s, k), 1.0 / k);
}

double profileSlope(double s, double k)
{
    s = std::clamp(s, kMinS, 1.0);
    const double a = std::pow(1.0 - s, k - 1.0);
    const double b = std::pow(std::max(1.0 - std::pow(1.0 - s, k), 1e-9), 1.0 / k - 1.0);
    return a * b;
}

double displacementAt(double t, const OpticsParams &p)
{
    if (t <= 0 || p.bezelWidth <= 0)
        return 0;
    const double k = profileExponent(p.edgeCurvature);
    const double s = std::clamp(t / p.bezelWidth, 0.0, 1.0);
    const double slope = std::min(p.thickness * profileSlope(s, k) / p.bezelWidth, kMaxSlope);
    // Thin-prism model (see glass.frag): deviation (n - 1) * slope over a gap of `thickness`.
    const double d = (std::max(p.refractiveIndex, 1.0) - 1.0) * slope * p.thickness * p.refraction;
    const double prism = std::min(d, 2.5 * std::max(p.thickness, 1.0));   // inward displacement, px
    const double w = std::clamp(p.rimProfile, 0.0, 1.0);
    if (w <= 0)
        return prism;
    // Measured profile (retro7/liquid-glass-windows, MIT); s is clamped like the shader's.
    const double sp = std::clamp(t / p.bezelWidth, kMinS, 1.0);
    const double profile = 2.0 * p.refraction * p.bezelWidth * std::pow(1.0 - sp, kRimFalloff);
    return prism + (profile - prism) * w;
}

double fresnelAt(double t, const OpticsParams &p)
{
    const double k = profileExponent(p.edgeCurvature);
    const double s = std::clamp(t / std::max(p.bezelWidth, 1e-6), 0.0, 1.0);
    const double slope = std::min(p.thickness * profileSlope(s, k) / std::max(p.bezelWidth, 1e-6), kMaxSlope);
    const double nz = 1.0 / std::sqrt(slope * slope + 1.0);
    const double f0 = std::pow((p.refractiveIndex - 1.0) / (p.refractiveIndex + 1.0), 2.0);
    return f0 + (1.0 - f0) * std::pow(1.0 - nz, 5.0);
}

} // namespace JadroGlass::Geometry

namespace JadroGlass {

double GlassOptics::displacementAt(double t, double thickness, double bezel, double curvature, double ior,
                                   double refraction, double rimProfile) const
{
    return Geometry::displacementAt(t, {thickness, bezel, curvature, ior, refraction, rimProfile});
}

double GlassOptics::heightAt(double t, double bezel, double curvature) const
{
    return Geometry::profileHeight(t / std::max(bezel, 1e-6), Geometry::profileExponent(curvature));
}

QVariantList GlassOptics::profile(double thickness, double bezel, double curvature, double ior, double refraction,
                                  int samples, double rimProfile) const
{
    samples = std::clamp(samples, 2, 1024);
    const Geometry::OpticsParams p{thickness, bezel, curvature, ior, refraction, rimProfile};
    const double k = Geometry::profileExponent(curvature);
    QVariantList list;
    for (int i = 0; i < samples; ++i) {
        const double t = bezel * 1.25 * i / (samples - 1);
        list.append(QVariantMap{{QStringLiteral("t"), t},
                                {QStringLiteral("height"), thickness * Geometry::profileHeight(t / bezel, k)},
                                {QStringLiteral("displacement"), Geometry::displacementAt(t, p)},
                                {QStringLiteral("fresnel"), Geometry::fresnelAt(t, p)}});
    }
    return list;
}

} // namespace JadroGlass
