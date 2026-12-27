# libretro cores for Windows on Arm64

Builds the libretro cores that mdex (SuperViewer2) ships for windows-arm64,
on GitHub's Windows 11 Arm64 runners, and publishes them as a release
(`<core>_libretro.dll.zip`, `SHA256SUMS.txt`, `BUILD.txt` with the built and
failed cores).

- Which cores: `tools/sync_submodules.sh` reads SuperViewer2's
  `assets/data/libretro_cores.txt` and keeps a submodule in `cores/<core>`
  for each core used on windows-arm64.
- How each core is built: `cores.txt`, one line per core. Every setting on a
  line has a comment above it saying why.
- The build: `.github/workflows/build.yml`. Each core builds in its own job;
  a core that fails doesn't stop the others.
- Updates: Dependabot moves the submodules forward once a week (one PR).

## Fixes that apply to every core

Each is explained where it is made.

| Where | Fix | Why |
| --- | --- | --- |
| `tools/cc-wrap` | Drops GNU ld version scripts | LLVM's linker refuses them for Windows DLLs; libretro.h already exports retro_* |
| `tools/cc-wrap` | Drops x86-only options (-msse*, -mavx*, x86 -march/-mtune, -m32/-m64...) | The Makefiles' Windows targets assume an x86 PC |
| `tools/cc-wrap` | Adds `-includecstdlib` to C++ compiles | Code using std::abs etc. without `<cstdlib>`, which newer libc++ requires |
| `tools/cc-wrap` | An `-I` folder holding a file named `version` becomes `-idirafter` | That file hides libc++'s own `<version>` header (ScummVM's libmad) |
| `build.yml` | Clang builds link with `-static` | No libc++ or other MSYS2 DLLs next to the core |
| `build.yml` | Visual Studio builds use the static C runtime | No Visual C++ runtime DLLs next to the core |
| `build.yml` | Checks each DLL: Arm64, exports retro_run, imports no lib*/zlib/SDL/VC runtime DLLs | Catches a core that wouldn't load on its own |
| `build.yml` | Recipe step in PowerShell | Git Bash (x64, emulated) sometimes crashes on these runners |
| `build.yml` | MSYS2 setup runs again if it fails | Its first-run keyring setup sometimes stops part way ("unknown trust") |
| `build.yml` | Core clone retried 4 times, 30-60 s apart | GitHub sometimes refuses a clone (403) while many jobs clone at once |
| `build.yml` | Applies `patches/<core>.patch` after fetching a core | Our fixes to a core's source, explained in `patches/README.md` |
| `build.yml` | Downloads the pinned ANGLE build for cores built for OpenGL ES, and lets only those import ANGLE's libEGL.dll/libGLESv2.dll | Windows on Arm has no native OpenGL driver; mdex runs those cores through ANGLE |
| `build.yml` | `diffutils` installed | ScummVM's configure scripts use `cmp` |
| `tools/cc-wrap`, `build.yml` | `-O3` and ThinLTO (`-flto=thin`) on every clang core; Visual Studio cores get link-time optimisation (`/GL`, `/LTCG`) on top of `/O2`. `SV_NO_LTO=1` on a core's line turns LTO off for that core | Speed. No fast-math (it changes results emulation depends on). Dolphin has LTO off: its `/WX` turns LTO's C5049 warning into an error |
| `tools/cc-wrap` | mupen64plus_next's `asm_defines.c` compiled without LTO | Its build reads that object with `strings`; an LTO object holds bitcode instead |

## Fixes that change what a core can do

All other per-core settings are build-only: the core has the same features
and speed as on other platforms.

| Core | Setting | Effect |
| --- | --- | --- |
| mupen64plus_next | `patches/mupen64plus_next.patch` | Its Arm64 CPU dynarec and paraLLEl RSP JIT get Windows support (x18, code memory, cache flush, COFF symbols); upstream's are Linux/Android-only. Same features and speed as Android; tested on a Surface Pro X Dec 18 (60 fps, mdex defaults to the recompiler on windows-arm64). |
| mupen64plus_next | `GLES3=1` (OpenGL ES 3, through ANGLE) | Same renderer (GLideN64) as Android's OpenGL ES build. Needs mdex's Windows arm64 frontend to offer OpenGL ES contexts through ANGLE, and ANGLE's libEGL.dll and libGLESv2.dll next to the core (mdex ships them). |
| scummvm | `USE_LIBCO=0` | Game loop on a thread instead of libco: same features, different mechanism (needs a test on a device). |
| scummvm | `patches/scummvm.patch` | Its hand-over of the graphics context to the game thread also handles ANGLE's EGL context on Windows (it only knew WGL). |
| scummvm | `FORCE_OPENGLES2=1` (OpenGL ES, through ANGLE) | Hardware rendering through mdex's ANGLE, as on Android; the Makefile's Windows default is desktop OpenGL, which mdex's Windows arm64 frontend refuses (the core then drew in software). Links no ANGLE library: the core gets its GL functions from the frontend. |
