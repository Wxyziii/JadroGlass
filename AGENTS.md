# JadroGlass agent instructions

JadroGlass is the Qt 6 RHI Liquid Glass rendering library (`Jadro.Glass` QML module) and Glass Lab.
JadroApp consumes it through a pinned revision in `cmake/JadroGlass.cmake`.

- Read [README.md](README.md) and [docs/design-specification.md](docs/design-specification.md) first.
- Build: `scripts\dev-shell.bat cmake --preset release`, then
  `scripts\dev-shell.bat cmake --build build\release`; check changes in Glass Lab and attach
  before/after screenshots (light, dark, Reduce Transparency, Increase Contrast, Reduce Motion).
- Glass belongs to the functional layer; content uses standard surfaces.
- Idle windows must stay idle: measure idle CPU/GPU before and after rendering changes.
- Original implementation only: no Apple assets or copies of proprietary code.
- Verify JadroApp still builds against your change before proposing a pin update there.
- Work in your own branch and worktree; never merge.

Cross-repository status, roadmap, agent handoffs and skills: [JadroWorkspace](https://github.com/Wxyziii/JadroWorkspace) (private).
