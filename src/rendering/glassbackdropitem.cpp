// SPDX-License-Identifier: MIT
#include "glassbackdropitem.h"

#include "glassengine.h"
#include "glasssurfaceitem.h"

#include <QQuickItemGrabResult>
#include <QQuickWindow>
#include <QSize>
#include <cmath>

namespace JadroGlass {

namespace {
// ROI capture rectangles snap to this grid so a moving surface re-allocates the capture
// texture only when it crosses a bucket boundary, not on every frame.
constexpr qreal kRoiOriginGrid = 32.0;
constexpr qreal kRoiSizeGrid = 128.0;
constexpr int kMaxLevels = 5;
} // namespace

GlassBackdropItem::GlassBackdropItem(QQuickItem *parent)
    : QQuickItem(parent)
{
    ++GlassEngine::s_backdrops;
    auto *engine = GlassEngine::instance();
    connect(engine, &GlassEngine::captureScaleChanged, this, &GlassBackdropItem::updateGeometry);
    connect(engine, &GlassEngine::qualityChanged, this, &GlassBackdropItem::updateGeometry);
    m_lumaTimer.setInterval(250);
    connect(&m_lumaTimer, &QTimer::timeout, this, &GlassBackdropItem::maybeSampleLuminance);
}

GlassBackdropItem::~GlassBackdropItem()
{
    --GlassEngine::s_backdrops;
    for (GlassSurfaceItem *s : std::as_const(m_surfaces))
        s->invalidateMapping();
    m_surfaces.clear();
    if (auto *e = GlassEngine::instance())
        e->unregisterBackdrop(this);
}

void GlassBackdropItem::componentComplete()
{
    QQuickItem::componentComplete();
    GlassEngine::instance()->registerBackdrop(this);
    attachWindow(window());
    updateGeometry();
    m_lumaTimer.start();
}

void GlassBackdropItem::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange) {
        attachWindow(data.window);
        if (data.window && isComponentComplete())
            GlassEngine::instance()->registerBackdrop(this);
    } else if (change == ItemDevicePixelRatioHasChanged) {
        updateGeometry();
    }
    QQuickItem::itemChange(change, data);
}

void GlassBackdropItem::attachWindow(QQuickWindow *w)
{
    if (m_window == w)
        return;
    QObject::disconnect(m_frameConnection);
    QObject::disconnect(m_dprConnection);
    QObject::disconnect(m_swapConnection);
    m_window = w;
    if (w) {
        // afterAnimating is emitted on the GUI thread once per produced frame, after
        // animations have advanced and before polish/sync. Mapping surfaces here means the
        // uniforms that reach the GPU always match the geometry of the same frame. Nothing
        // runs while the scene is static: no frames, no signal.
        m_frameConnection = connect(w, &QQuickWindow::afterAnimating, this, &GlassBackdropItem::updateGeometry);
        m_dprConnection = connect(w, &QWindow::screenChanged, this, &GlassBackdropItem::updateGeometry);
        // Count presented frames (emitted on the render thread; queued to this thread).
        m_swapConnection = connect(w, &QQuickWindow::frameSwapped, this, [this] { ++m_framesSinceGrab; },
                                   Qt::QueuedConnection);
        m_framesSinceGrab = 2;
    }
}

void GlassBackdropItem::setSourceItem(QQuickItem *item)
{
    if (m_source == item)
        return;
    if (m_source)
        disconnect(m_source, nullptr, this, nullptr);
    m_source = item;
    if (item) {
        connect(item, &QQuickItem::widthChanged, this, &GlassBackdropItem::updateGeometry);
        connect(item, &QQuickItem::heightChanged, this, &GlassBackdropItem::updateGeometry);
        connect(item, &QObject::destroyed, this, [this] { setSourceItem(nullptr); });
    }
    Q_EMIT sourceItemChanged();
    Q_EMIT texturesChanged();
    updateGeometry();
}

void GlassBackdropItem::setRegionOfInterest(bool on)
{
    if (on == m_roi)
        return;
    m_roi = on;
    Q_EMIT captureChanged();
    updateGeometry();
}

void GlassBackdropItem::setRoiPadding(qreal p)
{
    p = std::max<qreal>(0, p);
    if (qFuzzyCompare(p, m_roiPadding))
        return;
    m_roiPadding = p;
    Q_EMIT captureChanged();
    updateGeometry();
}

void GlassBackdropItem::setCaptureScale(qreal s)
{
    if (s > 0)
        s = std::clamp<qreal>(s, 0.25, 1.0);
    else
        s = -1;
    if (qFuzzyCompare(s, m_captureScale))
        return;
    m_captureScale = s;
    Q_EMIT captureChanged();
    updateGeometry();
}

qreal GlassBackdropItem::effectiveCaptureScale() const
{
    return m_captureScale > 0 ? m_captureScale : GlassEngine::instance()->captureScale();
}

void GlassBackdropItem::setBlurSpread(qreal s)
{
    s = std::clamp<qreal>(s, 0.25, 4.0);
    if (qFuzzyCompare(s, m_blurSpread))
        return;
    m_blurSpread = s;
    Q_EMIT blurSpreadChanged();
}

int GlassBackdropItem::blurLevels() const
{
    return std::clamp(GlassEngine::instance()->blurLevels(), 3, kMaxLevels);
}

QSize GlassBackdropItem::levelSize(int level) const
{
    const int div = 1 << std::clamp(level, 0, kMaxLevels);
    return {std::max(1, (m_textureSize.width() + div - 1) / div),
            std::max(1, (m_textureSize.height() + div - 1) / div)};
}

QVariantList GlassBackdropItem::levelSizes() const
{
    QVariantList list;
    for (int i = 0; i <= kMaxLevels; ++i)
        list.append(QVariant::fromValue(levelSize(i)));
    return list;
}

void GlassBackdropItem::setSharpTexture(QQuickItem *t)
{
    if (m_sharp == t)
        return;
    m_sharp = t;
    Q_EMIT texturesChanged();
}

void GlassBackdropItem::setBlurTexture(QQuickItem *t)
{
    if (m_blur == t)
        return;
    m_blur = t;
    Q_EMIT texturesChanged();
}

void GlassBackdropItem::setWideTexture(QQuickItem *t)
{
    if (m_wide == t)
        return;
    m_wide = t;
    Q_EMIT texturesChanged();
}

QVariantList GlassBackdropItem::textureBreakdown() const
{
    // Mirrors the pass graph in GlassBackdrop.qml: capture, downsample levels 1..N, the
    // small-blur upsample at level 1 and the wide-blur upsample chain N-1..2. Passes that
    // no consumer samples are never rendered and never allocated by Qt Quick.
    QVariantList list;
    const auto add = [&list](const QString &name, QSize s) {
        list.append(QVariantMap{{QStringLiteral("name"), name},
                                {QStringLiteral("width"), s.width()},
                                {QStringLiteral("height"), s.height()},
                                {QStringLiteral("bytes"), qint64(s.width()) * s.height() * 4}});
    };
    if (!m_source || m_surfaces.isEmpty())
        return list;
    add(QStringLiteral("capture"), levelSize(0));
    const int n = blurLevels();
    for (int i = 1; i <= n; ++i)
        add(QStringLiteral("down%1").arg(i), levelSize(i));
    add(QStringLiteral("blurSmall"), levelSize(1));
    for (int i = n - 1; i >= 2; --i)
        add(QStringLiteral("up%1").arg(i), levelSize(i));
    return list;
}

qint64 GlassBackdropItem::estimatedTextureBytes() const
{
    qint64 total = 0;
    for (const QVariant &v : textureBreakdown())
        total += v.toMap().value(QStringLiteral("bytes")).toLongLong();
    return total;
}

void GlassBackdropItem::registerSurface(GlassSurfaceItem *s)
{
    if (!s || m_surfaces.contains(s))
        return;
    if (m_source && (m_source == s || m_source->isAncestorOf(s)))
        qWarning("JadroGlass: a glass surface is inside its own backdrop source; it would sample itself.");
    m_surfaces.append(s);
    Q_EMIT surfacesChanged();
    updateGeometry();
}

void GlassBackdropItem::unregisterSurface(GlassSurfaceItem *s)
{
    if (m_surfaces.removeAll(s) > 0) {
        Q_EMIT surfacesChanged();
        Q_EMIT captureChanged();   // texture estimate depends on surface count
    }
}

QRectF GlassBackdropItem::computeCaptureRect() const
{
    const QRectF full(0, 0, std::max<qreal>(1, m_source->width()), std::max<qreal>(1, m_source->height()));
    if (!m_roi || m_surfaces.isEmpty())
        return full;
    QRectF united;
    for (GlassSurfaceItem *s : m_surfaces) {
        if (!s->isVisible())
            continue;
        const QRectF r = s->effectRect();
        const QPointF a = s->mapToItem(m_source, r.topLeft());
        const QPointF b = s->mapToItem(m_source, r.bottomRight());
        united = united.united(QRectF(a, b).normalized());
    }
    if (united.isEmpty())
        return QRectF(0, 0, 1, 1);
    united.adjust(-m_roiPadding, -m_roiPadding, m_roiPadding, m_roiPadding);
    // Quantize to keep the texture size stable while things move.
    const qreal x0 = std::floor(united.left() / kRoiOriginGrid) * kRoiOriginGrid;
    const qreal y0 = std::floor(united.top() / kRoiOriginGrid) * kRoiOriginGrid;
    const qreal w = std::ceil((united.right() - x0) / kRoiSizeGrid) * kRoiSizeGrid;
    const qreal h = std::ceil((united.bottom() - y0) / kRoiSizeGrid) * kRoiSizeGrid;
    return QRectF(x0, y0, w, h).intersected(full);
}

void GlassBackdropItem::setCapture(const QRectF &rect)
{
    const qreal scale = effectiveCaptureScale();
    const QSize tex(std::max(1, int(std::ceil(rect.width() * m_dpr * scale))),
                    std::max(1, int(std::ceil(rect.height() * m_dpr * scale))));
    if (rect == m_captureRect && tex == m_textureSize)
        return;
    m_captureRect = rect;
    m_textureSize = tex;
    Q_EMIT captureChanged();
}

void GlassBackdropItem::updateGeometry()
{
    const qreal dpr = m_window ? m_window->effectiveDevicePixelRatio() : 1.0;
    if (!qFuzzyCompare(dpr, m_dpr)) {
        m_dpr = dpr;
        Q_EMIT captureChanged();
    }
    if (!m_source) {
        for (GlassSurfaceItem *s : std::as_const(m_surfaces))
            s->invalidateMapping();
        return;
    }
    setCapture(computeCaptureRect());

    const QRectF cap = m_captureRect;
    if (cap.width() <= 0 || cap.height() <= 0)
        return;
    for (GlassSurfaceItem *s : std::as_const(m_surfaces)) {
        const QRectF r = s->effectRect();
        // Map both corners so the surface's own scale (press bounce, spring morphs) is
        // honoured. Rotations are not supported (documented limitation).
        const QPointF a = s->mapToItem(m_source, r.topLeft());
        const QPointF b = s->mapToItem(m_source, r.bottomRight());
        const QVector4D uv(float((a.x() - cap.x()) / cap.width()), float((a.y() - cap.y()) / cap.height()),
                           float((b.x() - a.x()) / cap.width()), float((b.y() - a.y()) / cap.height()));
        s->setBackdropMapping(uv, m_dpr);
    }
    ++m_geometryUpdates;
    updateLuminance();
}

void GlassBackdropItem::maybeSampleLuminance()
{
    if (m_grab || !m_source || !m_window || !m_window->isVisible() || m_surfaces.isEmpty())
        return;
    // A snapshot itself produces one frame; only sample again when the scene really changed.
    if (!m_luma.isNull() && m_framesSinceGrab <= 1)
        return;
    const QSizeF src = m_source->size();
    if (src.width() < 1 || src.height() < 1)
        return;
    const QSize target(64, qMax(1, qRound(64.0 * src.height() / src.width())));
    m_grab = m_source->grabToImage(target);
    if (!m_grab)
        return;
    connect(m_grab.data(), &QQuickItemGrabResult::ready, this, [this] {
        if (m_grab)
            m_luma = m_grab->image().convertToFormat(QImage::Format_RGB32);
        m_grab.reset();
        m_framesSinceGrab = 0;
        updateLuminance();
    });
}

void GlassBackdropItem::updateLuminance()
{
    if (m_luma.isNull() || !m_source)
        return;
    const qreal sx = m_luma.width() / qMax<qreal>(1, m_source->width());
    const qreal sy = m_luma.height() / qMax<qreal>(1, m_source->height());
    for (GlassSurfaceItem *s : std::as_const(m_surfaces)) {
        const QRectF r = s->mapRectToItem(m_source, s->boundingRect());
        const int x0 = qBound(0, int(r.left() * sx), m_luma.width() - 1);
        const int x1 = qBound(0, int(std::ceil(r.right() * sx)), m_luma.width() - 1);
        const int y0 = qBound(0, int(r.top() * sy), m_luma.height() - 1);
        const int y1 = qBound(0, int(std::ceil(r.bottom() * sy)), m_luma.height() - 1);
        double sum = 0;
        int n = 0;
        for (int y = y0; y <= y1; ++y) {
            const QRgb *line = reinterpret_cast<const QRgb *>(m_luma.constScanLine(y));
            for (int x = x0; x <= x1; ++x) {
                const QRgb c = line[x];
                sum += (0.2126 * qRed(c) + 0.7152 * qGreen(c) + 0.0722 * qBlue(c)) / 255.0;
                ++n;
            }
        }
        if (n > 0)
            s->setBackdropLuminance(sum / n);
    }
}

} // namespace JadroGlass
