// SPDX-License-Identifier: MIT
// Jadro Glass Lab: interactive test bench for the JadroGlass rendering engine.
#include "labautomation.h"
#include "rendering/glassengine.h"

#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlExtensionPlugin>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSGRendererInterface>

Q_IMPORT_QML_PLUGIN(Jadro_GlassPlugin)

using namespace JadroGlass;

static QSGRendererInterface::GraphicsApi parseBackend(const QString &name, bool *ok)
{
    *ok = true;
    const QString n = name.toLower();
    if (n == u"d3d11" || n == u"direct3d11")
        return QSGRendererInterface::Direct3D11;
    if (n == u"d3d12" || n == u"direct3d12")
        return QSGRendererInterface::Direct3D12;
    if (n == u"vulkan")
        return QSGRendererInterface::Vulkan;
    if (n == u"opengl" || n == u"gl")
        return QSGRendererInterface::OpenGL;
    if (n == u"metal")
        return QSGRendererInterface::Metal;
    *ok = false;
    return QSGRendererInterface::Unknown;
}

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("Jadro Glass Lab"));
    QGuiApplication::setOrganizationName(QStringLiteral("Jadro"));
    QGuiApplication::setApplicationVersion(QStringLiteral("0.1.0"));
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Interactive inspector for the JadroGlass Liquid Glass engine."));
    parser.addHelpOption();
    parser.addVersionOption();
    const QCommandLineOption backendOpt(QStringLiteral("backend"),
        QStringLiteral("Graphics API: d3d11, d3d12, vulkan, opengl, metal (default: platform choice)."), QStringLiteral("api"));
    const QCommandLineOption qualityOpt(QStringLiteral("quality"), QStringLiteral("Ultra, High, Balanced or Low."), QStringLiteral("profile"));
    const QCommandLineOption pageOpt(QStringLiteral("page"), QStringLiteral("Start page (playground, components, morph, compare, optics, performance, presets)."), QStringLiteral("page"));
    const QCommandLineOption sceneOpt(QStringLiteral("scene"), QStringLiteral("Background scene (gallery, photo, aurora, checker, grid, stripes, rings, article, light, dark)."), QStringLiteral("scene"));
    const QCommandLineOption sizeOpt(QStringLiteral("size"), QStringLiteral("Window size WxH."), QStringLiteral("WxH"));
    const QCommandLineOption shotOpt(QStringLiteral("screenshot"), QStringLiteral("Render, save a PNG of the window and exit."), QStringLiteral("file"));
    const QCommandLineOption shotDelayOpt(QStringLiteral("screenshot-delay"), QStringLiteral("Delay before the screenshot in ms (default 1200)."), QStringLiteral("ms"));
    const QCommandLineOption benchOpt(QStringLiteral("benchmark"), QStringLiteral("Run the benchmark with N seconds per phase and exit."), QStringLiteral("seconds"));
    const QCommandLineOption benchOutOpt(QStringLiteral("benchmark-out"), QStringLiteral("Benchmark JSON output path."), QStringLiteral("file"));
    const QCommandLineOption stressOpt(QStringLiteral("stress"), QStringLiteral("Moving glass surfaces in the stress phase (default 12)."), QStringLiteral("n"));
    const QCommandLineOption fpsOpt(QStringLiteral("fps-limit"), QStringLiteral("Animation frame-rate limit (0 = vsync)."), QStringLiteral("fps"));
    const QCommandLineOption staticOpt(QStringLiteral("static"), QStringLiteral("Start with background animation paused."));
    const QCommandLineOption debugOpt(QStringLiteral("debug-view"), QStringLiteral("0 off, 1 displacement, 2 normals, 3 height, 4 luminance."), QStringLiteral("n"));
    const QCommandLineOption pressOpt(QStringLiteral("demo-press"), QStringLiteral("Hold the demo buttons pressed (screenshots of press deformation)."));
    for (const auto &o : {backendOpt, qualityOpt, pageOpt, sceneOpt, sizeOpt, shotOpt, shotDelayOpt, benchOpt,
                          benchOutOpt, stressOpt, fpsOpt, staticOpt, debugOpt, pressOpt})
        parser.addOption(o);
    parser.process(app);

    if (parser.isSet(backendOpt)) {
        bool ok = false;
        const auto api = parseBackend(parser.value(backendOpt), &ok);
        if (!ok) {
            fprintf(stderr, "Unknown backend '%s'\n", qPrintable(parser.value(backendOpt)));
            return 1;
        }
        QQuickWindow::setGraphicsApi(api);
    }

    auto *engineState = GlassEngine::instance();
    if (parser.isSet(qualityOpt))
        engineState->setQualityByName(parser.value(qualityOpt));
    if (parser.isSet(fpsOpt))
        engineState->setFrameRateLimit(parser.value(fpsOpt).toInt());
    if (parser.isSet(debugOpt))
        engineState->setDebugView(parser.value(debugOpt).toInt());

    LabOptions options;
    options.screenshotPath = parser.value(shotOpt);
    if (parser.isSet(shotDelayOpt))
        options.screenshotDelayMs = parser.value(shotDelayOpt).toInt();
    options.benchmarkSeconds = parser.value(benchOpt).toInt();
    options.benchmarkOut = parser.value(benchOutOpt);
    if (parser.isSet(stressOpt))
        options.stressSurfaces = parser.value(stressOpt).toInt();
    const bool automated = !options.screenshotPath.isEmpty() || options.benchmarkSeconds > 0;
    if (automated)
        engineState->setAutoPauseWhenIdle(false);

    QVariantMap initial;
    initial.insert(QStringLiteral("startPage"), parser.value(pageOpt));
    initial.insert(QStringLiteral("startScene"), parser.value(sceneOpt));
    initial.insert(QStringLiteral("animate"), !parser.isSet(staticOpt));
    initial.insert(QStringLiteral("demoPress"), parser.isSet(pressOpt));
    if (parser.isSet(sizeOpt)) {
        const QStringList wh = parser.value(sizeOpt).split(QLatin1Char('x'));
        if (wh.size() == 2) {
            initial.insert(QStringLiteral("width"), wh[0].toInt());
            initial.insert(QStringLiteral("height"), wh[1].toInt());
        }
    }

    QQmlApplicationEngine engine;
    engine.setInitialProperties(initial);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("JadroGlassLab", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    QObject *root = engine.rootObjects().constFirst();
    auto *window = qobject_cast<QQuickWindow *>(root);
    if (!window)
        return 1;
    engineState->trackWindow(window);

    LabAutomation automation(window, root, options);
    if (automated)
        automation.start();

    return app.exec();
}
