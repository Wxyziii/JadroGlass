// SPDX-License-Identifier: MIT
#include "glassmaterial.h"

#include <QMetaEnum>
#include <algorithm>
#include <cmath>

namespace JadroGlass {

namespace {

// Order must match GlassMaterial::Param.
constexpr std::array<ParameterInfo, GlassMaterial::ParamCount> kParams{{
    {"refraction", "Refraction strength", "Optics", 0.0, 2.0, 0.85, 0.01, "",
     "Scales the optical displacement computed from Snell's law."},
    {"refractiveIndex", "Refractive index", "Optics", 1.0, 2.4, 1.5, 0.01, "",
     "Index of refraction n of the glass (air = 1.0, crown glass = 1.52)."},
    {"thickness", "Glass thickness", "Optics", 0.0, 120.0, 36.0, 0.5, "px",
     "Height of the glass slab above the backdrop; deeper glass displaces further."},
    {"bezelWidth", "Bezel width", "Optics", 2.0, 80.0, 40.0, 0.5, "px",
     "Width of the curved rim where the surface slopes down to the edge."},
    {"edgeCurvature", "Edge curvature", "Optics", 0.0, 1.0, 0.0, 0.01, "",
     "Shape of the rim profile: 0 = soft circular, 1 = steep squircle."},
    {"magnification", "Magnification", "Optics", 0.0, 0.5, 0.02, 0.005, "",
     "Lens magnification of the flat interior."},
    {"dispersion", "Chromatic dispersion", "Optics", 0.0, 1.0, 0.02, 0.01, "",
     "Per-channel spread of the refraction (Abbe-number style colour fringing)."},
    {"blur", "Background blur", "Surface", 0.0, 1.0, 0.0, 0.01, "",
     "Frost: 0 samples the sharp backdrop, 1 the widest blur level."},
    {"roughness", "Surface roughness", "Surface", 0.0, 1.0, 0.0, 0.01, "",
     "Micro-surface scatter; adds blur and breaks up reflections."},
    {"transparency", "Transparency", "Surface", 0.0, 1.0, 1.0, 0.01, "",
     "How much refracted backdrop shows through versus the frosted fill."},
    {"opacity", "Opacity", "Surface", 0.0, 1.0, 1.0, 0.01, "",
     "Overall opacity of the material (including highlights)."},
    {"shadow", "Shadow", "Surface", 0.0, 1.0, 0.5, 0.01, "",
     "Elevation shadow (tight ambient + soft key light from above) that lifts the glass off the content."},
    {"specular", "Specular intensity", "Lighting", 0.0, 2.0, 0.6, 0.01, "",
     "Brightness of the rim and glossy highlights."},
    {"fresnel", "Fresnel intensity", "Lighting", 0.0, 2.0, 1.0, 0.01, "",
     "Strength of the angle-dependent edge reflection (Schlick approximation)."},
    {"lightAngle", "Light angle", "Lighting", -180.0, 180.0, -135.0, 1.0, "deg",
     "Direction the key light comes from, in screen space (-135 = top-left)."},
    {"tintAmount", "Tint", "Color", 0.0, 1.0, 0.0, 0.01, "",
     "How strongly the tint colour is applied."},
    {"adaptivity", "Adaptive luminance", "Color", 0.0, 1.0, 0.0, 0.01, "",
     "Shifts the glass toward the opposite luminance of the content behind it."},
    {"contrast", "Contrast", "Color", 0.0, 2.0, 1.0, 0.01, "",
     "Contrast of the content seen through the glass."},
    {"saturation", "Saturation", "Color", 0.0, 2.0, 1.0, 0.01, "",
     "Colour saturation of the content seen through the glass."},
    {"springStiffness", "Spring stiffness", "Motion", 10.0, 1500.0, 320.0, 1.0, "",
     "Stiffness k of the elastic spring used for press, morph and layout motion."},
    {"springDamping", "Spring damping", "Motion", 1.0, 80.0, 24.0, 0.1, "",
     "Damping c of the spring; c = 2*sqrt(k) is critically damped."},
    // Apple model blends. Each goes from the original JadroGlass model (0) to the model
    // measured against iOS 27 recordings by retro7/liquid-glass-windows (MIT) (1).
    {"rimProfile", "Rim profile", "Optics", 0.0, 1.0, 1.0, 0.01, "",
     "0 = thin-prism rim refraction, 1 = measured profile that mirrors the content just inside the rim."},
    {"cornerSmoothing", "Corner smoothing", "Optics", 0.0, 1.0, 1.0, 0.01, "",
     "0 = circular corners, 1 = superellipse (n = 3) continuous corners like Apple's."},
    {"hairline", "Hairline edge light", "Lighting", 0.0, 1.0, 1.0, 0.01, "",
     "0 = lobes, Fresnel and inner stroke, 1 = measured 1 px hairline with two opposite highlights."},
    {"tintLayer", "Flat tint layer", "Color", 0.0, 1.0, 1.0, 0.01, "",
     "0 = luminance-preserving tint, 1 = flat translucent layer mixed in display space (iOS 27)."},
}};

struct VariantBaseline {
    GlassMaterial::Param param;
    double value;
};

// "Clear": maximal see-through, strong lensing (Apple's .clear variant is meant for
// media-rich backdrops). "Regular": frosted, adaptive and more legible.
// Clear: the defaults (pure refracted content, after ybouane/liquidglass's look).
// Both variants follow the iOS 27 measurements of retro7/liquid-glass-windows (MIT): a narrow
// rim (about 12 px) whose refraction mirrors the content just inside it, and a hairline edge
// light with two opposite highlights on a vertical axis (light from straight above).
constexpr VariantBaseline kClear[] = {
    {GlassMaterial::Blur, 0.0}, {GlassMaterial::Transparency, 1.0}, {GlassMaterial::Adaptivity, 0.0},
    {GlassMaterial::Refraction, 1.0}, {GlassMaterial::BezelWidth, 12.0}, {GlassMaterial::LightAngle, -90.0},
};
// Regular: the system default on iOS / macOS. Frosted interior (the bevel stays clear and
// lenses sharply), gentle adaptive luminance, no visible colour fringing. Frost 0.32 and
// saturation 1.35 are the values fitted to the iOS 27 tab bar.
constexpr VariantBaseline kRegular[] = {
    {GlassMaterial::Blur, 0.32}, {GlassMaterial::Transparency, 0.94}, {GlassMaterial::Adaptivity, 0.35},
    {GlassMaterial::Saturation, 1.35}, {GlassMaterial::Dispersion, 0.0}, {GlassMaterial::Magnification, 0.02},
    {GlassMaterial::Refraction, 1.0}, {GlassMaterial::BezelWidth, 12.0}, {GlassMaterial::LightAngle, -90.0},
};

} // namespace

GlassMaterial::GlassMaterial(QObject *parent)
    : QObject(parent)
{
    for (int i = 0; i < ParamCount; ++i)
        m_values[i] = kParams[i].defaultValue;
}

std::span<const ParameterInfo> GlassMaterial::parameters()
{
    return {kParams.data(), kParams.size()};
}

const ParameterInfo &GlassMaterial::info(Param p)
{
    return kParams[p];
}

int GlassMaterial::indexOf(QStringView key)
{
    for (int i = 0; i < ParamCount; ++i)
        if (key == QLatin1StringView(kParams[i].key))
            return i;
    return -1;
}

bool GlassMaterial::setValue(Param p, qreal v)
{
    if (p < 0 || p >= ParamCount)
        return false;
    const ParameterInfo &pi = kParams[p];
    bool clean = true;
    if (!std::isfinite(v)) {
        v = pi.defaultValue;
        clean = false;
    } else if (v < pi.minimum || v > pi.maximum) {
        v = std::clamp(v, pi.minimum, pi.maximum);
        clean = false;
    }
    if (m_values[p] != v) {
        m_values[p] = v;
        if (m_variant != Variant::Custom && m_batch == 0) {
            m_variant = Variant::Custom;
        }
        notify();
    }
    return clean;
}

void GlassMaterial::setVariant(Variant v)
{
    if (v == Variant::Custom) {
        if (m_variant != v) {
            m_variant = v;
            notify();
        }
        return;
    }
    applyVariant(v);
}

void GlassMaterial::setTint(const QColor &c)
{
    if (!c.isValid() || c == m_tint)
        return;
    m_tint = c;
    notify();
}

QVector4D GlassMaterial::tintVector() const
{
    return {float(m_tint.redF()), float(m_tint.greenF()), float(m_tint.blueF()),
            float(m_values[TintAmount] * m_tint.alphaF())};
}

void GlassMaterial::notify()
{
    if (m_batch > 0) {
        m_pending = true;
        return;
    }
    Q_EMIT changed();
}

void GlassMaterial::endBatch()
{
    if (--m_batch == 0 && m_pending) {
        m_pending = false;
        Q_EMIT changed();
    }
}

void GlassMaterial::reset()
{
    beginBatch();
    for (int i = 0; i < ParamCount; ++i)
        setValue(Param(i), kParams[i].defaultValue);
    setTint(QColor(255, 255, 255));
    m_variant = Variant::Clear;
    m_pending = true;
    endBatch();
}

void GlassMaterial::applyVariant(Variant v)
{
    if (v == Variant::Custom)
        return;
    beginBatch();
    for (int i = 0; i < ParamCount; ++i)
        setValue(Param(i), kParams[i].defaultValue);
    const auto apply = [this](const auto &table) {
        for (const auto &b : table)
            setValue(b.param, b.value);
    };
    if (v == Variant::Clear)
        apply(kClear);
    else
        apply(kRegular);
    m_variant = v;
    m_pending = true;
    endBatch();
}

void GlassMaterial::copyFrom(const GlassMaterial *other)
{
    if (!other || other == this)
        return;
    beginBatch();
    for (int i = 0; i < ParamCount; ++i)
        setValue(Param(i), other->m_values[i]);
    setTint(other->m_tint);
    m_variant = other->m_variant;
    m_pending = true;
    endBatch();
}

QVariantMap GlassMaterial::toVariantMap() const
{
    QVariantMap map;
    for (int i = 0; i < ParamCount; ++i)
        map.insert(QString::fromLatin1(kParams[i].key), m_values[i]);
    map.insert(QStringLiteral("tint"), m_tint.name(QColor::HexArgb));
    map.insert(QStringLiteral("variant"),
               QString::fromLatin1(QMetaEnum::fromType<Variant>().valueToKey(int(m_variant))));
    return map;
}

QStringList GlassMaterial::validate(const QVariantMap &map)
{
    QStringList issues;
    for (auto it = map.cbegin(); it != map.cend(); ++it) {
        const QString &key = it.key();
        if (key == u"tint") {
            if (!QColor::isValidColorName(it.value().toString()))
                issues << QStringLiteral("tint: '%1' is not a valid colour").arg(it.value().toString());
            continue;
        }
        if (key == u"variant") {
            bool ok = false;
            QMetaEnum::fromType<Variant>().keyToValue(it.value().toString().toLatin1().constData(), &ok);
            if (!ok)
                issues << QStringLiteral("variant: unknown value '%1'").arg(it.value().toString());
            continue;
        }
        const int idx = indexOf(key);
        if (idx < 0) {
            issues << QStringLiteral("%1: unknown parameter").arg(key);
            continue;
        }
        bool ok = false;
        const double v = it.value().toDouble(&ok);
        const ParameterInfo &pi = kParams[idx];
        if (!ok || !std::isfinite(v))
            issues << QStringLiteral("%1: not a number").arg(key);
        else if (v < pi.minimum || v > pi.maximum)
            issues << QStringLiteral("%1: %2 outside [%3, %4]").arg(key).arg(v).arg(pi.minimum).arg(pi.maximum);
    }
    return issues;
}

QStringList GlassMaterial::fromVariantMap(const QVariantMap &map)
{
    const QStringList issues = validate(map);
    beginBatch();
    Variant variant = Variant::Custom;
    for (auto it = map.cbegin(); it != map.cend(); ++it) {
        const QString &key = it.key();
        if (key == u"tint") {
            const QColor c = QColor::fromString(it.value().toString());
            if (c.isValid())
                setTint(c);
        } else if (key == u"variant") {
            bool ok = false;
            const int v = QMetaEnum::fromType<Variant>().keyToValue(it.value().toString().toLatin1().constData(), &ok);
            if (ok)
                variant = Variant(v);
        } else if (const int idx = indexOf(key); idx >= 0) {
            bool ok = false;
            const double v = it.value().toDouble(&ok);
            if (ok)
                setValue(Param(idx), v);
        }
    }
    m_variant = variant;
    m_pending = true;
    endBatch();
    return issues;
}

QVariantList GlassMaterial::parameterInfo() const
{
    QVariantList list;
    for (const auto &p : kParams) {
        list.append(QVariantMap{
            {QStringLiteral("key"), QString::fromLatin1(p.key)},
            {QStringLiteral("label"), QString::fromLatin1(p.label)},
            {QStringLiteral("group"), QString::fromLatin1(p.group)},
            {QStringLiteral("minimum"), p.minimum},
            {QStringLiteral("maximum"), p.maximum},
            {QStringLiteral("defaultValue"), p.defaultValue},
            {QStringLiteral("step"), p.step},
            {QStringLiteral("unit"), QString::fromLatin1(p.unit)},
            {QStringLiteral("summary"), QString::fromLatin1(p.summary)},
        });
    }
    return list;
}

qreal GlassMaterial::get(const QString &key) const
{
    const int idx = indexOf(key);
    return idx < 0 ? qQNaN() : m_values[idx];
}

bool GlassMaterial::set(const QString &key, qreal v)
{
    const int idx = indexOf(key);
    if (idx < 0)
        return false;
    return setValue(Param(idx), v);
}

} // namespace JadroGlass
