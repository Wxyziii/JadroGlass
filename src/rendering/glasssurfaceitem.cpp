// SPDX-License-Identifier: MIT
#include "glasssurfaceitem.h"

#include <cmath>

#include "glassbackdropitem.h"
#include "glassengine.h"

#include <QQuickWindow>

namespace JadroGlass {

GlassSurfaceItem::GlassSurfaceItem(QQuickItem *parent)
    : QQuickItem(parent)
{
    GlassEngine::surfaceCreated();
    m_engineConnection = connect(GlassEngine::instance(), &GlassEngine::backdropsChanged, this,
                                 &GlassSurfaceItem::resolveBackdrop);
}

GlassSurfaceItem::~GlassSurfaceItem()
{
    QObject::disconnect(m_engineConnection);
    if (m_active)
        m_active->unregisterSurface(this);
    GlassEngine::surfaceDestroyed();
}

void GlassSurfaceItem::componentComplete()
{
    QQuickItem::componentComplete();
    resolveBackdrop();
}

void GlassSurfaceItem::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemSceneChange || change == ItemParentHasChanged)
        resolveBackdrop();
    else if (change == ItemVisibleHasChanged && m_active)
        m_active->updateGeometry();
}

void GlassSurfaceItem::setBackdrop(GlassBackdropItem *b)
{
    if (m_backdrop == b)
        return;
    m_backdrop = b;
    Q_EMIT backdropChanged();
    resolveBackdrop();
}

void GlassSurfaceItem::resolveBackdrop()
{
    if (!isComponentComplete())
        return;
    GlassBackdropItem *next = m_backdrop ? m_backdrop.data() : GlassEngine::instance()->backdropFor(this);
    if (!window())
        next = nullptr;
    if (next == m_active)
        return;
    if (m_active)
        m_active->unregisterSurface(this);
    m_active = next;
    if (m_active)
        m_active->registerSurface(this);
    else
        invalidateMapping();
    Q_EMIT activeBackdropChanged();
}

void GlassSurfaceItem::setMaterial(GlassMaterial *m)
{
    if (m_material == m)
        return;
    m_material = m;
    Q_EMIT materialChanged();
}

GlassMaterial *GlassSurfaceItem::activeMaterial() const
{
    return m_material ? m_material.data() : GlassEngine::instance()->defaultMaterial();
}

void GlassSurfaceItem::setEffectMargin(qreal m)
{
    m = std::clamp<qreal>(m, 0, 256);
    if (qFuzzyCompare(m, m_effectMargin))
        return;
    m_effectMargin = m;
    Q_EMIT effectMarginChanged();
    if (m_active)
        m_active->updateGeometry();
}

QRectF GlassSurfaceItem::effectRect() const
{
    return QRectF(-m_effectMargin, -m_effectMargin, width() + 2 * m_effectMargin, height() + 2 * m_effectMargin);
}

void GlassSurfaceItem::setBackdropMapping(const QVector4D &uv, qreal dpr)
{
    if (m_backdropValid && uv == m_backdropRect && qFuzzyCompare(dpr, m_dpr))
        return;
    m_backdropRect = uv;
    m_dpr = dpr;
    m_backdropValid = true;
    Q_EMIT backdropRectChanged();
}

void GlassSurfaceItem::setBackdropLuminance(qreal l)
{
    if (std::abs(l - m_luminance) < 0.004)
        return;
    m_luminance = l;
    Q_EMIT backdropLuminanceChanged();
    // Hysteresis band 0.50 .. 0.62 (perceived luminance of the content behind the glass).
    const bool light = m_onLight ? l > 0.50 : l > 0.62;
    if (light != m_onLight) {
        m_onLight = light;
        Q_EMIT onLightBackdropChanged();
    }
}

void GlassSurfaceItem::invalidateMapping()
{
    if (!m_backdropValid)
        return;
    m_backdropValid = false;
    Q_EMIT backdropRectChanged();
}

} // namespace JadroGlass
