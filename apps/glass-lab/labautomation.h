// SPDX-License-Identifier: MIT
// Command-line automation for Jadro Glass Lab: deterministic screenshots and benchmarks.
#pragma once

#include <QJsonObject>
#include <QObject>
#include <QPointer>
#include <QQuickWindow>
#include <QString>

namespace JadroGlass {
class GlassDiagnostics;
}

struct LabOptions {
    QString screenshotPath;
    int screenshotDelayMs = 1200;
    int benchmarkSeconds = 0;
    QString benchmarkOut;
    int stressSurfaces = 12;
    QString page;
    QString scene;
};

class LabAutomation : public QObject
{
    Q_OBJECT
public:
    LabAutomation(QQuickWindow *window, QObject *root, const LabOptions &options, QObject *parent = nullptr);
    void start();

private:
    void takeScreenshot();
    void runBenchmark();
    void finishPhase(const QString &name);
    void writeBenchmark();

    QPointer<QQuickWindow> m_window;
    QPointer<QObject> m_root;
    LabOptions m_options;
    JadroGlass::GlassDiagnostics *m_diag = nullptr;
    QJsonObject m_results;
    double m_peakResidentMB = 0;
};
