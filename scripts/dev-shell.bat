@echo off
rem Opens the MSVC + Qt + CMake/Ninja environment and runs the given command.
rem Usage: scripts\dev-shell.bat cmake --build --preset release
set "VS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools"
if not exist "%VS%" for /f "usebackq tokens=*" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath`) do set "VS=%%i"
call "%VS%\VC\Auxiliary\Build\vcvars64.bat" >nul
if "%JADROGLASS_QT_DIR%"=="" set "JADROGLASS_QT_DIR=C:\Qt\6.10.3\msvc2022_64"
set "PATH=%VS%\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin;%VS%\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja;%JADROGLASS_QT_DIR%\bin;%PATH%"
set "CMAKE_PREFIX_PATH=%JADROGLASS_QT_DIR%"
%*
