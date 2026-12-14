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
- Work in your own branch and worktree.
- Merge your own PRs only when the JadroWorkspace [merge policy](https://github.com/Wxyziii/JadroWorkspace/blob/main/docs/development/merge-policy.md) allows it, through
  `./jadro pr merge <repo> <number> --agent <claude|codex>` (CI, reviews, conflicts, concurrent work and
  risk are checked). Never merge with `--admin`, never merge or close another agent's unfinished PR.

Cross-repository status, roadmap, agent handoffs and skills: [JadroWorkspace](https://github.com/Wxyziii/JadroWorkspace) (private).
