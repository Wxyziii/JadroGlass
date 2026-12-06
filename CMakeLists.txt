cmake_minimum_required(VERSION 3.21)

project(JadroGlass
    VERSION 0.1.0
    DESCRIPTION "GPU-accelerated Liquid Glass rendering library for JadroOS and Jadro Server"
    LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

option(JADROGLASS_BUILD_LAB "Build the Jadro Glass Lab application" ON)
option(JADROGLASS_BUILD_TESTS "Build the Qt Test suite" ON)
option(JADROGLASS_BUILD_BENCHMARKS "Build benchmark tools" ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 ShaderTools Test)
qt_standard_project_setup(REQUIRES 6.8)
qt_policy(SET QTP0004 NEW)

# All QML modules land in one tree so tooling (qmllint, qmlls) and the runtime agree.
set(QT_QML_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml)
set(QML_IMPORT_PATH ${QT_QML_OUTPUT_DIRECTORY} CACHE STRING "QML import path for tooling" FORCE)

if(MSVC)
    add_compile_options(/W4 /permissive- /Zc:__cplusplus /utf-8 /wd4127 /wd4702)
else()
    add_compile_options(-Wall -Wextra -Wpedantic)
endif()

# The engine library: C++ core + the Jadro.Glass QML module + compiled shaders.
add_subdirectory(qml/Jadro/Glass)

if(JADROGLASS_BUILD_LAB)
    add_subdirectory(apps/glass-lab)
endif()

if(JADROGLASS_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

if(JADROGLASS_BUILD_BENCHMARKS AND JADROGLASS_BUILD_LAB)
    add_subdirectory(benchmarks)
endif()
