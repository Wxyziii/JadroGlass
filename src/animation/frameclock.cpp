// SPDX-License-Identifier: MIT
#include "frameclock.h"

#include "rendering/glassengine.h"

#include <algorithm>

namespace JadroGlass {

FrameClockDriver::FrameClockDriver(GlassFrameClock *c)
    : QAbstractAnimation(c)
    , m_clock(c)
{
}

void FrameClockDriver::updateCurrentTime(int)
{
    m_clock->advance();
}

GlassFrameClock::GlassFrameClock(QObject *parent)
    : QObject(parent)
    , m_driver(new FrameClockDriver(this))
{
    m_timer.setTimerType(Qt::PreciseTimer);
    connect(&m_timer, &QTimer::timeout, this, &GlassFrameClock::advance);
    auto *engine = GlassEngine::instance();
    connect(engine, &GlassEngine::animationsEnabledChanged, this, &GlassFrameClock::reevaluate);
    connect(engine, &GlassEngine::frameRateLimitChanged, this, [this] {
        if (m_fpsOverride < 0) {
            Q_EMIT frameRateLimitChanged();
            reevaluate();
        }
    });
    m_elapsed.start();
    QMetaObject::invokeMethod(this, &GlassFrameClock::reevaluate, Qt::QueuedConnection);
}

void GlassFrameClock::setRunning(bool on)
{
    if (on == m_running)
        return;
    m_running = on;
    Q_EMIT runningChanged();
    reevaluate();
}

void GlassFrameClock::setSpeed(qreal s)
{
    s = std::clamp<qreal>(s, 0, 10);
    if (s == m_speed)
        return;
    m_speed = s;
    Q_EMIT speedChanged();
}

int GlassFrameClock::frameRateLimit() const
{
    return m_fpsOverride >= 0 ? m_fpsOverride : GlassEngine::instance()->frameRateLimit();
}

void GlassFrameClock::setFrameRateLimit(int fps)
{
    fps = std::max(0, fps);
    if (fps == m_fpsOverride)
        return;
    m_fpsOverride = fps;
    Q_EMIT frameRateLimitChanged();
    reevaluate();
}

void GlassFrameClock::resetFrameRateLimit()
{
    m_fpsOverride = -1;
    Q_EMIT frameRateLimitChanged();
    reevaluate();
}

void GlassFrameClock::reevaluate()
{
    const bool active = m_running && GlassEngine::instance()->animationsEnabled();
    const int fps = frameRateLimit();
    m_driver->stop();
    m_timer.stop();
    if (active) {
        m_lastNs = m_elapsed.nsecsElapsed();
        if (fps > 0)
            m_timer.start(std::max(1, int(1000.0 / fps + 0.5)));
        else
            m_driver->start();
    }
    if (active != m_active) {
        m_active = active;
        Q_EMIT activeChanged();
    }
}

void GlassFrameClock::advance()
{
    const qint64 now = m_elapsed.nsecsElapsed();
    // Cap the step so resuming after a pause does not jump the scene.
    const qreal dt = std::min<qreal>((now - m_lastNs) / 1e9, 0.1);
    m_lastNs = now;
    m_time += dt * m_speed;
    ++m_ticks;
    Q_EMIT tick();
}

} // namespace JadroGlass
