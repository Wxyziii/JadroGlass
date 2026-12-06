// SPDX-License-Identifier: MIT
// GlassBackdropItem: one shared backdrop capture for every glass surface in a window.
//
// The backdrop renders `sourceItem` (the content behind the glass) into ONE offscreen
// texture and derives a dual-Kawase blur pyramid from it on the GPU. All glass surfaces
// sample these shared textures; no surface allocates its own capture. Each frame (on the
// GUI thread, after animations advance and before scene-graph sync) the backdrop maps every
// registered surface into capture-texture coordinates, so moving/scaling glass and moving
// content stay in lockstep without a frame of lag.
//
// The QML part (qml/Jadro/Glass/GlassBackdrop.qml) builds the ShaderEffectSource chain and
// hands the texture providers back via sharpTexture / blurTexture / wideTexture.
#pragma once

#include <QImage>
#include <QPointer>
#include <QSharedPointer>
#include <QTimer>
#include <QQuickItem>
#include <QVariantList>
#include <memory>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass {

class GlassSurfaceItem;
}
namespace JadroGlass {

class GlassBackdropItem : public QQuickItem
{
    Q_OBJECT
    QML_NAMED_ELEMENT(GlassBackdropBase)

    Q_PROPERTY(QQuickItem *sourceItem READ sourceItem WRITE setSourceItem NOTIFY sourceItemChanged)
    Q_PROPERTY(bool regionOfInterest READ regionOfInterest WRITE setRegionOfInterest NOTIFY captureChanged)
    Q_PROPERTY(qreal roiPadding READ roiPadding WRITE setRoiPadding NOTIFY captureChanged)
    Q_PROPERTY(qreal captureScale READ captureScale WRITE setCaptureScale RESET resetCaptureScale NOTIFY captureChanged)
    Q_PROPERTY(qreal effectiveCaptureScale READ effectiveCaptureScale NOTIFY captureChanged)
    Q_PROPERTY(QRectF captureRect READ captureRect NOTIFY captureChanged)
    Q_PROPERTY(QSize captureTextureSize READ captureTextureSize NOTIFY captureChanged)
    Q_PROPERTY(QVariantList levelSizes READ levelSizes NOTIFY captureChanged)
    Q_PROPERTY(int blurLevels READ blurLevels NOTIFY captureChanged)
    Q_PROPERTY(qreal blurSpread READ blurSpread WRITE setBlurSpread NOTIFY blurSpreadChanged)
    Q_PROPERTY(qreal devicePixelRatio READ devicePixelRatio NOTIFY captureChanged)
    Q_PROPERTY(QQuickItem *sharpTexture READ sharpTexture WRITE setSharpTexture NOTIFY texturesChanged)
    Q_PROPERTY(QQuickItem *blurTexture READ blurTexture WRITE setBlurTexture NOTIFY texturesChanged)
    Q_PROPERTY(QQuickItem *wideTexture READ wideTexture WRITE setWideTexture NOTIFY texturesChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY texturesChanged)
    Q_PROPERTY(int surfaceCount READ surfaceCount NOTIFY surfacesChanged)
    Q_PROPERTY(qint64 estimatedTextureBytes READ estimatedTextureBytes NOTIFY captureChanged)
    Q_PROPERTY(int geometryUpdates READ geometryUpdates NOTIFY statsChanged)

public:
    explicit GlassBackdropItem(QQuickItem *parent = nullptr);
    ~GlassBackdropItem() override;

    QQuickItem *sourceItem() const { return m_source; }
    void setSourceItem(QQuickItem *item);
    bool regionOfInterest() const { return m_roi; }
    void setRegionOfInterest(bool on);
    qreal roiPadding() const { return m_roiPadding; }
    void setRoiPadding(qreal p);
    qreal captureScale() const { return m_captureScale; }
    void setCaptureScale(qreal s);
    void resetCaptureScale() { setCaptureScale(-1); }
    qreal effectiveCaptureScale() const;
    QRectF captureRect() const { return m_captureRect; }
    QSize captureTextureSize() const { return m_textureSize; }
    QVariantList levelSizes() const;
    QSize levelSize(int level) const;
    int blurLevels() const;
    qreal blurSpread() const { return m_blurSpread; }
    void setBlurSpread(qreal s);
    qreal devicePixelRatio() const { return m_dpr; }

    QQuickItem *sharpTexture() const { return m_sharp; }
    void setSharpTexture(QQuickItem *t);
    QQuickItem *blurTexture() const { return m_blur; }
    void setBlurTexture(QQuickItem *t);
    QQuickItem *wideTexture() const { return m_wide; }
    void setWideTexture(QQuickItem *t);
    bool ready() const { return m_source && m_sharp && m_blur && m_wide; }

    int surfaceCount() const { return int(m_surfaces.size()); }
    qint64 estimatedTextureBytes() const;
    // Bytes actually requested from the GPU for each pass, (name, w, h) for diagnostics.
    Q_INVOKABLE QVariantList textureBreakdown() const;
    int geometryUpdates() const { return m_geometryUpdates; }

    void registerSurface(GlassSurfaceItem *s);
    void unregisterSurface(GlassSurfaceItem *s);

    // Recomputes the capture rectangle and every surface's mapping. Normally driven by the
    // window's afterAnimating signal; public for tests.
    Q_INVOKABLE void updateGeometry();

Q_SIGNALS:
    void sourceItemChanged();
    void captureChanged();
    void blurSpreadChanged();
    void texturesChanged();
    void surfacesChanged();
    void statsChanged();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    void componentComplete() override;

private:
    void attachWindow(QQuickWindow *w);
    QRectF computeCaptureRect() const;
    void setCapture(const QRectF &rect);
    void maybeSampleLuminance();
    void updateLuminance();

    QPointer<QQuickItem> m_source;
    QPointer<QQuickItem> m_sharp;
    QPointer<QQuickItem> m_blur;
    QPointer<QQuickItem> m_wide;
    QPointer<QQuickWindow> m_window;
    QMetaObject::Connection m_frameConnection;
    QMetaObject::Connection m_dprConnection;
    QList<GlassSurfaceItem *> m_surfaces;
    QRectF m_captureRect;
    QSize m_textureSize{1, 1};
    qreal m_captureScale = -1;   // < 0: follow GlassEngine
    qreal m_roiPadding = 64;
    qreal m_blurSpread = 1.5;
    qreal m_dpr = 1.0;
    bool m_roi = false;
    int m_geometryUpdates = 0;
    // Adaptive glyph colour. The wide blur texture is read back from the GPU after a frame the
    // scene really rendered, at most 4x/s; a frame that only catches up a readback adds none.
    // Unlike grabToImage(), a readback changes nothing in the scene, so live captures are not
    // re-rendered and an idle window stays idle (no frames at all). The render-thread half
    // lives in LumaReadback (shared, see the .cpp) so it never touches this item, which the
    // GUI thread may delete while a frame renders.
    struct LumaReadback;
    void syncLuminance();
    void acceptLuminance(const QImage &image, const QRectF &rect);
    QTimer m_lumaTimer;
    QImage m_luma;
    QRectF m_lumaRect;   // source rectangle the current readback covers
    QMetaObject::Connection m_syncConnection;
    QMetaObject::Connection m_renderConnection;
    std::shared_ptr<LumaReadback> m_readback;
    int m_forceSerialSeen = 0;
};

} // namespace JadroGlass
