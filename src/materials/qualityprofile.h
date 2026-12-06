// SPDX-License-Identifier: MIT
// Quality profiles: which shader variant and how much texture resolution the engine uses.
#pragma once

#include <QString>
#include <QUrl>

namespace JadroGlass {

enum class Quality { Ultra = 0, High = 1, Balanced = 2, Low = 3 };

struct QualityProfile {
    Quality quality;
    const char *name;
    // Resolution of the shared backdrop capture relative to device pixels.
    double captureScale;
    // Dual-Kawase pyramid depth (wide blur = level N). Low uses fewer levels.
    int blurLevels;
    // Shader variant compiled from shaders/glass.frag with -DJG_QUALITY=n.
    const char *shader;
    bool realRefraction;   // false only for Low: explicitly a conventional blur fallback
    bool dispersion;       // per-channel refraction samples
    bool microRoughness;   // procedural micro-normal scatter
    const char *summary;
};

const QualityProfile &qualityProfile(Quality q);
QUrl shaderUrl(const char *name);

} // namespace JadroGlass
