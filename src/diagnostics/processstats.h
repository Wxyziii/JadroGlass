// SPDX-License-Identifier: MIT
// Platform-isolated process statistics. One implementation per OS lives in platform/.
#pragma once

#include <QString>
#include <cstdint>

namespace JadroGlass::ProcessStats {

struct Sample {
    bool valid = false;
    uint64_t residentBytes = 0;   // working set / RSS (measured by the OS)
    uint64_t privateBytes = 0;    // private commit (Windows) / data segment estimate (Linux)
    double cpuSeconds = 0;        // user + kernel CPU time consumed by the process
};

Sample sample();
QString platformName();

} // namespace JadroGlass::ProcessStats
