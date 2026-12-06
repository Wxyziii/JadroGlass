// SPDX-License-Identifier: MIT
// GlassDiagnostics: frame timing, process resources and renderer state for one window.
//
// Measured values come from the OS or from timestamps taken on the render thread; values
// derived from the engine's own bookkeeping (texture memory) are labelled as estimates.
// Sampling runs only while `active` is true; the frame counters themselves cost two
// timestamp reads per rendered frame.
#pragma once

#include <QElapsedTimer>
#include <QMutex>
#include <QPointer>
#include <QQuickItem>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <deque>

namespace JadroGlass {

class GlassDiagnostics : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(int sampleInterval READ sampleInterval WRITE setSampleInterval NOTIFY activeChanged)
    // Measured
    Q_PROPERTY(qreal fps READ fps NOTIFY updated)
    Q_PROPERTY(qreal frameTimeAvg READ frameTimeAvg NOTIFY updated)
    Q_PROPERTY(qreal frameTimeMax READ frameTimeMax NOTIFY updated)
    Q_PROPERTY(qreal frameTimeP95 READ frameTimeP95 NOTIFY updated)
    Q_PROPERTY(qreal renderCpuAvg READ renderCpuAvg NOTIFY updated)
    Q_PROPERTY(qint64 framesTotal READ framesTotal NOTIFY updated)
    Q_PROPERTY(bool idle READ idle NOTIFY updated)
    Q_PROPERTY(qreal residentMB READ residentMB NOTIFY updated)
    Q_PROPERTY(qreal privateMB READ privateMB NOTIFY updated)
    Q_PROPERTY(qreal cpuPercent READ cpuPercent NOTIFY updated)
    Q_PROPERTY(qreal cpuPercentTotal READ cpuPercentTotal NOTIFY updated)
    Q_PROPERTY(bool processStatsAvailable READ processStatsAvailable NOTIFY updated)
    Q_PROPERTY(QVariantList frameHistory READ frameHistory NOTIFY updated)
    // Reported by Qt / estimated by the engine
    Q_PROPERTY(QString graphicsApi READ graphicsApi NOTIFY updated)
    Q_PROPERTY(QString platform READ platform CONSTANT)
    Q_PROPERTY(qreal estimatedTextureMB READ estimatedTextureMB NOTIFY updated)
    Q_PROPERTY(qreal devicePixelRatio READ devicePixelRatio NOTIFY updated)

public:
    explicit GlassDiagnostics(QQuickItem *parent = nullptr);
    ~GlassDiagnostics() override;

    bool active() const { return m_active; }
    void setActive(bool on);
    int sampleInterval() const { return m_timer.interval(); }
    void setSampleInterval(int ms);

    qreal fps() const { return m_fps; }
    qreal frameTimeAvg() const { return m_ftAvg; }
    qreal frameTimeMax() const { return m_ftMax; }
    qreal frameTimeP95() const { return m_ftP95; }
    qreal renderCpuAvg() const { return m_renderAvg; }
    qint64 framesTotal() const { return m_framesTotal; }
    bool idle() const { return m_idle; }
    qreal residentMB() const { return m_residentMB; }
    qreal privateMB() const { return m_privateMB; }
    qreal cpuPercent() const { return m_cpu; }
    qreal cpuPercentTotal() const { return m_cpuTotal; }
    bool processStatsAvailable() const { return m_statsValid; }
    QVariantList frameHistory() const { return m_history; }
    QString graphicsApi() const { return m_api; }
    QString platform() const;
    qreal estimatedTextureMB() const;
    qreal devicePixelRatio() const;

    Q_INVOKABLE void sampleNow();
    Q_INVOKABLE void resetStats();
    Q_INVOKABLE QVariantMap snapshot() const;

Q_SIGNALS:
    void activeChanged();
    void updated();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void attach(QQuickWindow *w);

    struct RenderStats {
        QMutex mutex;
        std::deque<double> intervalsMs;   // frame-to-frame (frameSwapped)
        std::deque<double> renderMs;      // beforeRendering -> afterRendering
        qint64 frames = 0;
        qint64 lastSwapNs = 0;
        qint64 renderStartNs = 0;
    };

    QPointer<QQuickWindow> m_window;
    QList<QMetaObject::Connection> m_connections;
    RenderStats m_rs;
    QElapsedTimer m_clock;
    QTimer m_timer;
    qint64 m_lastSampleNs = 0;
    double m_lastCpuSec = -1;
    qint64 m_framesAtLastSample = 0;
    qreal m_fps = 0, m_ftAvg = 0, m_ftMax = 0, m_ftP95 = 0, m_renderAvg = 0;
    qint64 m_framesTotal = 0;
    bool m_idle = true;
    qreal m_residentMB = 0, m_privateMB = 0, m_cpu = 0, m_cpuTotal = 0;
    bool m_statsValid = false;
    bool m_active = false;
    QVariantList m_history;
    QString m_api;
};

} // namespace JadroGlass
