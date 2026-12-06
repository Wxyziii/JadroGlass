qt_add_executable(glass-lab WIN32 MACOSX_BUNDLE
    main.cpp
    labautomation.h labautomation.cpp)

set_target_properties(glass-lab PROPERTIES OUTPUT_NAME "JadroGlassLab")

set(LAB_QML
    qml/Main.qml
    qml/LabSection.qml
    qml/ParamSlider.qml
    qml/Inspector.qml
    qml/HudBar.qml
    qml/Sparkline.qml
    qml/SceneHost.qml
    qml/MovingObjects.qml
    qml/ArticleScene.qml
    qml/DragResizeGlass.qml
    qml/LabCard.qml
    qml/pages/PlaygroundPage.qml
    qml/pages/ComponentsPage.qml
    qml/pages/MorphPage.qml
    qml/pages/ComparePage.qml
    qml/pages/OpticsPage.qml
    qml/pages/PerformancePage.qml
    qml/pages/PresetsPage.qml)

foreach(asset peaks.svg dunes.svg orbits.svg)
    set_source_files_properties(${PROJECT_SOURCE_DIR}/assets/${asset} PROPERTIES QT_RESOURCE_ALIAS assets/${asset})
endforeach()

qt_add_qml_module(glass-lab
    URI JadroGlassLab
    VERSION 1.0
    QML_FILES ${LAB_QML}
    RESOURCES
        ${PROJECT_SOURCE_DIR}/assets/peaks.svg
        ${PROJECT_SOURCE_DIR}/assets/dunes.svg
        ${PROJECT_SOURCE_DIR}/assets/orbits.svg)

qt_add_shaders(glass-lab "glass_lab_shaders"
    PREFIX "/glasslab/shaders"
    BASE ${CMAKE_CURRENT_SOURCE_DIR}/shaders
    FILES
        shaders/pattern.frag
        shaders/aurora.frag)

target_link_libraries(glass-lab PRIVATE
    jadroglass jadroglassplugin
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)

install(TARGETS glass-lab RUNTIME DESTINATION bin BUNDLE DESTINATION .)
