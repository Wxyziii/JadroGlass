// SPDX-License-Identifier: MIT
#include "qualityprofile.h"

#include <array>

namespace JadroGlass {

namespace {
constexpr std::array<QualityProfile, 4> kProfiles{{
    {Quality::Ultra, "Ultra", 1.0, 5, "glass_ultra", true, true, true,
     "Full-resolution capture, per-channel dispersion, micro-roughness scatter, 5-level blur pyramid."},
    {Quality::High, "High", 1.0, 5, "glass_high", true, true, false,
     "Full-resolution capture, per-channel dispersion, 5-level blur pyramid."},
    {Quality::Balanced, "Balanced", 0.75, 4, "glass_balanced", true, false, false,
     "75% capture resolution, single-sample refraction (no dispersion)."},
    {Quality::Low, "Low", 0.5, 4, "glass_fallback", false, false, false,
     "FALLBACK: conventional blur + tint + rim. No refraction."},
}};
} // namespace

const QualityProfile &qualityProfile(Quality q)
{
    const int i = int(q);
    return kProfiles[(i >= 0 && i < int(kProfiles.size())) ? i : 1];
}

QUrl shaderUrl(const char *name)
{
    return QUrl(QStringLiteral("qrc:/jadroglass/shaders/%1.frag.qsb").arg(QLatin1StringView(name)));
}

} // namespace JadroGlass
