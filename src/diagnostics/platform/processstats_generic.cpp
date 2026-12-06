// SPDX-License-Identifier: MIT
// Fallback for platforms without a dedicated implementation (macOS, Android, iOS are not
// yet implemented or tested). Reports "not available" instead of guessing.
#include "diagnostics/processstats.h"

#include <QSysInfo>

namespace JadroGlass::ProcessStats {

Sample sample()
{
    return {};
}

QString platformName()
{
    return QSysInfo::productType() + QStringLiteral(" (process stats unavailable)");
}

} // namespace JadroGlass::ProcessStats
