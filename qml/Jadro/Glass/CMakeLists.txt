# Jadro.Glass: the reusable glass library (C++ engine + QML components + shaders).
set(JG_SRC ${PROJECT_SOURCE_DIR}/src)
set(JG_SHADERS ${PROJECT_SOURCE_DIR}/shaders)

qt_add_library(jadroglass STATIC)

set(JG_PLATFORM_SOURCES)
if(WIN32)
    list(APPEND JG_PLATFORM_SOURCES ${JG_SRC}/diagnostics/platform/processstats_win.cpp)
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    list(APPEND JG_PLATFORM_SOURCES ${JG_SRC}/diagnostics/platform/processstats_linux.cpp)
else()
    list(APPEND JG_PLATFORM_SOURCES ${JG_SRC}/diagnostics/platform/processstats_generic.cpp)
endif()

set_source_files_properties(GlassStyle.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(GlassEffectLayer.qml PROPERTIES QT_QML_INTERNAL_TYPE TRUE)

qt_add_qml_module(jadroglass
    URI Jadro.Glass
    VERSION 1.0
    OUTPUT_DIRECTORY ${QT_QML_OUTPUT_DIRECTORY}/Jadro/Glass
    QML_FILES
        GlassStyle.qml
        GlassBackdrop.qml
        GlassEffectLayer.qml
        GlassSurface.qml
        GlassShape.qml
        GlassContainer.qml
        GlassIcon.qml
        GlassButton.qml
        GlassIconButton.qml
        GlassSwitch.qml
        GlassSlider.qml
        GlassSegmentedControl.qml
        GlassToolbar.qml
        GlassSidebar.qml
        GlassPopover.qml
        GlassMenu.qml
        GlassSearchBar.qml
        GlassDialog.qml
        StandardSurface.qml
    SOURCES
        ${JG_SRC}/materials/glassmaterial.h ${JG_SRC}/materials/glassmaterial.cpp
        ${JG_SRC}/materials/qualityprofile.h ${JG_SRC}/materials/qualityprofile.cpp
        ${JG_SRC}/materials/presetstore.h ${JG_SRC}/materials/presetstore.cpp
        ${JG_SRC}/rendering/glassengine.h ${JG_SRC}/rendering/glassengine.cpp
        ${JG_SRC}/rendering/glassbackdropitem.h ${JG_SRC}/rendering/glassbackdropitem.cpp
        ${JG_SRC}/rendering/glasssurfaceitem.h ${JG_SRC}/rendering/glasssurfaceitem.cpp
        ${JG_SRC}/geometry/glassgeometry.h ${JG_SRC}/geometry/glassgeometry.cpp
        ${JG_SRC}/animation/glassspring.h ${JG_SRC}/animation/glassspring.cpp
        ${JG_SRC}/animation/frameclock.h ${JG_SRC}/animation/frameclock.cpp
        ${JG_SRC}/diagnostics/processstats.h
        ${JG_SRC}/diagnostics/glassdiagnostics.h ${JG_SRC}/diagnostics/glassdiagnostics.cpp
        ${JG_PLATFORM_SOURCES}
)

target_include_directories(jadroglass PUBLIC
    ${JG_SRC}
    ${JG_SRC}/materials
    ${JG_SRC}/rendering
    ${JG_SRC}/geometry
    ${JG_SRC}/animation
    ${JG_SRC}/diagnostics)

target_link_libraries(jadroglass PUBLIC Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)
# QRhi texture readback for adaptive glyph luminance (rhi/qrhi.h, semi-public API).
find_package(Qt6 REQUIRED COMPONENTS GuiPrivate)
target_link_libraries(jadroglass PRIVATE Qt6::GuiPrivate)
if(WIN32)
    target_link_libraries(jadroglass PRIVATE psapi)
endif()

# One optical shader, four quality variants (see docs/rendering-pipeline.md).
foreach(variant IN ITEMS "ultra:3" "high:2" "balanced:1" "fallback:0")
    string(REPLACE ":" ";" parts ${variant})
    list(GET parts 0 name)
    list(GET parts 1 level)
    qt_add_shaders(jadroglass "jadroglass_shader_${name}"
        PREFIX "/jadroglass/shaders"
        BASE ${JG_SHADERS}
        DEFINES JG_QUALITY=${level}
        FILES ${JG_SHADERS}/glass.frag
        OUTPUTS glass_${name}.frag.qsb)
endforeach()

qt_add_shaders(jadroglass "jadroglass_shaders_blur"
    PREFIX "/jadroglass/shaders"
    BASE ${JG_SHADERS}
    FILES
        ${JG_SHADERS}/kawase_down.frag
        ${JG_SHADERS}/kawase_up.frag
        ${JG_SHADERS}/standard.frag)

file(GLOB JG_PRESETS CONFIGURE_DEPENDS ${PROJECT_SOURCE_DIR}/presets/*.json)
qt_add_resources(jadroglass "jadroglass_presets"
    PREFIX "/jadroglass/presets"
    BASE ${PROJECT_SOURCE_DIR}/presets
    FILES ${JG_PRESETS})
