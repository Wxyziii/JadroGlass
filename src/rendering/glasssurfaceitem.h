// SPDX-License-Identifier: MIT
// GlassSurfaceItem: base of every glass shape (GlassSurface, GlassContainer and all
// controls built on them). It resolves the shared backdrop and material and publishes
// `backdropRect`, the mapping from the effect's local space into the backdrop texture.
#pragma once

#include "materials/glassmaterial.h"

#include <QPointer>
#include <QQuickItem>
#include <QVector4D>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass {

class GlassBackdropItem;

class GlassSurfaceItem : public QQuickItem
{
    Q_OBJECT
    QML_NAMED_ELEMENT(GlassSurfaceBase)

    Q_PROPERTY(JadroGlass::GlassBackdropItem *backdrop READ backdrop WRITE setBackdrop NOTIFY backdropChanged)
    Q_PROPERTY(JadroGlass::GlassBackdropItem *activeBackdrop READ activeBackdrop NOTIFY activeBackdropChanged)
    Q_PROPERTY(JadroGlass::GlassMaterial *material READ material WRITE setMaterial NOTIFY materialChanged)
    Q_PROPERTY(JadroGlass::GlassMaterial *activeMaterial READ activeMaterial NOTIFY materialChanged)
    Q_PROPERTY(qreal effectMargin READ effectMargin WRITE setEffectMargin NOTIFY effectMarginChanged)
    Q_PROPERTY(QVector4D backdropRect READ backdropRect NOTIFY backdropRectChanged)
    Q_PROPERTY(bool backdropValid READ backdropValid NOTIFY backdropRectChanged)
    Q_PROPERTY(qreal devicePixelRatio READ devicePixelRatio NOTIFY backdropRectChanged)
    // Average luminance (0..1) of the content directly behind this surface, measured from a
    // tiny snapshot of the backdrop source. -1 until the first measurement.
    Q_PROPERTY(qreal backdropLuminance READ backdropLuminance NOTIFY backdropLuminanceChanged)
    // True over light content (with hysteresis, so glyphs do not flicker at the threshold).
    // Small glass elements flip their glyphs to dark ink when this is set, as on iOS/macOS.
    Q_PROPERTY(bool onLightBackdrop READ onLightBackdrop NOTIFY onLightBackdropChanged)

public:
    explicit GlassSurfaceItem(QQuickItem *parent = nullptr);
    ~GlassSurfaceItem() override;

    GlassBackdropItem *backdrop() const { return m_backdrop; }
    void setBackdrop(GlassBackdropItem *b);
    GlassBackdropItem *activeBackdrop() const { return m_active; }

    GlassMaterial *material() const { return m_material; }
    void setMaterial(GlassMaterial *m);
    GlassMaterial *activeMaterial() const;

    qreal effectMargin() const { return m_effectMargin; }
    void setEffectMargin(qreal m);

    QVector4D backdropRect() const { return m_backdropRect; }
    bool backdropValid() const { return m_backdropValid; }
    qreal devicePixelRatio() const { return m_dpr; }

    // The rectangle the shader effect covers, in this item's coordinates.
    QRectF effectRect() const;
    // Called by the backdrop with the effect rect mapped into capture-texture UV space.
    void setBackdropMapping(const QVector4D &uv, qreal dpr);
    void invalidateMapping();
    qreal backdropLuminance() const { return m_luminance; }
    bool onLightBackdrop() const { return m_onLight; }
    void setBackdropLuminance(qreal l);

Q_SIGNALS:
    void backdropChanged();
    void activeBackdropChanged();
    void materialChanged();
    void effectMarginChanged();
    void backdropRectChanged();
    void backdropLuminanceChanged();
    void onLightBackdropChanged();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    void componentComplete() override;

private:
    void resolveBackdrop();

    QPointer<GlassBackdropItem> m_backdrop;
    QPointer<GlassBackdropItem> m_active;
    QPointer<GlassMaterial> m_material;
    QMetaObject::Connection m_engineConnection;
    QVector4D m_backdropRect{0, 0, 1, 1};
    qreal m_effectMargin = 32;
    qreal m_dpr = 1.0;
    bool m_backdropValid = false;
    qreal m_luminance = -1;
    bool m_onLight = false;
};

} // namespace JadroGlass
