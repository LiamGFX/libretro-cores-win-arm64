@echo off
rem Sets up the Visual Studio Arm64 build environment in the calling cmd, the
rem same as the Start-menu "ARM64 Native Tools Command Prompt": finds the
rem newest Visual Studio with the Arm64 C++ tools and calls its
rem vcvarsarm64.bat (Arm64-hosted compiler building Arm64 code).
rem Use: call tools\vs-arm64.cmd   (leaves VSROOT set to that Visual Studio)
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
set "VSROOT="
for /f "usebackq delims=" %%i in (`vswhere.exe -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.ARM64 -property installationPath`) do set "VSROOT=%%i"
if not defined VSROOT (
  echo No Visual Studio with the Arm64 C++ tools found.
  exit /b 1
)
call "%VSROOT%\VC\Auxiliary\Build\vcvarsarm64.bat" || exit /b 1
