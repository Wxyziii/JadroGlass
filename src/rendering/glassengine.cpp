// SPDX-License-Identifier: MIT
#include "glassengine.h"

#include "glassbackdropitem.h"

#include <QGuiApplication>
#include <limits>
#include <QJSEngine>
#include <QMetaEnum>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSGRendererInterface>

namespace JadroGlass {

GlassEngine *GlassEngine::instance()
{
    // One engine per process; owned by the application object so it dies with it.
    static QPointer<GlassEngine> s_instance;
    if (!s_instance) {
        s_instance = new GlassEngine(QCoreApplication::instance());
    }
    return s_instance;
}

GlassEngine *GlassEngine::create(QQmlEngine *, QJSEngine *)
{
    GlassEngine *e = instance();
    QJSEngine::setObjectOwnership(e, QJSEngine::CppOwnership);
    return e;
}

GlassEngine::GlassEngine(QObject *parent)
    : QObject(parent)
    , m_defaultMaterial(new GlassMaterial(this))
{
    m_captureScale = profile().captureScale;
    m_idleTimer.setSingleShot(true);
    m_idleTimer.setInterval(m_idleTimeoutSec * 1000);
    connect(&m_idleTimer, &QTimer::timeout, this, [this] { setUserIdle(true); });
    if (qApp) {
        qApp->installEventFilter(this);
        connect(qApp, &QGuiApplication::applicationStateChanged, this, [this] { updateWindowState(); });
    }
    m_idleTimer.start();
}

void GlassEngine::setQuality(QualityLevel q)
{
    if (q < Ultra || q > Low || q == m_quality)
        return;
    m_quality = q;
    m_captureScale = profile().captureScale;
    Q_EMIT qualityChanged();
    Q_EMIT captureScaleChanged();
    Q_EMIT countsChanged();
}

void GlassEngine::setQualityByName(const QString &name)
{
    bool ok = false;
    const int v = QMetaEnum::fromType<QualityLevel>().keyToValue(name.toLatin1().constData(), &ok);
    if (ok)
        setQuality(QualityLevel(v));
}

void GlassEngine::setCaptureScale(qreal s)
{
    s = std::clamp<qreal>(s, 0.25, 1.0);
    if (qFuzzyCompare(s, m_captureScale))
        return;
    m_captureScale = s;
    Q_EMIT captureScaleChanged();
    Q_EMIT countsChanged();
}

void GlassEngine::setFrameRateLimit(int fps)
{
    fps = fps <= 0 ? 0 : std::clamp(fps, 5, 240);
    if (fps == m_frameRateLimit)
        return;
    m_frameRateLimit = fps;
    Q_EMIT frameRateLimitChanged();
}

bool GlassEngine::animationsEnabled() const
{
    if (m_windowHidden)
        return false;
    if (m_autoPause && m_userIdle)
        return false;
    return true;
}

void GlassEngine::setAutoPauseWhenIdle(bool on)
{
    if (on == m_autoPause)
        return;
    m_autoPause = on;
    Q_EMIT animationsEnabledChanged();
}

void GlassEngine::setIdleTimeout(int seconds)
{
    seconds = std::clamp(seconds, 2, 3600);
    if (seconds == m_idleTimeoutSec)
        return;
    m_idleTimeoutSec = seconds;
    m_idleTimer.setInterval(seconds * 1000);
    if (!m_userIdle)
        m_idleTimer.start();
    Q_EMIT idleTimeoutChanged();
}

void GlassEngine::noteActivity()
{
    m_idleTimer.start();
    setUserIdle(false);
}

void GlassEngine::setUserIdle(bool idle)
{
    if (idle == m_userIdle)
        return;
    m_userIdle = idle;
    Q_EMIT animationsEnabledChanged();
}

void GlassEngine::setReduceMotion(bool on)
{
    if (on == m_reduceMotion)
        return;
    m_reduceMotion = on;
    Q_EMIT reduceMotionChanged();
}

void GlassEngine::setDebugView(int v)
{
    v = std::clamp(v, 0, int(DebugLuminance));
    if (v == m_debugView)
        return;
    m_debugView = v;
    Q_EMIT debugViewChanged();
}

bool GlassEngine::eventFilter(QObject *watched, QEvent *event)
{
    switch (event->type()) {
    case QEvent::MouseButtonPress:
    case QEvent::MouseMove:
    case QEvent::Wheel:
    case QEvent::KeyPress:
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
    case QEvent::TabletPress:
        // Mouse moves arrive per window and per item; restarting a timer is cheap.
        if (m_userIdle)
            setUserIdle(false);
        m_idleTimer.start();
        break;
    default:
        break;
    }
    return QObject::eventFilter(watched, event);
}

void GlassEngine::trackWindow(QQuickWindow *window)
{
    if (!window)
        return;
    for (const auto &w : std::as_const(m_windows))
        if (w == window)
            return;
    m_windows.append(window);
    connect(window, &QWindow::visibilityChanged, this, [this] { updateWindowState(); });
    connect(window, &QObject::destroyed, this, [this] { updateWindowState(); });
    updateWindowState();
}

void GlassEngine::updateWindowState()
{
    bool anyVisible = m_windows.isEmpty();
    for (const auto &w : std::as_const(m_windows)) {
        if (!w)
            continue;
        const auto v = w->visibility();
        if (v != QWindow::Hidden && v != QWindow::Minimized)
            anyVisible = true;
    }
    if (qApp && QGuiApplication::applicationState() == Qt::ApplicationSuspended)
        anyVisible = false;
    const bool hidden = !anyVisible;
    if (hidden != m_windowHidden) {
        m_windowHidden = hidden;
        Q_EMIT animationsEnabledChanged();
    }
}

void GlassEngine::registerBackdrop(GlassBackdropItem *b)
{
    for (const auto &p : std::as_const(m_backdrops))
        if (p == b)
            return;
    m_backdrops.append(b);
    Q_EMIT backdropsChanged();
    Q_EMIT countsChanged();
}

void GlassEngine::unregisterBackdrop(GlassBackdropItem *b)
{
    m_backdrops.removeIf([b](const QPointer<GlassBackdropItem> &p) { return !p || p == b; });
    Q_EMIT backdropsChanged();
    Q_EMIT countsChanged();
}

QList<GlassBackdropItem *> GlassEngine::backdrops() const
{
    QList<GlassBackdropItem *> out;
    for (const auto &p : m_backdrops)
        if (p)
            out.append(p);
    return out;
}

GlassBackdropItem *GlassEngine::backdropFor(QQuickItem *item) const
{
    if (!item || !item->window())
        return nullptr;
    // The NEAREST backdrop wins: the one sharing the deepest common ancestor with the item.
    // A window-level backdrop serves floating chrome; a backdrop placed inside a solid panel
    // serves only the controls on that panel, so a button on a card refracts the card and
    // not the scene behind it. With the same common ancestor, the backdrop sitting directly
    // at that level beats one nested inside a sibling panel (the sidebar must use the
    // window backdrop, not the inspector card's). Remaining ties go to the most recently
    // registered backdrop. A backdrop whose source contains the item is never used (glass
    // must not sample itself).
    GlassBackdropItem *best = nullptr;
    int bestDistance = std::numeric_limits<int>::max();
    int bestDepth = std::numeric_limits<int>::max();
    for (auto it = m_backdrops.crbegin(); it != m_backdrops.crend(); ++it) {
        GlassBackdropItem *b = *it;
        if (!b || b->window() != item->window())
            continue;
        QQuickItem *src = b->sourceItem();
        if (src && (src == item || src->isAncestorOf(item)))
            continue;
        int distance = 0;
        QQuickItem *common = item->parentItem();
        for (; common; common = common->parentItem(), ++distance)
            if (common->isAncestorOf(b))
                break;
        int depth = 0;   // steps from the backdrop up to the common ancestor
        for (QQuickItem *a = b->parentItem(); a && a != common; a = a->parentItem())
            ++depth;
        if (distance < bestDistance || (distance == bestDistance && depth < bestDepth)) {
            best = b;
            bestDistance = distance;
            bestDepth = depth;
        }
    }
    return best;
}

qint64 GlassEngine::estimatedTextureBytes() const
{
    qint64 total = 0;
    for (const auto &b : m_backdrops)
        if (b)
            total += b->estimatedTextureBytes();
    return total;
}

void GlassEngine::surfaceCreated()
{
    ++s_surfaces;
    if (auto *e = instance())
        Q_EMIT e->countsChanged();
}

void GlassEngine::surfaceDestroyed()
{
    --s_surfaces;
    if (qApp && !QCoreApplication::closingDown())
        if (auto *e = instance())
            Q_EMIT e->countsChanged();
}

QString GlassEngine::graphicsApiName(QQuickWindow *window)
{
    QSGRendererInterface::GraphicsApi api = QQuickWindow::graphicsApi();
    if (window && window->rendererInterface())
        api = window->rendererInterface()->graphicsApi();
    switch (api) {
    case QSGRendererInterface::Software: return QStringLiteral("Software (no shader support)");
    case QSGRendererInterface::OpenVG: return QStringLiteral("OpenVG");
    case QSGRendererInterface::OpenGL: return QStringLiteral("OpenGL");
    case QSGRendererInterface::Direct3D11: return QStringLiteral("Direct3D 11");
    case QSGRendererInterface::Direct3D12: return QStringLiteral("Direct3D 12");
    case QSGRendererInterface::Vulkan: return QStringLiteral("Vulkan");
    case QSGRendererInterface::Metal: return QStringLiteral("Metal");
    case QSGRendererInterface::Null: return QStringLiteral("Null");
    default: return QStringLiteral("Unknown");
    }
}

QVariantList GlassEngine::qualityProfiles() const
{
    QVariantList list;
    for (int i = Ultra; i <= Low; ++i) {
        const QualityProfile &p = qualityProfile(Quality(i));
        list.append(QVariantMap{
            {QStringLiteral("level"), i},
            {QStringLiteral("name"), QString::fromLatin1(p.name)},
            {QStringLiteral("summary"), QString::fromLatin1(p.summary)},
            {QStringLiteral("captureScale"), p.captureScale},
            {QStringLiteral("blurLevels"), p.blurLevels},
            {QStringLiteral("realRefraction"), p.realRefraction},
            {QStringLiteral("dispersion"), p.dispersion},
        });
    }
    return list;
}

} // namespace JadroGlass
