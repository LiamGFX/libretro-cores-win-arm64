# Patches

Fixes this repo applies to a core's upstream source before building it for
Windows on Arm64. The build applies `patches/<core>.patch` with `git apply`
right after checking the core out; if a Dependabot update makes a patch stop
applying, that core's build fails and the patch needs refreshing against the
new upstream commit. Every change is Windows-only (`_WIN32` / `WIN32`): other
platforms build exactly as before.

| Patch | Why |
| --- | --- |
| `mupen64plus_next.patch` | Windows support for the two Arm64 JITs, which upstream wrote for Linux/Android. CPU dynarec (`new_dynarec`): Windows keeps the thread's TEB pointer in x18, so x18 is kept out of register allocation (like FP) and the far-jump trampolines use x17; the code cache is made executable with `VirtualProtect` (no `mprotect` on Windows); `cache_flush` calls `FlushInstructionCache` (upstream's Windows branch did nothing); `linkage_arm64.S` drops the ELF-only `.hidden`/`.type`/`.size` on Windows (COFF). paraLLEl RSP JIT (GNU lightning): x18 kept out of its registers as on Apple, and its cache flush calls `FlushInstructionCache` instead of `sysconf`/`__clear_cache`. The dynarec's jump-table flush also uses `FlushInstructionCache` (not every Windows toolchain has `__clear_cache`). GLideN64 (OpenGL ES build on ANGLE): adds one typedef that ANGLE's headers cause to be skipped. |
| `scummvm.patch` | ScummVM runs the game on its own thread here (`USE_LIBCO=0`) and hands the frontend's graphics context to that thread; on Windows it only knew WGL (desktop OpenGL). A frontend that gives the core OpenGL ES through ANGLE makes the context current with EGL, so the game thread got no context ("Couldn't initialize OpenGL!"). The hand-over now also handles an EGL context, from the `libEGL.dll` the frontend has loaded; a WGL context is handled as before. |
