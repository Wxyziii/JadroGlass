<#
.SYNOPSIS
  Configure, build and optionally test JadroGlass on Windows (MSVC + Ninja).

.EXAMPLE
  ./scripts/build.ps1                       # release build
  ./scripts/build.ps1 -Preset debug -Test   # debug build + ctest
#>
param(
    [ValidateSet('release', 'debug', 'relwithdebinfo')]
    [string]$Preset = 'release',
    [string]$QtDir = $env:JADROGLASS_QT_DIR,
    [switch]$Test,
    [switch]$Clean
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

if (-not $QtDir) {
    $candidates = Get-ChildItem 'C:\Qt' -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^6\.' } | Sort-Object { [version]$_.Name } -Descending
    foreach ($c in $candidates) {
        $p = Join-Path $c.FullName 'msvc2022_64'
        if (Test-Path $p) { $QtDir = $p; break }
    }
}
if (-not $QtDir -or -not (Test-Path $QtDir)) { throw "Qt 6 (msvc2022_64) not found. Set -QtDir or JADROGLASS_QT_DIR." }

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Visual Studio 2022 with C++ tools not found.' }

# Import the MSVC developer environment into this PowerShell session.
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
cmd /c "`"$vcvars`" >nul && set" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] }
}
$cmakeDir = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake'
$env:PATH = "$cmakeDir\CMake\bin;$cmakeDir\Ninja;$QtDir\bin;$env:PATH"

Push-Location $root
try {
    if ($Clean) { Remove-Item -Recurse -Force "build/$Preset" -ErrorAction SilentlyContinue }
    cmake --preset $Preset "-DCMAKE_PREFIX_PATH=$QtDir"
    if ($LASTEXITCODE) { throw 'configure failed' }
    cmake --build --preset $Preset
    if ($LASTEXITCODE) { throw 'build failed' }
    if ($Test) {
        ctest --preset $Preset
        if ($LASTEXITCODE) { throw 'tests failed' }
    }
} finally { Pop-Location }
