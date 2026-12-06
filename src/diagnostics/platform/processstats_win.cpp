// SPDX-License-Identifier: MIT
#include "diagnostics/processstats.h"

#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <psapi.h>

namespace JadroGlass::ProcessStats {

Sample sample()
{
    Sample s;
    PROCESS_MEMORY_COUNTERS_EX pmc{};
    pmc.cb = sizeof(pmc);
    if (GetProcessMemoryInfo(GetCurrentProcess(), reinterpret_cast<PROCESS_MEMORY_COUNTERS *>(&pmc), sizeof(pmc))) {
        s.residentBytes = pmc.WorkingSetSize;
        s.privateBytes = pmc.PrivateUsage;
        s.valid = true;
    }
    FILETIME creation, exit, kernel, user;
    if (GetProcessTimes(GetCurrentProcess(), &creation, &exit, &kernel, &user)) {
        const auto toSec = [](FILETIME f) {
            ULARGE_INTEGER u;
            u.LowPart = f.dwLowDateTime;
            u.HighPart = f.dwHighDateTime;
            return double(u.QuadPart) / 1e7;   // 100 ns units
        };
        s.cpuSeconds = toSec(kernel) + toSec(user);
    }
    return s;
}

QString platformName()
{
    return QStringLiteral("Windows");
}

} // namespace JadroGlass::ProcessStats
