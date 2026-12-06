// SPDX-License-Identifier: MIT
// GlassFrameClock: a time source for continuously animated content (Glass Lab scenes).
//
// - frameRateLimit = 0 ticks on Qt's animation driver (vsync: 60, 120, 144 Hz ...).
// - frameRateLimit > 0 ticks from a precise timer at that rate, which caps how often the
//   animated content (and therefore the glass) has to be re-rendered.
// It never runs while GlassEngine reports animations disabled (window minimized/hidden or
// the user idle with auto-pause on), so a parked application does not render.
#pragma once

#include <QAbstractAnimation>
#include <QElapsedTimer>
#include <QObject>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass {

class GlassFrameClock;

class FrameClockDriver : public QAbstractAnimation
{
public:
    explicit FrameClockDriver(GlassFrameClock *c);
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int) override;

private:
    GlassFrameClock *m_clock;
};

class GlassFrameClock : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(qreal time READ time NOTIFY tick)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(qreal speed READ speed WRITE setSpeed NOTIFY speedChanged)
    Q_PROPERTY(int frameRateLimit READ frameRateLimit WRITE setFrameRateLimit RESET resetFrameRateLimit NOTIFY frameRateLimitChanged)
    Q_PROPERTY(int ticks READ ticks NOTIFY tick)

public:
    explicit GlassFrameClock(QObject *parent = nullptr);

    qreal time() const { return m_time; }
    bool running() const { return m_running; }
    void setRunning(bool on);
    bool active() const { return m_active; }
    qreal speed() const { return m_speed; }
    void setSpeed(qreal s);
    int frameRateLimit() const;
    void setFrameRateLimit(int fps);
    void resetFrameRateLimit();
    int ticks() const { return m_ticks; }

    void advance();

Q_SIGNALS:
    void tick();
    void runningChanged();
    void activeChanged();
    void speedChanged();
    void frameRateLimitChanged();

private:
    void reevaluate();

    FrameClockDriver *m_driver;
    QTimer m_timer;
    QElapsedTimer m_elapsed;
    qint64 m_lastNs = 0;
    qreal m_time = 0;
    qreal m_speed = 1;
    int m_fpsOverride = -1;   // -1: follow GlassEngine::frameRateLimit
    int m_ticks = 0;
    bool m_running = true;
    bool m_active = false;
};

} // namespace JadroGlass
