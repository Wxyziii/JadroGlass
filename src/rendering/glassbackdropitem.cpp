// SPDX-License-Identifier: MIT
#include "glassbackdropitem.h"

#include "glassengine.h"
#include "glasssurfaceitem.h"

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QMutex>
#include <QMutexLocker>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QSGTexture>
#include <QSGTextureProvider>
#include <rhi/qrhi.h>
#include <QSize>
#include <cmath>

namespace JadroGlass {

namespace {
// Window property counting catch-up frames requested by any backdrop of that window. Every
// backdrop reads back in such a frame, so one request serves them all and none of them marks
// the frame as a scene change.
constexpr char kForceSerial[] = "_jadroGlassLumaFrame";
// ROI capture rectangles snap to this grid so a moving surface re-allocates the capture
// texture only when it crosses a bucket boundary, not on every frame.
constexpr qreal kRoiOriginGrid = 32.0;
constexpr qreal kRoiSizeGrid = 128.0;
constexpr int kMaxLevels = 5;
} // namespace

// Shared between the GUI thread and the render thread. Fields marked [sync] are written in
// beforeSynchronizing (GUI thread blocked); the rest is guarded by `mutex`.
struct GlassBackdropItem::LumaReadback
{
    QMutex mutex;
    QPointer<QSGTextureProvider> provider;   // [sync]
    QRectF rect;                             // [sync] capture rectangle the texture shows
    bool active = false;                     // [sync]
    bool forced = false;                     // [sync] frame requested only to catch up
    QElapsedTimer last;
    bool pending = false;
    bool stale = true;

    // Render thread, after the scene of this frame is recorded.
    void afterRendering(QQuickWindow *window, QPointer<GlassBackdropItem> owner, std::shared_ptr<LumaReadback> self)
    {
        {
            QMutexLocker lock(&mutex);
            if (!active || !provider)
                return;
            const bool early = !forced && last.isValid() && last.elapsed() < 250;
            if (pending || early) {
                stale = true;   // the GUI timer asks for one more frame later
                return;
            }
        }
        QSGTexture *texture = provider->texture();
        QRhiTexture *rhiTexture = texture ? texture->rhiTexture() : nullptr;
        QRhi *rhi = window->rhi();
        auto *ri = window->rendererInterface();
        // On-screen windows render through a swapchain; redirected (offscreen) windows expose
        // their command buffer directly.
        QRhiCommandBuffer *cb = nullptr;
        if (ri) {
            if (auto *sc = static_cast<QRhiSwapChain *>(ri->getResource(window, QSGRendererInterface::RhiSwapchainResource)))
                cb = sc->currentFrameCommandBuffer();
            else
                cb = static_cast<QRhiCommandBuffer *>(ri->getResource(window, QSGRendererInterface::RhiRedirectCommandBuffer));
        }
        if (!rhiTexture || !rhi || !cb) {
            // Nothing samples this backdrop's blur yet (Qt Quick allocates layers lazily), so
            // there is nothing to measure; asking for more frames would only spin.
            QMutexLocker lock(&mutex);
            stale = false;
            return;
        }
        const QRectF captured = rect;
        const bool flip = rhi->isYUpInFramebuffer();
        // QRhi keeps a raw pointer until completion; the GUI thread frees the result afterwards.
        auto *result = new QRhiReadbackResult;
        result->completed = [result, owner, self, captured, flip] {
            QImage::Format fmt = QImage::Format_Invalid;
            if (result->format == QRhiTexture::RGBA8)
                fmt = QImage::Format_RGBA8888_Premultiplied;
            else if (result->format == QRhiTexture::BGRA8)
                fmt = QImage::Format_ARGB32_Premultiplied;
            QImage image;
            const QSize sz = result->pixelSize;
            if (fmt != QImage::Format_Invalid && result->data.size() >= qsizetype(sz.width()) * sz.height() * 4) {
                image = QImage(reinterpret_cast<const uchar *>(result->data.constData()), sz.width(), sz.height(),
                               sz.width() * 4, fmt).convertToFormat(QImage::Format_RGB32);
                if (flip)
                    image = image.flipped(Qt::Vertical);
            }
            QMetaObject::invokeMethod(qApp, [result, owner, self, image, captured] {
                delete result;
                {
                    QMutexLocker lock(&self->mutex);
                    self->pending = false;
                }
                if (owner)
                    owner->acceptLuminance(image, captured);
            }, Qt::QueuedConnection);
        };
        QRhiResourceUpdateBatch *batch = rhi->nextResourceUpdateBatch();
        batch->readBackTexture(QRhiReadbackDescription(rhiTexture), result);
        cb->resourceUpdate(batch);
        QMutexLocker lock(&mutex);
        pending = true;
        stale = false;
        last.start();
    }
};

GlassBackdropItem::GlassBackdropItem(QQuickItem *parent)
    : QQuickItem(parent)
    , m_readback(std::make_shared<LumaReadback>())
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
    QObject::disconnect(m_renderConnection);
    QObject::disconnect(m_syncConnection);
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
    QObject::disconnect(m_syncConnection);
    QObject::disconnect(m_renderConnection);
    m_window = w;
    if (w) {
        // afterAnimating is emitted on the GUI thread once per produced frame, after
        // animations have advanced and before polish/sync. Mapping surfaces here means the
        // uniforms that reach the GPU always match the geometry of the same frame. Nothing
        // runs while the scene is static: no frames, no signal.
        m_frameConnection = connect(w, &QQuickWindow::afterAnimating, this, &GlassBackdropItem::updateGeometry);
        m_dprConnection = connect(w, &QWindow::screenChanged, this, &GlassBackdropItem::updateGeometry);
        // Both run with the GUI thread blocked (sync) or on the render thread (after rendering).
        m_syncConnection = connect(w, &QQuickWindow::beforeSynchronizing, this, &GlassBackdropItem::syncLuminance,
                                   Qt::DirectConnection);
        // The render-thread slot captures only the window and the shared state; its context
        // object is the window, and the item disconnects it when it goes away.
        m_renderConnection = connect(w, &QQuickWindow::afterRendering, w,
                                     [w, owner = QPointer<GlassBackdropItem>(this), rb = m_readback] {
                                         rb->afterRendering(w, owner, rb);
                                     }, Qt::DirectConnection);
        QMutexLocker lock(&m_readback->mutex);
        m_readback->stale = true;
        m_readback->last.invalidate();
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

void GlassBackdropItem::syncLuminance()
{
    // GUI thread blocked: safe to touch items and hand pointers to the render thread.
    LumaReadback &rb = *m_readback;
    rb.active = m_source && m_wide && !m_surfaces.isEmpty() && !m_captureRect.isEmpty();
    rb.provider = rb.active ? m_wide->textureProvider() : nullptr;
    rb.rect = m_captureRect;
    const int serial = m_window ? m_window->property(kForceSerial).toInt() : 0;
    rb.forced = serial != m_forceSerialSeen;
    m_forceSerialSeen = serial;
}

void GlassBackdropItem::acceptLuminance(const QImage &image, const QRectF &rect)
{
    if (image.isNull())
        return;
    m_luma = image;
    m_lumaRect = rect;
    updateLuminance();
}

void GlassBackdropItem::maybeSampleLuminance()
{
    // Frames rendered within 250 ms of a readback were not sampled; request one frame so a
    // readback catches the settled scene. Every backdrop of the window reads back in that
    // frame and none counts it as a change, so no further frames follow.
    if (!m_window || !m_window->isVisible() || m_surfaces.isEmpty() || !ready())
        return;
    bool stale;
    {
        QMutexLocker lock(&m_readback->mutex);
        stale = m_readback->stale && !m_readback->pending;
    }
    if (stale) {
        m_window->setProperty(kForceSerial, m_window->property(kForceSerial).toInt() + 1);
        m_window->update();
    }
}

void GlassBackdropItem::updateLuminance()
{
    if (m_luma.isNull() || !m_source || m_lumaRect.isEmpty())
        return;
    // The readback covers the capture rectangle (the wide blur of it), not the whole source.
    const qreal sx = m_luma.width() / m_lumaRect.width();
    const qreal sy = m_luma.height() / m_lumaRect.height();
    for (GlassSurfaceItem *s : std::as_const(m_surfaces)) {
        const QRectF r = s->mapRectToItem(m_source, s->boundingRect()).translated(-m_lumaRect.topLeft());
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
