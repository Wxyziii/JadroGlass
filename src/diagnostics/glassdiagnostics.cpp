// SPDX-License-Identifier: MIT
#include "glassdiagnostics.h"

#include "processstats.h"
#include "rendering/glassengine.h"

#include <QQuickWindow>
#include <QThread>
#include <algorithm>
#include <numeric>

namespace JadroGlass {

namespace {
constexpr size_t kWindow = 240;   // frames kept for statistics
}

GlassDiagnostics::GlassDiagnostics(QQuickItem *parent)
    : QQuickItem(parent)
{
    m_clock.start();
    m_timer.setInterval(500);
    connect(&m_timer, &QTimer::timeout, this, &GlassDiagnostics::sampleNow);
}

GlassDiagnostics::~GlassDiagnostics()
{
    attach(nullptr);
}

void GlassDiagnostics::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange)
        attach(data.window);
    QQuickItem::itemChange(change, data);
}

void GlassDiagnostics::attach(QQuickWindow *w)
{
    for (const auto &c : std::as_const(m_connections))
        QObject::disconnect(c);
    m_connections.clear();
    m_window = w;
    if (!w)
        return;
    RenderStats *rs = &m_rs;
    QElapsedTimer *clock = &m_clock;
    // Render-thread timestamps (DirectConnection): no queued events, no GUI-thread work.
    m_connections << connect(w, &QQuickWindow::beforeRendering, this, [rs, clock] {
        QMutexLocker lock(&rs->mutex);
        rs->renderStartNs = clock->nsecsElapsed();
    }, Qt::DirectConnection);
    m_connections << connect(w, &QQuickWindow::afterRendering, this, [rs, clock] {
        QMutexLocker lock(&rs->mutex);
        if (rs->renderStartNs > 0) {
            rs->renderMs.push_back((clock->nsecsElapsed() - rs->renderStartNs) / 1e6);
            if (rs->renderMs.size() > kWindow)
                rs->renderMs.pop_front();
        }
    }, Qt::DirectConnection);
    m_connections << connect(w, &QQuickWindow::frameSwapped, this, [rs, clock] {
        QMutexLocker lock(&rs->mutex);
        const qint64 now = clock->nsecsElapsed();
        if (rs->lastSwapNs > 0) {
            rs->intervalsMs.push_back((now - rs->lastSwapNs) / 1e6);
            if (rs->intervalsMs.size() > kWindow)
                rs->intervalsMs.pop_front();
        }
        rs->lastSwapNs = now;
        ++rs->frames;
    }, Qt::DirectConnection);
}

void GlassDiagnostics::setActive(bool on)
{
    if (on == m_active)
        return;
    m_active = on;
    if (on) {
        sampleNow();
        m_timer.start();
    } else {
        m_timer.stop();
    }
    Q_EMIT activeChanged();
}

void GlassDiagnostics::setSampleInterval(int ms)
{
    m_timer.setInterval(std::clamp(ms, 50, 10000));
    Q_EMIT activeChanged();
}

QString GlassDiagnostics::platform() const
{
    return ProcessStats::platformName();
}

qreal GlassDiagnostics::estimatedTextureMB() const
{
    return GlassEngine::instance()->estimatedTextureBytes() / (1024.0 * 1024.0);
}

qreal GlassDiagnostics::devicePixelRatio() const
{
    return m_window ? m_window->effectiveDevicePixelRatio() : 1.0;
}

void GlassDiagnostics::resetStats()
{
    QMutexLocker lock(&m_rs.mutex);
    m_rs.intervalsMs.clear();
    m_rs.renderMs.clear();
    m_rs.lastSwapNs = 0;
}

void GlassDiagnostics::sampleNow()
{
    const qint64 now = m_clock.nsecsElapsed();
    std::vector<double> intervals, render;
    qint64 frames = 0, lastSwap = 0;
    {
        QMutexLocker lock(&m_rs.mutex);
        intervals.assign(m_rs.intervalsMs.begin(), m_rs.intervalsMs.end());
        render.assign(m_rs.renderMs.begin(), m_rs.renderMs.end());
        frames = m_rs.frames;
        lastSwap = m_rs.lastSwapNs;
    }
    const double dtSec = m_lastSampleNs > 0 ? (now - m_lastSampleNs) / 1e9 : 0;

    // FPS = frames actually presented during the last sampling interval.
    if (dtSec > 0)
        m_fps = (frames - m_framesAtLastSample) / dtSec;
    m_framesAtLastSample = frames;
    m_framesTotal = frames;
    m_idle = lastSwap == 0 || (now - lastSwap) > 1'000'000'000LL;

    if (!intervals.empty()) {
        m_ftAvg = std::accumulate(intervals.begin(), intervals.end(), 0.0) / intervals.size();
        m_ftMax = *std::max_element(intervals.begin(), intervals.end());
        std::vector<double> sorted = intervals;
        std::sort(sorted.begin(), sorted.end());
        m_ftP95 = sorted[std::min(sorted.size() - 1, size_t(sorted.size() * 0.95))];
    }
    if (!render.empty())
        m_renderAvg = std::accumulate(render.begin(), render.end(), 0.0) / render.size();
    m_history.clear();
    const size_t from = intervals.size() > 120 ? intervals.size() - 120 : 0;
    for (size_t i = from; i < intervals.size(); ++i)
        m_history.append(intervals[i]);

    const ProcessStats::Sample s = ProcessStats::sample();
    m_statsValid = s.valid;
    if (s.valid) {
        m_residentMB = s.residentBytes / (1024.0 * 1024.0);
        m_privateMB = s.privateBytes / (1024.0 * 1024.0);
        if (m_lastCpuSec >= 0 && dtSec > 0) {
            m_cpu = 100.0 * (s.cpuSeconds - m_lastCpuSec) / dtSec;   // % of one core
            m_cpuTotal = m_cpu / std::max(1, QThread::idealThreadCount());
        }
        m_lastCpuSec = s.cpuSeconds;
    }
    m_lastSampleNs = now;
    m_api = GlassEngine::graphicsApiName(m_window);
    Q_EMIT updated();
}

QVariantMap GlassDiagnostics::snapshot() const
{
    auto *e = GlassEngine::instance();
    return {
        {QStringLiteral("measured"), QVariantMap{
            {QStringLiteral("fps"), m_fps},
            {QStringLiteral("frameTimeAvgMs"), m_ftAvg},
            {QStringLiteral("frameTimeP95Ms"), m_ftP95},
            {QStringLiteral("frameTimeMaxMs"), m_ftMax},
            {QStringLiteral("renderThreadCpuAvgMs"), m_renderAvg},
            {QStringLiteral("framesTotal"), m_framesTotal},
            {QStringLiteral("residentMB"), m_residentMB},
            {QStringLiteral("privateMB"), m_privateMB},
            {QStringLiteral("cpuPercentOneCore"), m_cpu},
            {QStringLiteral("cpuPercentAllCores"), m_cpuTotal},
            {QStringLiteral("processStatsAvailable"), m_statsValid},
        }},
        {QStringLiteral("estimated"), QVariantMap{
            {QStringLiteral("glassTextureMB"), estimatedTextureMB()},
        }},
        {QStringLiteral("reported"), QVariantMap{
            {QStringLiteral("graphicsApi"), GlassEngine::graphicsApiName(m_window)},
            {QStringLiteral("platform"), platform()},
            {QStringLiteral("qualityProfile"), e->qualityName()},
            {QStringLiteral("captureScale"), e->captureScale()},
            {QStringLiteral("devicePixelRatio"), devicePixelRatio()},
            {QStringLiteral("liveSurfaces"), e->liveSurfaceCount()},
            {QStringLiteral("liveBackdrops"), e->liveBackdropCount()},
            {QStringLiteral("cpuCores"), QThread::idealThreadCount()},
        }},
    };
}

} // namespace JadroGlass
