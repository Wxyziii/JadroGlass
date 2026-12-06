// SPDX-License-Identifier: MIT
// CPU reference implementation of the geometry and optics evaluated by shaders/glass.frag.
//
// The functions here are kept numerically identical to the GLSL so that tests can predict
// what the GPU should produce (e.g. how far an edge must be displaced) and the Glass Lab
// can plot the surface profile. If you change one, change both (tests/tst_geometry.cpp
// checks the invariants; tests/tst_rendering.cpp checks GPU output against these values).
#pragma once

#include <QObject>
#include <QPointF>
#include <QSizeF>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass::Geometry {

// Signed distance from p to a rounded box centred at the origin with half-size b and
// corner radius r (negative inside). Radius is clamped to the box. The corner is a
// superellipse with exponent n (2 = circular arc, 3 = close to Apple's continuous corner);
// the shader uses n = 2 + cornerSmoothing. n eases back to 2 as r reaches the half size,
// so circles and capsules keep round ends.
double sdRoundBox(QPointF p, QSizeF halfSize, double r, double n = 2.0);
// Corner exponent for the cornerSmoothing material parameter: mix(2, 3, v).
double cornerExponent(double cornerSmoothing);
// Polynomial smooth minimum (Inigo Quilez). k = blend width in pixels; k <= 0 is min().
double smoothMin(double a, double b, double k);

struct OpticsParams {
    double thickness = 28;      // px
    double bezelWidth = 22;     // px
    double edgeCurvature = 0.55;
    double refractiveIndex = 1.5;
    double refraction = 1.0;    // strength multiplier
    // 0 = thin-prism model, 1 = measured profile (retro7/liquid-glass-windows, MIT):
    // 2 * refraction * bezel * (1 - t / bezel)^1.35. Values in between blend linearly.
    double rimProfile = 0.0;
};

// Falloff exponent of the measured rim profile (shader: RIM_FALLOFF).
inline constexpr double kRimFalloff = 1.35;

// Rim profile exponent used by the shader: k = mix(2, 6, curvature).
double profileExponent(double curvature);
// Normalized surface height at s = t / bezel in [0, 1] (0 at the edge, 1 where flat).
double profileHeight(double s, double k);
// d(profileHeight)/ds.
double profileSlope(double s, double k);
// Inward displacement (px) of the background sample at distance t (px) inside the edge.
double displacementAt(double t, const OpticsParams &p);
// Schlick Fresnel reflectance for the surface normal at distance t.
double fresnelAt(double t, const OpticsParams &p);

} // namespace JadroGlass::Geometry

namespace JadroGlass {

// QML access to the optics reference (Glass Lab plots).
class GlassOptics : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    using QObject::QObject;
    Q_INVOKABLE double displacementAt(double t, double thickness, double bezel, double curvature,
                                      double ior, double refraction, double rimProfile = 0.0) const;
    Q_INVOKABLE double heightAt(double t, double bezel, double curvature) const;
    // Sampled profile: list of {t, height, displacement, fresnel} from the edge inward.
    Q_INVOKABLE QVariantList profile(double thickness, double bezel, double curvature, double ior,
                                     double refraction, int samples, double rimProfile = 0.0) const;
};

} // namespace JadroGlass
