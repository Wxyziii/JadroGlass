// SPDX-License-Identifier: MIT
// GlassEngine: process-wide state of the glass renderer (quality profile, default material,
// shared backdrop registry, animation policy). Exposed to QML as the GlassEngine singleton.
#pragma once

#include "materials/glassmaterial.h"
#include "materials/qualityprofile.h"
#include "rendering/glassbackdropitem.h"

#include <QHash>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QQuickItem>
#include <QQuickWindow>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

namespace JadroGlass {

class GlassEngine : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QualityLevel quality READ quality WRITE setQuality NOTIFY qualityChanged)
    Q_PROPERTY(QString qualityName READ qualityName NOTIFY qualityChanged)
    Q_PROPERTY(QString qualitySummary READ qualitySummary NOTIFY qualityChanged)
    Q_PROPERTY(bool realRefraction READ realRefraction NOTIFY qualityChanged)
    Q_PROPERTY(bool dispersionEnabled READ dispersionEnabled NOTIFY qualityChanged)
    Q_PROPERTY(int blurLevels READ blurLevels NOTIFY qualityChanged)
    Q_PROPERTY(QUrl shaderSource READ shaderSource NOTIFY qualityChanged)
    Q_PROPERTY(QUrl fallbackShaderSource READ fallbackShaderSource CONSTANT)
    Q_PROPERTY(qreal captureScale READ captureScale WRITE setCaptureScale NOTIFY captureScaleChanged)
    Q_PROPERTY(JadroGlass::GlassMaterial *defaultMaterial READ defaultMaterial CONSTANT)
    Q_PROPERTY(int frameRateLimit READ frameRateLimit WRITE setFrameRateLimit NOTIFY frameRateLimitChanged)
    Q_PROPERTY(bool animationsEnabled READ animationsEnabled NOTIFY animationsEnabledChanged)
    Q_PROPERTY(bool autoPauseWhenIdle READ autoPauseWhenIdle WRITE setAutoPauseWhenIdle NOTIFY animationsEnabledChanged)
    Q_PROPERTY(int idleTimeout READ idleTimeout WRITE setIdleTimeout NOTIFY idleTimeoutChanged)
    Q_PROPERTY(bool userIdle READ userIdle NOTIFY animationsEnabledChanged)
    Q_PROPERTY(bool windowHidden READ windowHidden NOTIFY animationsEnabledChanged)
    Q_PROPERTY(bool reduceMotion READ reduceMotion WRITE setReduceMotion NOTIFY reduceMotionChanged)
    // Accessibility: frostier, more opaque materials (standard materials become solid).
    Q_PROPERTY(bool reduceTransparency READ reduceTransparency WRITE setReduceTransparency NOTIFY accessibilityChanged)
    // Accessibility: higher-contrast glass with a defined border.
    Q_PROPERTY(bool increaseContrast READ increaseContrast WRITE setIncreaseContrast NOTIFY accessibilityChanged)
    Q_PROPERTY(int debugView READ debugView WRITE setDebugView NOTIFY debugViewChanged)
    Q_PROPERTY(int liveSurfaceCount READ liveSurfaceCount NOTIFY countsChanged)
    Q_PROPERTY(int liveBackdropCount READ liveBackdropCount NOTIFY countsChanged)
    Q_PROPERTY(qint64 estimatedTextureBytes READ estimatedTextureBytes NOTIFY countsChanged)

public:
    enum QualityLevel { Ultra = 0, High = 1, Balanced = 2, Low = 3 };
    Q_ENUM(QualityLevel)

    enum DebugView { DebugOff = 0, DebugDisplacement, DebugNormals, DebugHeight, DebugLuminance };
    Q_ENUM(DebugView)

    static GlassEngine *instance();
    static GlassEngine *create(QQmlEngine *, QJSEngine *);

    QualityLevel quality() const { return m_quality; }
    void setQuality(QualityLevel q);
    Q_INVOKABLE void setQualityByName(const QString &name);
    const QualityProfile &profile() const { return qualityProfile(Quality(m_quality)); }
    QString qualityName() const { return QString::fromLatin1(profile().name); }
    QString qualitySummary() const { return QString::fromLatin1(profile().summary); }
    bool realRefraction() const { return profile().realRefraction; }
    bool dispersionEnabled() const { return profile().dispersion; }
    int blurLevels() const { return profile().blurLevels; }
    QUrl shaderSource() const { return shaderUrl(profile().shader); }
    QUrl fallbackShaderSource() const { return shaderUrl("glass_fallback"); }

    qreal captureScale() const { return m_captureScale; }
    void setCaptureScale(qreal s);

    GlassMaterial *defaultMaterial() const { return m_defaultMaterial; }

    int frameRateLimit() const { return m_frameRateLimit; }
    void setFrameRateLimit(int fps);

    bool animationsEnabled() const;
    bool autoPauseWhenIdle() const { return m_autoPause; }
    void setAutoPauseWhenIdle(bool on);
    int idleTimeout() const { return m_idleTimeoutSec; }
    void setIdleTimeout(int seconds);
    bool userIdle() const { return m_userIdle; }
    bool windowHidden() const { return m_windowHidden; }
    Q_INVOKABLE void noteActivity();

    bool reduceMotion() const { return m_reduceMotion; }
    void setReduceMotion(bool on);
    bool reduceTransparency() const { return m_reduceTransparency; }
    void setReduceTransparency(bool on) { if (on != m_reduceTransparency) { m_reduceTransparency = on; Q_EMIT accessibilityChanged(); } }
    bool increaseContrast() const { return m_increaseContrast; }
    void setIncreaseContrast(bool on) { if (on != m_increaseContrast) { m_increaseContrast = on; Q_EMIT accessibilityChanged(); } }

    int debugView() const { return m_debugView; }
    void setDebugView(int v);

    // Backdrop registry (one or more backdrops per window).
    void registerBackdrop(GlassBackdropItem *b);
    void unregisterBackdrop(GlassBackdropItem *b);
    Q_INVOKABLE JadroGlass::GlassBackdropItem *backdropFor(QQuickItem *item) const;
    QList<GlassBackdropItem *> backdrops() const;

    // Live object accounting (used by lifecycle / leak tests and diagnostics).
    int liveSurfaceCount() const { return s_surfaces; }
    int liveBackdropCount() const { return s_backdrops; }
    qint64 estimatedTextureBytes() const;
    static void surfaceCreated();
    static void surfaceDestroyed();

    Q_INVOKABLE void trackWindow(QQuickWindow *window);
    Q_INVOKABLE static QString graphicsApiName(QQuickWindow *window);
    Q_INVOKABLE QVariantList qualityProfiles() const;

Q_SIGNALS:
    void qualityChanged();
    void captureScaleChanged();
    void frameRateLimitChanged();
    void animationsEnabledChanged();
    void idleTimeoutChanged();
    void reduceMotionChanged();
    void accessibilityChanged();
    void debugViewChanged();
    void countsChanged();
    void backdropsChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    explicit GlassEngine(QObject *parent = nullptr);
    void updateWindowState();
    void setUserIdle(bool idle);

    QualityLevel m_quality = High;
    qreal m_captureScale = 1.0;
    GlassMaterial *m_defaultMaterial = nullptr;
    int m_frameRateLimit = 0;
    bool m_autoPause = true;
    int m_idleTimeoutSec = 20;
    bool m_userIdle = false;
    bool m_windowHidden = false;
    bool m_reduceMotion = false;
    bool m_reduceTransparency = false;
    bool m_increaseContrast = false;
    int m_debugView = 0;
    QTimer m_idleTimer;
    QList<QPointer<GlassBackdropItem>> m_backdrops;
    QList<QPointer<QQuickWindow>> m_windows;

    static inline int s_surfaces = 0;
    static inline int s_backdrops = 0;
    friend class GlassBackdropItem;
};

} // namespace JadroGlass
