// SPDX-License-Identifier: MIT
// Jadro Glass Lab main window.
//
// Layout follows how macOS uses Liquid Glass: glass is a functional layer that FLOATS above
// opaque content; it is not the material of the whole window.
//
//   content (opaque) - the scene: real content the glass refracts (photo, article, ...)
//   backdrop         - GlassBackdrop: ONE shared capture of `scene` for the floating glass
//   glass layer      - sidebar, toolbar groups and the page's controls, floating with shadow
//   inspector        - SOLID panel (a form is content, not glass); its controls refract it
//   status bar       - plain text strip (diagnostics are information, not chrome)
import QtQuick
import QtQuick.Window
import Jadro.Glass

Window {
    id: lab

    width: 1480
    height: 920
    minimumWidth: 1100
    minimumHeight: 700
    visible: true
    color: "#161618"
    title: qsTr("Jadro Glass Lab")

    // Start-up options (set by main.cpp from the command line).
    property string startPage: ""
    property string startScene: ""
    property bool demoPress: false

    // Lab state
    property int pageIndex: 0
    property int sceneIndex: 0
    property bool animate: true
    property bool showObjects: false
    property bool showHud: true
    property bool showInspector: true
    property real cornerRadius: 28
    property bool lightFollowsPointer: false
    property bool chromeUsesDemoMaterial: false
    property int stressCount: 0
    property real sceneSpeed: 1.0

    readonly property GlassMaterial demoMaterial: GlassEngine.defaultMaterial
    readonly property GlassMaterial chromeMat: chromeUsesDemoMaterial ? GlassEngine.defaultMaterial : chromeMaterial

    readonly property var pages: [
        { key: "playground", title: qsTr("Playground"), icon: "sparkles" },
        { key: "components", title: qsTr("Components"), icon: "grid" },
        { key: "morph", title: qsTr("Morph & Merge"), icon: "drop" },
        { key: "compare", title: qsTr("Compare"), icon: "split" },
        { key: "optics", title: qsTr("Optics"), icon: "eye" },
        { key: "performance", title: qsTr("Performance"), icon: "gauge" },
        { key: "presets", title: qsTr("Presets"), icon: "layers" }
    ]
    readonly property var scenes: [
        { key: "gallery", title: qsTr("Gallery"), icon: "grid" },
        { key: "photo", title: qsTr("Photo"), icon: "photo" },
        { key: "article", title: qsTr("Scrolling article"), icon: "bubble" },
        { key: "aurora", title: qsTr("Aurora"), icon: "sparkles" },
        { key: "checker", title: qsTr("Checkerboard"), icon: "grid" },
        { key: "grid", title: qsTr("Grid"), icon: "sidebar" },
        { key: "stripes", title: qsTr("Stripes"), icon: "chart" },
        { key: "rings", title: qsTr("Rings"), icon: "circle" },
        { key: "light", title: qsTr("Light"), icon: "sun" },
        { key: "dark", title: qsTr("Dark"), icon: "moon" }
    ]

    function backdropBreakdown() {
        return backdrop.textureBreakdown();
    }

    function indexOfKey(list, key) {
        for (let i = 0; i < list.length; ++i)
            if (list[i].key === key)
                return i;
        return -1;
    }

    Component.onCompleted: {
        // Apple's default is the regular variant (frosted, clear lensing rim); Clear is for
        // controls over rich media. The inspector's Clear button switches.
        GlassEngine.defaultMaterial.applyVariant(GlassMaterial.Regular);
        const p = indexOfKey(pages, startPage);
        if (p >= 0) pageIndex = p;
        const s = indexOfKey(scenes, startScene);
        if (s >= 0) sceneIndex = s;
    }

    // Chrome material: frosted "regular" glass, independent from the material under test.
    GlassMaterial {
        id: chromeMaterial
        // Sidebar / toolbar glass: frosted enough for legibility, but a thick slab with a wide
        // clear bevel, so the rim visibly lenses the content and catches the light.
        Component.onCompleted: {
            applyVariant(GlassMaterial.Regular);
            thickness = 36;
            bezelWidth = 36;
            edgeCurvature = 0.1;
            refraction = 1.1;
            magnification = 0;   // large panels do not magnify, only their rim lenses
            blur = 0.5;
            transparency = 0.86;
            specular = 0.6;
            fresnel = 0.8;
            dispersion = 0.0;
            tint = "#1E1E22";
            tintAmount = 0.12;
            shadow = 0.55;
        }
    }

    // Sidebar material (macOS 27): restrained regular glass. It is a large surface carrying a
    // lot of text, so it is frosted, barely lenses (only its trailing rim), has no dispersion
    // and no magnification. Expressive glass is kept for small floating controls.
    GlassMaterial {
        id: sidebarMaterial
        // Regular-variant Liquid Glass: frosted interior for legible text, but the same thick
        // lensing rim as every other glass element (clear bevel, Fresnel edge, slight
        // chromatic aberration), so it reads as a glass slab rather than a blur overlay.
        Component.onCompleted: {
            applyVariant(GlassMaterial.Regular);
            thickness = 34;
            bezelWidth = 40;
            edgeCurvature = 0.0;
            refraction = 0.95;
            magnification = 0;
            dispersion = 0.0;
            blur = 0.28;
            roughness = 0.0;
            transparency = 0.95;
            adaptivity = 0.7;   // large element: adapts its tone to stay legible
            saturation = 1.2;
            specular = 0.6;
            fresnel = 1.0;
            tint = "#1E1E22";
            tintAmount = 0.12;
            shadow = 0.5;
        }
    }

    // Appearance follows the content, as with macOS light / dark mode: over light content the
    // glass glyphs and labels switch to dark ink (Apple flips small elements automatically).
    Binding {
        target: GlassStyle
        property: "dark"
        value: lab.scenes[lab.sceneIndex].key !== "light"
    }

    GlassFrameClock {
        id: clock
        running: lab.animate
        speed: lab.sceneSpeed
    }

    // ------------------------------------------------------------------ content behind glass
    readonly property real inspectorWidth: showInspector ? 308 : 0

    Item {
        id: scene
        width: lab.width - lab.inspectorWidth
        height: lab.height - hud.height
        clip: true
        SceneHost {
            anchors.fill: parent
            sceneKey: lab.scenes[lab.sceneIndex].key
            time: clock.time
            animate: lab.animate
        }
        MovingObjects {
            anchors.fill: parent
            visible: lab.showObjects
            time: clock.time
        }
    }

    GlassBackdrop {
        id: backdrop
        sourceItem: scene
    }

    // ------------------------------------------------------------------ dynamic light
    HoverHandler {
        id: pointer
        onPointChanged: {
            if (!lab.lightFollowsPointer)
                return;
            const dx = point.position.x - lab.width / 2;
            const dy = point.position.y - lab.height / 2;
            // Light comes from where the pointer is (screen space angle).
            lab.demoMaterial.lightAngle = Math.atan2(dy, dx) * 180 / Math.PI;
        }
    }

    // ------------------------------------------------------------------ stage (pages)
    Item {
        id: stage
        x: sidebar.x + sidebar.width + 24
        y: 72
        width: scene.width - x - 24
        height: scene.height - y - 20

        Loader {
            id: pageLoader
            anchors.fill: parent
            asynchronous: false
            source: "pages/" + ({
                playground: "PlaygroundPage.qml", components: "ComponentsPage.qml", morph: "MorphPage.qml",
                compare: "ComparePage.qml", optics: "OpticsPage.qml", performance: "PerformancePage.qml",
                presets: "PresetsPage.qml"
            })[lab.pages[lab.pageIndex].key]
            onLoaded: item.lab = lab
        }

        // Stress test: N glass lenses orbiting over the scene.
        Repeater {
            model: lab.stressCount
            delegate: GlassSurface {
                required property int index
                readonly property real phase: index * 2.399
                width: 90 + (index % 3) * 30
                height: width * (index % 2 ? 0.6 : 1.0)
                radius: Math.min(width, height) / 2
                x: stage.width / 2 - width / 2 + Math.cos(clock.time * 0.6 + phase) * stage.width * 0.38
                y: stage.height / 2 - height / 2 + Math.sin(clock.time * 0.8 + phase * 1.3) * stage.height * 0.36
                z: 50
            }
        }
    }

    // ------------------------------------------------------------------ floating glass
    // macOS 27 edge-to-edge sidebar: overhangs the leading, top and bottom window edges by
    // `bleed` (clipped by the window) so only its trailing edge shows a rim; content flows
    // behind it.
    readonly property real sidebarBleed: 40
    GlassSidebar {
        id: sidebar
        x: -lab.sidebarBleed
        y: -lab.sidebarBleed
        width: 232 + lab.sidebarBleed
        height: scene.height + 2 * lab.sidebarBleed
        radius: 26
        insetLeft: lab.sidebarBleed
        insetTop: lab.sidebarBleed
        insetBottom: lab.sidebarBleed
        title: qsTr("Jadro Glass Lab")
        material: lab.chromeUsesDemoMaterial ? GlassEngine.defaultMaterial : sidebarMaterial
        model: lab.pages
        currentIndex: lab.pageIndex
        onActivated: (i) => lab.pageIndex = i
        footer: [
            Text {
                text: qsTr("Quality")
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
            },
            GlassSegmentedControl {
                width: parent.width
                height: 30
                material: lab.chromeMat
                model: ["Ultra", "High", "Bal.", "Low"]
                currentIndex: GlassEngine.quality
                onActivated: (i) => GlassEngine.quality = i
            },
            Text {
                width: parent.width
                text: GlassEngine.realRefraction ? qsTr("Real refraction · %1").arg(GlassEngine.qualityName)
                                                 : qsTr("FALLBACK: blur only (no refraction)")
                color: GlassEngine.realRefraction ? GlassStyle.secondaryLabel : GlassStyle.warning
                wrapMode: Text.WordWrap
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
            }
        ]
    }

    // Window title: plain text over the content, like a macOS Tahoe toolbar title.
    Text {
        id: pageTitle
        x: stage.x
        anchors.verticalCenter: sceneGroup.verticalCenter
        text: lab.pages[lab.pageIndex].title
        color: GlassStyle.label
        style: Text.Raised
        styleColor: "#55000000"
        font.family: GlassStyle.fontFamily
        font.pixelSize: 17
        font.weight: Font.Bold
    }

    // Toolbar groups: two small glass capsules, borderless glyphs inside.
    GlassToolbar {
        id: sceneGroup
        x: scene.width - width - 20
        y: 14
        material: lab.chromeMat
        GlassButton {
            id: scenePicker
            height: 34
            iconName: lab.scenes[lab.sceneIndex].icon
            text: lab.scenes[lab.sceneIndex].title + "  ▾"
            material: lab.chromeMat
            onClicked: sceneMenu.open()
        }
        Rectangle { width: 1; height: 20; color: GlassStyle.separator; anchors.verticalCenter: parent.verticalCenter }
        GlassIconButton {
            width: 34; height: 34
            icon: lab.animate ? "pause" : "play"
            toolTip: lab.animate ? qsTr("Pause scene") : qsTr("Animate scene")
            material: lab.chromeMat
            onClicked: lab.animate = !lab.animate
        }
        GlassIconButton {
            width: 34; height: 34
            icon: "cube"
            toolTip: qsTr("Moving objects")
            material: lab.chromeMat
            checkable: true
            checked: lab.showObjects
            onClicked: lab.showObjects = checked
        }
        GlassIconButton {
            width: 34; height: 34
            icon: "sliders"
            toolTip: qsTr("Inspector")
            material: lab.chromeMat
            checkable: true
            checked: lab.showInspector
            onClicked: lab.showInspector = checked
        }
    }

    // ------------------------------------------------------------------ solid content panels
    Inspector {
        id: inspector
        visible: lab.showInspector
        x: scene.width
        width: lab.inspectorWidth
        height: scene.height
        lab: lab
        material: lab.chromeMat
    }

    HudBar {
        id: hud
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: lab.showHud
        height: lab.showHud ? 28 : 0
    }

    GlassMenu {
        id: sceneMenu
        parent: lab.contentItem
        anchors.fill: parent
        target: scenePicker
        material: lab.chromeMat
        menuWidth: 200
        model: lab.scenes.map(sc => ({ text: sc.title, icon: sc.icon }))
        onTriggered: (i) => lab.sceneIndex = i
    }
}
