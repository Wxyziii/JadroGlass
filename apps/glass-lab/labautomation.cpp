// SPDX-License-Identifier: MIT
#include "labautomation.h"

#include "diagnostics/glassdiagnostics.h"
#include "rendering/glassengine.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QScreen>
#include <QSysInfo>
#include <QTimer>
#include <QVariant>

using namespace JadroGlass;

LabAutomation::LabAutomation(QQuickWindow *window, QObject *root, const LabOptions &options, QObject *parent)
    : QObject(parent)
    , m_window(window)
    , m_root(root)
    , m_options(options)
{
}

void LabAutomation::start()
{
    if (!m_options.screenshotPath.isEmpty())
        QTimer::singleShot(m_options.screenshotDelayMs, this, &LabAutomation::takeScreenshot);
    else if (m_options.benchmarkSeconds > 0)
        QTimer::singleShot(1500, this, &LabAutomation::runBenchmark);
}

void LabAutomation::takeScreenshot()
{
    if (!m_window)
        return;
    // grabWindow() reads back the last rendered frame from the GPU (one-off, not a loop).
    const QImage image = m_window->grabWindow();
    QDir().mkpath(QFileInfo(m_options.screenshotPath).absolutePath());
    const bool ok = image.save(m_options.screenshotPath);
    fprintf(stdout, "screenshot %s: %s (%dx%d, %s)\n", ok ? "saved" : "FAILED",
            qPrintable(m_options.screenshotPath), image.width(), image.height(),
            qPrintable(GlassEngine::graphicsApiName(m_window)));
    fflush(stdout);
    QCoreApplication::exit(ok ? 0 : 2);
}

void LabAutomation::runBenchmark()
{
    m_diag = new GlassDiagnostics(m_window->contentItem());
    m_diag->setActive(false);   // sample manually: no periodic UI updates during measurement
    const int phaseMs = m_options.benchmarkSeconds * 1000;

    // Phase 1: idle. Animations off, HUD hidden, no input: nothing should render.
    m_root->setProperty("showHud", false);
    m_root->setProperty("animate", false);
    m_root->setProperty("stressCount", 0);
    QTimer::singleShot(1500, this, [this, phaseMs] {
        m_diag->resetStats();
        m_diag->sampleNow();
        QTimer::singleShot(phaseMs, this, [this, phaseMs] {
            finishPhase(QStringLiteral("idle"));
            // Phase 2: animated scene + glass components (ordinary interaction load).
            m_root->setProperty("animate", true);
            QTimer::singleShot(1500, this, [this, phaseMs] {
                m_diag->resetStats();
                m_diag->sampleNow();
                QTimer::singleShot(phaseMs, this, [this, phaseMs] {
                    finishPhase(QStringLiteral("animated"));
                    // Phase 3: stress: many moving glass surfaces on top.
                    m_root->setProperty("stressCount", m_options.stressSurfaces);
                    QTimer::singleShot(1500, this, [this, phaseMs] {
                        m_diag->resetStats();
                        m_diag->sampleNow();
                        QTimer::singleShot(phaseMs, this, [this] {
                            finishPhase(QStringLiteral("stress"));
                            m_root->setProperty("stressCount", 0);
                            m_root->setProperty("animate", false);
                            // Phase 4: back to idle; compare RSS against phase 1 (leak hint).
                            QTimer::singleShot(3000, this, [this] {
                                m_diag->resetStats();
                                m_diag->sampleNow();
                                QTimer::singleShot(3000, this, [this] {
                                    finishPhase(QStringLiteral("idleAfter"));
                                    writeBenchmark();
                                });
                            });
                        });
                    });
                });
            });
        });
    });
}

void LabAutomation::finishPhase(const QString &name)
{
    m_diag->sampleNow();
    const QVariantMap snap = m_diag->snapshot();
    m_peakResidentMB = std::max(m_peakResidentMB, m_diag->residentMB());
    QJsonObject phase = QJsonObject::fromVariantMap(snap);
    m_results.insert(name, phase);
    fprintf(stdout, "[%s] fps=%.1f frame avg=%.2fms p95=%.2fms max=%.2fms cpu(1 core)=%.2f%% rss=%.1fMB tex(est)=%.1fMB\n",
            qPrintable(name), m_diag->fps(), m_diag->frameTimeAvg(), m_diag->frameTimeP95(), m_diag->frameTimeMax(),
            m_diag->cpuPercent(), m_diag->residentMB(), m_diag->estimatedTextureMB());
    fflush(stdout);
}

void LabAutomation::writeBenchmark()
{
    QJsonObject meta;
    meta.insert(QStringLiteral("timestamp"), QDateTime::currentDateTimeUtc().toString(Qt::ISODate));
    meta.insert(QStringLiteral("qtVersion"), QString::fromLatin1(qVersion()));
    meta.insert(QStringLiteral("os"), QSysInfo::prettyProductName());
    meta.insert(QStringLiteral("cpuArch"), QSysInfo::currentCpuArchitecture());
    meta.insert(QStringLiteral("graphicsApi"), GlassEngine::graphicsApiName(m_window));
    meta.insert(QStringLiteral("quality"), GlassEngine::instance()->qualityName());
    meta.insert(QStringLiteral("windowSize"), QStringLiteral("%1x%2").arg(m_window->width()).arg(m_window->height()));
    meta.insert(QStringLiteral("devicePixelRatio"), m_window->effectiveDevicePixelRatio());
    if (auto *screen = m_window->screen())
        meta.insert(QStringLiteral("refreshRate"), screen->refreshRate());
    meta.insert(QStringLiteral("phaseSeconds"), m_options.benchmarkSeconds);
    meta.insert(QStringLiteral("stressSurfaces"), m_options.stressSurfaces);
    meta.insert(QStringLiteral("peakResidentMB"), m_peakResidentMB);
    m_results.insert(QStringLiteral("meta"), meta);

    const QString out = m_options.benchmarkOut.isEmpty() ? QStringLiteral("benchmark.json") : m_options.benchmarkOut;
    QDir().mkpath(QFileInfo(out).absolutePath());
    QFile f(out);
    if (f.open(QIODevice::WriteOnly))
        f.write(QJsonDocument(m_results).toJson(QJsonDocument::Indented));
    fprintf(stdout, "benchmark written to %s\n", qPrintable(QFileInfo(out).absoluteFilePath()));
    fflush(stdout);
    QCoreApplication::exit(0);
}
