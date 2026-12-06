// SPDX-License-Identifier: MIT
#include "diagnostics/processstats.h"

#include <cstdio>
#include <sys/resource.h>
#include <unistd.h>

namespace JadroGlass::ProcessStats {

Sample sample()
{
    Sample s;
    if (FILE *f = std::fopen("/proc/self/statm", "r")) {
        unsigned long size = 0, resident = 0, shared = 0, text = 0, lib = 0, data = 0;
        if (std::fscanf(f, "%lu %lu %lu %lu %lu %lu", &size, &resident, &shared, &text, &lib, &data) >= 6) {
            const long page = sysconf(_SC_PAGESIZE);
            s.residentBytes = uint64_t(resident) * uint64_t(page);
            s.privateBytes = uint64_t(data) * uint64_t(page);
            s.valid = true;
        }
        std::fclose(f);
    }
    rusage ru{};
    if (getrusage(RUSAGE_SELF, &ru) == 0) {
        s.cpuSeconds = double(ru.ru_utime.tv_sec) + ru.ru_utime.tv_usec / 1e6
                     + double(ru.ru_stime.tv_sec) + ru.ru_stime.tv_usec / 1e6;
    }
    return s;
}

QString platformName()
{
    return QStringLiteral("Linux");
}

} // namespace JadroGlass::ProcessStats
