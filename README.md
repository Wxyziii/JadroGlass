# JadroGlass

A GPU Liquid Glass rendering library for Qt 6 (QML, C++20, Qt RHI) and **Jadro Glass Lab**, an
app for tuning and inspecting the material.

![Playground, gallery scene](docs/screenshots/playground-gallery.png)

* `Jadro.Glass` QML module: `GlassSurface`, `GlassBackdrop`, `GlassContainer`, controls
  (button, toolbar, sidebar, slider, switch, segmented control, search bar, menu) and
  `StandardSurface` for content-layer materials.
* Real refraction of the content behind the glass (thin-prism model), frost, chromatic
  dispersion, Fresnel and rim highlights, per-element adaptive glyph colour, accessibility modes.
* Design rules follow Apple's macOS 27 guidance: glass is reserved for floating, functional
  elements. See [docs/design-specification.md](docs/design-specification.md).

## Build (Windows, MSVC + Qt 6.10)

```
scripts\dev-shell.bat cmake --preset release
scripts\dev-shell.bat cmake --build build\release
scripts\dev-shell.bat build\release\JadroGlassLab.exe
```

Set `JADROGLASS_QT_DIR` if Qt is not in `C:\Qt\6.10.3\msvc2022_64`.

## Status

Early (phase 00). Glass only refracts what the app renders in its own window; refracting the
desktop needs compositor integration. No automated tests yet.

## Credits

The composition model (bevel, refraction, chromatic aberration, Fresnel, inner stroke, shadow)
is an original GLSL re-implementation informed by
[ybouane/liquidglass](https://github.com/ybouane/liquidglass) (MIT). The default Apple model
(mirrored rim profile, hairline edge light with two opposite highlights, flat display-space
tint, superellipse corners, and the measured iOS 27 dark glass values) ports the findings of
[retro7/liquid-glass-windows](https://github.com/retro7/liquid-glass-windows) (MIT), the only
recreation measured against real iOS 27 recordings; its D3D11 library is not used. See
[docs/design-specification.md](docs/design-specification.md) §6. No Apple assets are
included.

## License

MIT, see [LICENSE](LICENSE).
