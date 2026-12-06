// SPDX-License-Identifier: MIT
// GlassMaterial: the optical and motion parameters of one Liquid Glass material.
//
// Every parameter has a documented range (see docs/material-parameters.md). Setters clamp
// to that range, so a material can never reach the shader in an invalid state; validate()
// reports what would have been clamped when loading untrusted data (presets, imports).
#pragma once

#include <QColor>
#include <QObject>
#include <QVariantMap>
#include <QVector4D>
#include <QtQml/qqmlregistration.h>
#include <array>
#include <span>

namespace JadroGlass {

struct ParameterInfo {
    const char *key;       // JSON / QML property name
    const char *label;     // human readable label
    const char *group;     // Optics, Surface, Lighting, Color, Motion
    double minimum;
    double maximum;
    double defaultValue;
    double step;
    const char *unit;      // "", "px", "deg", ...
    const char *summary;   // one-line description
};

class GlassMaterial : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Variant variant READ variant WRITE setVariant NOTIFY changed)

    // Optics
    Q_PROPERTY(qreal refraction READ refraction WRITE setRefraction NOTIFY changed)
    Q_PROPERTY(qreal refractiveIndex READ refractiveIndex WRITE setRefractiveIndex NOTIFY changed)
    Q_PROPERTY(qreal thickness READ thickness WRITE setThickness NOTIFY changed)
    Q_PROPERTY(qreal bezelWidth READ bezelWidth WRITE setBezelWidth NOTIFY changed)
    Q_PROPERTY(qreal edgeCurvature READ edgeCurvature WRITE setEdgeCurvature NOTIFY changed)
    Q_PROPERTY(qreal magnification READ magnification WRITE setMagnification NOTIFY changed)
    Q_PROPERTY(qreal dispersion READ dispersion WRITE setDispersion NOTIFY changed)
    // Surface
    Q_PROPERTY(qreal blur READ blur WRITE setBlur NOTIFY changed)
    Q_PROPERTY(qreal roughness READ roughness WRITE setRoughness NOTIFY changed)
    Q_PROPERTY(qreal transparency READ transparency WRITE setTransparency NOTIFY changed)
    Q_PROPERTY(qreal opacity READ opacity WRITE setOpacity NOTIFY changed)
    Q_PROPERTY(qreal shadow READ shadow WRITE setShadow NOTIFY changed)
    // Lighting
    Q_PROPERTY(qreal specular READ specular WRITE setSpecular NOTIFY changed)
    Q_PROPERTY(qreal fresnel READ fresnel WRITE setFresnel NOTIFY changed)
    Q_PROPERTY(qreal lightAngle READ lightAngle WRITE setLightAngle NOTIFY changed)
    // Color
    Q_PROPERTY(QColor tint READ tint WRITE setTint NOTIFY changed)
    Q_PROPERTY(qreal tintAmount READ tintAmount WRITE setTintAmount NOTIFY changed)
    Q_PROPERTY(qreal adaptivity READ adaptivity WRITE setAdaptivity NOTIFY changed)
    Q_PROPERTY(qreal contrast READ contrast WRITE setContrast NOTIFY changed)
    Q_PROPERTY(qreal saturation READ saturation WRITE setSaturation NOTIFY changed)
    // Motion
    Q_PROPERTY(qreal springStiffness READ springStiffness WRITE setSpringStiffness NOTIFY changed)
    Q_PROPERTY(qreal springDamping READ springDamping WRITE setSpringDamping NOTIFY changed)
    // Apple model blends (0 = original JadroGlass model, 1 = measured iOS 27 model; see
    // docs/design-specification.md, after retro7/liquid-glass-windows, MIT)
    Q_PROPERTY(qreal rimProfile READ rimProfile WRITE setRimProfile NOTIFY changed)
    Q_PROPERTY(qreal cornerSmoothing READ cornerSmoothing WRITE setCornerSmoothing NOTIFY changed)
    Q_PROPERTY(qreal hairline READ hairline WRITE setHairline NOTIFY changed)
    Q_PROPERTY(qreal tintLayer READ tintLayer WRITE setTintLayer NOTIFY changed)

    // Convenience for the shader: tint as premultiplied-free vec4 (rgb, amount).
    Q_PROPERTY(QVector4D tintVector READ tintVector NOTIFY changed)

public:
    enum class Variant { Clear, Regular, Custom };
    Q_ENUM(Variant)

    enum Param {
        Refraction, RefractiveIndex, Thickness, BezelWidth, EdgeCurvature, Magnification, Dispersion,
        Blur, Roughness, Transparency, Opacity, Shadow,
        Specular, Fresnel, LightAngle,
        TintAmount, Adaptivity, Contrast, Saturation,
        SpringStiffness, SpringDamping,
        // Appended (not grouped) so the indices of the original parameters stay stable.
        RimProfile, CornerSmoothing, Hairline, TintLayer,
        ParamCount
    };
    Q_ENUM(Param)

    explicit GlassMaterial(QObject *parent = nullptr);

    static std::span<const ParameterInfo> parameters();
    static const ParameterInfo &info(Param p);
    static int indexOf(QStringView key);

    qreal value(Param p) const { return m_values[p]; }
    bool setValue(Param p, qreal v);   // returns false if v had to be clamped or was NaN

    Variant variant() const { return m_variant; }
    void setVariant(Variant v);

    qreal refraction() const { return m_values[Refraction]; }
    qreal refractiveIndex() const { return m_values[RefractiveIndex]; }
    qreal thickness() const { return m_values[Thickness]; }
    qreal bezelWidth() const { return m_values[BezelWidth]; }
    qreal edgeCurvature() const { return m_values[EdgeCurvature]; }
    qreal magnification() const { return m_values[Magnification]; }
    qreal dispersion() const { return m_values[Dispersion]; }
    qreal blur() const { return m_values[Blur]; }
    qreal roughness() const { return m_values[Roughness]; }
    qreal transparency() const { return m_values[Transparency]; }
    qreal opacity() const { return m_values[Opacity]; }
    qreal shadow() const { return m_values[Shadow]; }
    qreal specular() const { return m_values[Specular]; }
    qreal fresnel() const { return m_values[Fresnel]; }
    qreal lightAngle() const { return m_values[LightAngle]; }
    qreal tintAmount() const { return m_values[TintAmount]; }
    qreal adaptivity() const { return m_values[Adaptivity]; }
    qreal contrast() const { return m_values[Contrast]; }
    qreal saturation() const { return m_values[Saturation]; }
    qreal springStiffness() const { return m_values[SpringStiffness]; }
    qreal springDamping() const { return m_values[SpringDamping]; }
    qreal rimProfile() const { return m_values[RimProfile]; }
    qreal cornerSmoothing() const { return m_values[CornerSmoothing]; }
    qreal hairline() const { return m_values[Hairline]; }
    qreal tintLayer() const { return m_values[TintLayer]; }
    QColor tint() const { return m_tint; }
    QVector4D tintVector() const;

    void setRefraction(qreal v) { setValue(Refraction, v); }
    void setRefractiveIndex(qreal v) { setValue(RefractiveIndex, v); }
    void setThickness(qreal v) { setValue(Thickness, v); }
    void setBezelWidth(qreal v) { setValue(BezelWidth, v); }
    void setEdgeCurvature(qreal v) { setValue(EdgeCurvature, v); }
    void setMagnification(qreal v) { setValue(Magnification, v); }
    void setDispersion(qreal v) { setValue(Dispersion, v); }
    void setBlur(qreal v) { setValue(Blur, v); }
    void setRoughness(qreal v) { setValue(Roughness, v); }
    void setTransparency(qreal v) { setValue(Transparency, v); }
    void setOpacity(qreal v) { setValue(Opacity, v); }
    void setShadow(qreal v) { setValue(Shadow, v); }
    void setSpecular(qreal v) { setValue(Specular, v); }
    void setFresnel(qreal v) { setValue(Fresnel, v); }
    void setLightAngle(qreal v) { setValue(LightAngle, v); }
    void setTintAmount(qreal v) { setValue(TintAmount, v); }
    void setAdaptivity(qreal v) { setValue(Adaptivity, v); }
    void setContrast(qreal v) { setValue(Contrast, v); }
    void setSaturation(qreal v) { setValue(Saturation, v); }
    void setSpringStiffness(qreal v) { setValue(SpringStiffness, v); }
    void setSpringDamping(qreal v) { setValue(SpringDamping, v); }
    void setRimProfile(qreal v) { setValue(RimProfile, v); }
    void setCornerSmoothing(qreal v) { setValue(CornerSmoothing, v); }
    void setHairline(qreal v) { setValue(Hairline, v); }
    void setTintLayer(qreal v) { setValue(TintLayer, v); }
    void setTint(const QColor &c);

    // Scripting / serialization
    Q_INVOKABLE void reset();
    Q_INVOKABLE void applyVariant(Variant v);       // loads the Clear or Regular baseline
    Q_INVOKABLE void copyFrom(const GlassMaterial *other);
    Q_INVOKABLE QVariantMap toVariantMap() const;
    // Loads known keys; unknown keys and out-of-range values are reported in the return
    // value (empty list = clean load). Out-of-range values are clamped, never rejected.
    Q_INVOKABLE QStringList fromVariantMap(const QVariantMap &map);
    Q_INVOKABLE static QStringList validate(const QVariantMap &map);
    Q_INVOKABLE QVariantList parameterInfo() const;   // for building UIs
    Q_INVOKABLE qreal get(const QString &key) const;
    Q_INVOKABLE bool set(const QString &key, qreal v);

Q_SIGNALS:
    void changed();

private:
    void beginBatch() { ++m_batch; }
    void endBatch();
    void notify();

    std::array<qreal, ParamCount> m_values{};
    QColor m_tint{255, 255, 255};
    Variant m_variant = Variant::Clear;
    int m_batch = 0;
    bool m_pending = false;
};

} // namespace JadroGlass
