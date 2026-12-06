# JadroGlass design specification

Status: v0.3 (aligned with Apple's macOS 27 direction) · Applies to: `Jadro.Glass` QML module, Jadro Glass Lab, JadroOS shell.

The objective is **visual fidelity to real macOS**, not an exaggerated glassmorphism aesthetic.
Liquid Glass is a *functional* material for interaction and navigation. It is not a universal
application background.

## 1. Sources

| Source | What it contributes |
|---|---|
| Apple HIG, *Materials* (updated 9 Sep 2025) | Two material families, where glass belongs, the regular and clear variants, the dimming rule, standard materials and vibrancy |
| WWDC25 session 219, *Meet Liquid Glass* | Optics (lensing, highlights, thickness), adaptivity, tinting, interaction, accessibility |
| WWDC26 session 289, *Modernize your AppKit app* (chapters "Liquid Glass updates in macOS 27" and "Concentricity") | Edge-to-edge sidebars, bordered toolbar items over the sidebar, the interactive bounce, concentric corners, hard scroll edges |

| [ybouane/liquidglass](https://github.com/ybouane/liquidglass) (MIT) | Reference for the visual model, re-implemented in GLSL 4.4 (not copied): circular bevel, gradient-linear refraction, chromatic aberration along the normal, depth brightening, Fresnel whitening capped at 20 %, 1.5 px top-biased inner stroke, gaussian plus contact drop shadow |
| [retro7/liquid-glass-windows](https://github.com/retro7/liquid-glass-windows) (MIT), `docs/FIDELITY.md` | The only recreation measured against real iOS 27 screen recordings (dark tab bar, glass slider near More Clear; rim SSIM 0.868 for its profile model against 0.785 for a Snell convex rim). Source of the Apple model below: rim profile, hairline edge light, flat display-space tint, dark glass colour, frost and saturation. Ideas ported to GLSL, its D3D11 library is not used |
| WacOS (reference only, not used as code) | Confirms vibrancy saturation of about 1.8 and that macOS 27 glass leans frosted, with 16 pt window corners |

Items marked **(inference)** are JadroGlass decisions that the sources do not state.

## 2. Layer model

```
 ┌──────────────── functional layer: Liquid Glass ────────────────┐
 │ Dock · Control Centre · Spotlight · toolbars · floating controls│
 │ menus · popovers · transient overlays · sidebars (restrained)   │
 └─────────────────────────────────────────────────────────────────┘
 ┌──────────────── content layer: standard materials ─────────────┐
 │ app background · cards · tables · inspectors · headers · lists  │
 │ solid (WindowBackground, ContentBackground, UnderPage, Elevated)│
 │ translucent (UltraThin, Thin, Regular, Thick, Chrome)           │
 └─────────────────────────────────────────────────────────────────┘
```

Rules:

1. **Do not use Liquid Glass in the content layer.** Cards, tables, content panels, inspectors
   and app backgrounds use a `StandardSurface`.
2. **Exception:** a content-layer control with a transient interaction, such as a slider thumb
   or a switch knob, takes on glass *only while it is being used*. `GlassSlider` and
   `GlassSwitch` do this, and a borderless `GlassButton` lifts into glass only while pressed.
3. **Use glass sparingly.** Limit it to the most important functional elements.
4. **Never put glass on glass.** Items inside a glass toolbar or container are borderless
   glyphs (`GlassToolbar.borderlessItems`, `GlassButton.bordered: false`). Glass never samples
   glass: the engine skips any backdrop whose source contains the surface.
5. **No artificial effects.** That means no glowing borders, neon, decorative gradients or
   rainbow fringing. Dispersion defaults to 0.02 (0 in the Regular variant the Lab applies) and the
   sidebar uses 0.

## 3. Where expressive glass is allowed

| Element | Material | Notes |
|---|---|---|
| Dock | Liquid Glass, regular | Opaque app icons on a glass shelf |
| Control Centre, Spotlight | Liquid Glass, regular | Transient overlays; they materialize in (see §7) |
| Toolbars | Liquid Glass capsule groups | Borderless items inside; bordered items over the sidebar adopt glass (macOS 27) |
| Floating controls (buttons, steppers, media pills) | Liquid Glass | Bounce on click (macOS 27); tint only the primary action |
| Menus, popovers | Liquid Glass, regular | They carry text, so use the regular variant; they pop from their trigger |
| Sidebars | **Restrained** Liquid Glass, regular | Edge to edge (§5); frosted; rim on the trailing edge only; no dispersion or magnification |
| Cards, tables, lists, inspectors, backgrounds | **Standard material** | Never Liquid Glass |

## 4. Variants and legibility

* **Regular** is the default. It blurs the background and adjusts its luminosity, which keeps
  text legible. Use it whenever there is a significant amount of text: alerts, sidebars,
  popovers, menus.
* **Clear** is highly translucent and only for elements over visually rich media. Add a
  **35 % dark dimming layer** when the content behind is bright; skip it when the content is
  already dark (`GlassSurface.dimming`). Never mix regular and clear in one element group.
* **Adaptivity:** small elements flip their glyphs between light and dark with the content
  behind them. Large elements (menus, sidebars) change tone but do not flip. Two mechanisms:
  the shader's `adaptivity` shifts the material's own luminance away from the content, and
  each `GlassBackdrop` reads its wide-blur texture back from the GPU (at most every 250 ms,
  and only after frames the scene really rendered) to give every surface a
  `backdropLuminance`. The readback changes nothing in the scene, so an idle window renders
  no frames; an earlier `grabToImage()` snapshot re-rendered every live capture and kept
  idle windows at 4 frames per second for each backdrop. With hysteresis (dark ink above 0.62, light ink below 0.50) that drives
  `GlassSurface.glyphColor` (#1D1D1F / #F5F5F7, 220 ms cross-fade). Borderless toolbar items
  take the toolbar's ink so a group flips as one; sidebars opt out (`adaptiveGlyphs: false`).
* **Tint:** tint maps tones to the brightness behind the glass, like coloured glass. Tint only
  primary elements and actions; colour otherwise belongs to the content layer.
* **Scroll edges:** content dissolves under glass. Use the hard style for pinned headers and
  for a free-floating window title (macOS 27). *(Planned; see roadmap.)*

## 5. Sidebars (macOS 27)

* The sidebar runs to the window's **leading, top and bottom edges**, and content flows behind
  it. `GlassSidebar` is placed so it overhangs those edges by a `bleed`; the window clips it,
  and `insetLeft`, `insetTop` and `insetBottom` keep its content in place. Only the trailing
  edge shows a rim.
* The material is restrained: regular variant, frosted (`blur` ≈ 0.8), shallow (`thickness`
  ≈ 22), light lensing (`refraction` ≈ 0.7), no dispersion, no magnification, subtle specular
  (≈ 0.55).
* The selected item uses semi-bold text over a quiet fill.
* Floating, inset sidebars (the macOS 26 style) are still supported by placing the sidebar
  inside the window.

## 6. Optics

### 6.1 Apple model (default)

Four material parameters, each 0…1, blend from the original JadroGlass model (§6.2, value 0)
to the model measured against iOS 27 by retro7/liquid-glass-windows (value 1, the default).
The Clear and Regular variants are retro7's iOS 27 Regular and Clear presets, translated to
JadroGlass parameters:

| | Regular | Clear | Translation |
|---|---|---|---|
| `refraction` | 1.0 | 1.1 | Same number (both mean two bezel widths at 1) |
| `bezelWidth` | 11 px | 12 px | Same |
| `blur` | 0.10 | 0 | Their frost 0.32 is a ~2.7 px blur (10–90 % edge rise). JadroGlass's blur levels are wider, so the same blur is `blur` 0.10. Found by simulating both blur chains on a step edge (their frost 1.0 ≈ `blur` 0.58) |
| `dispersion` | 0.03 | 0.04 | Same: fraction of the rim displacement (Apple model) |
| `tintAmount` | 0.72 | 0.20 | Same; light glass is mixed at 85 % of it |
| `saturation` | 1.35 | 1.35 | Same |
| `specular` | 0.14 | 0.14 | × 0.75 = their system-chrome edge light 0.10 (the measured tab bar). Floating shapes such as their lens and card use 0.45 (`specular` 0.6) |
| `shadow` | 0.3 | 0.3 | Their default |
| `lightAngle` | −90 | −90 | Highlights on the top and bottom edges, as measured |
| `transparency`, `adaptivity`, `magnification` | 1, 0, 0 | 1, 0, 0 | They have no frosted fill, adaptive luminance or body magnification |

The tint colour is the appearance, not part of a variant: `#202022` is the measured dark glass
(sRGB 0.124), `#F7F7FA` retro7's light glass (0.97, tuned by eye; no light-mode recording).
Presets: `apple-regular-dark`, `apple-regular-light`, `apple-clear`.

| Parameter | Model at 1 | Evidence |
|---|---|---|
| `rimProfile` | Inward displacement along the edge normal of 2 · `refraction` · bezel · (1 − t / bezel)^1.35 (× `presence`). At this strength the sample point moves inward faster than the pixel does, so the rim band shows a **mirror image of the content just inside it**. The press bulge is added unchanged | The real tab bar shows a wide mirrored band along its rim. A convex Snell rim bends only a thin strip at the very edge and never produces it at any glass thickness tried (rim SSIM 0.752–0.785 vs 0.868) |
| `cornerSmoothing` | Corner region of the rounded-box SDF uses an Lp norm, p = mix(2, 3, v): a superellipse that approaches Apple's continuous-curvature corner. p returns to 2 as the radius reaches the half size, so circles and capsule ends stay round | Apple's continuous corners; retro7 uses exponent 2.5–3 |
| `hairline` | Replaces the lobes, Fresnel whitening, inner stroke, glow and rim shading with: a hairline exp(−t / 0.7 px) on the outermost pixel × (0.02 + 0.60 · \|n · L\|^2.5) — **two opposite highlights** on the light axis, none where the edge runs along it; a faint sheen (1 − t / bezel)³ · (0.015 + 0.042 · \|n · L\|^2.5); an 0.08 edge-darkening band about 3 px inside. Scaled by `specular` · 0.75 and added in linear light (pow 2.2), since Qt blends in display space | Luma profiles across the real edges: brightest on the last pixel, gone within about 2 pt, equally bright on top and bottom, absent on the round ends at mid height. The old lighting stack also caused a visible "inner box" band |
| `tintLayer` | Flat translucent layer mixed in display space: mix(col, tint, a), a = `tintAmount` · (1 + 0.12 · need) capped at 0.94, where need rises when the backdrop fights the labels (bright content under dark glass, dark content under light glass; glass polarity follows the tint's luminance) | Fitting the real glass against its backdrop: black shows as about 24/255 and 29 % of brighter content shows through — 72 % of an sRGB grey of 0.124 (#202022) |

At `rimProfile` 1 the frost is also even up to the edge (the original model keeps the bevel
clearer), and dispersion spreads the colours along the rim displacement only (red bent 3 % less,
blue 3 % more) instead of along the surface normal and across the body.

Remaining differences from retro7:

* Colour: retro7 computes in linear light; Qt hands the shader display-space colour, so the
  hairline is added through a pow 2.2 approximation and saturation is applied in display space.
* Blur kernels differ in shape (dual Kawase with different taps); the `blur` values above match
  the edge width, not the exact profile.
* Shadow: retro7 offsets a 20 px shadow 6 px down; JadroGlass keeps its 1 px offset shadow,
  limited to the effect margin. The shadow was not measurable in their recordings (black page).
* Not ported: the per-element light/dark polarity flip, the selection lens (negative
  refraction that pulls the surroundings in, with its edge pinned, and an 8-sample spectral
  fringe), and highlights that swing slightly with the pointer.

### 6.2 Original model (each Apple parameter at 0)

| Property | Model | Parameter(s) |
|---|---|---|
| Lensing / refraction | Thin prism: offset = (n − 1) · rim slope · thickness, pulled inward and capped at 2.5 × thickness. The glass floats `thickness` px above the content, so bending peaks at the rim and fades across the bevel | `refraction`, `refractiveIndex`, `thickness`, `bezelWidth`, `edgeCurvature` |
| Rim profile | h(s) = (1 − (1 − s)^k)^(1/k), k = 2…6 (a circle at curvature 0, a squircle at 1); default 0.15 | `edgeCurvature` |
| Thickness by size | Larger and morphing elements read thicker: deeper shadow, stronger lensing, softer scattering. Small controls use `thicknessScale` (≈ 0.55–0.8) | `thicknessScale` |
| Frost | Blur pyramid mix; the bevel stays clearer than the interior so the edge stays crisp | `blur`, `roughness` |
| Dynamic highlights | Clean composite: the refracted content brightened 6 % with depth, Fresnel (1 − N.z)^4 whitening capped at 20 %, a crisp rim line strongest facing `lightAngle` with a weaker opposite glint, a faint inner stroke, and soft multi-light Blinn-Phong specular | `fresnel`, `specular`, `lightAngle` |
| Rim shading | The bevel darkens up to 12 %, more on the side away from the light, so glass keeps an edge over white content | `specular`, `lightAngle` |
| Chromatic aberration | Red and blue split along the surface normal, strongest in the bevel, zero on the flat interior | `dispersion` |
| Adaptive contrast | Pushes luminance away from the content behind | `adaptivity`, `contrast`, `saturation` |
| Elevation | Gaussian plus contact drop shadow, offset 1 px down, with its spread kept inside the effect margin | `shadow` |
| Edge of capture | Content is mirrored, not smeared, where a rim samples beyond the captured area | — |
| Tint | Luminance-preserving: tint colour scaled by (0.35 + 0.9 · luma) | `tint`, `tintAmount` |

Physical caveat: app-level glass refracts only what this app renders in its own window. Glass
that refracts other apps' windows or the desktop requires compositor integration (JadroOS).

## 7. Geometry and motion

* **Concentric corners:** the radius of nested content is the container radius minus the
  inset, never below a minimum: `r_inner = max(r_min, r_outer − inset)`. Capsule controls use
  radius = height / 2. A glass control in a window corner shares the window's corner centre.
* **Press:** the glass flexes (scale spring plus a lens bulge under the pointer), lights up from
  within at the touch point, and bounces subtly on click (macOS 27: "a little goes a long way";
  only interactive controls and their containers).
* **Morph and merge:** shapes merge by smooth union (`GlassContainer`), and menus and popovers
  grow from their trigger.
* **Materialize:** elements appear by ramping lensing and light (`presence`), not with a plain
  opacity fade.
* **Window focus loss:** glass recedes: specular, Fresnel and shadow ease down while the window
  is inactive (`Window.active`), and return on focus.

## 8. Standard materials (`StandardSurface`)

| Kind | Type | Use |
|---|---|---|
| UltraThin | Translucent: blur 0.55, fill 28 % | Keeps the most context; light overlays |
| Thin | Translucent: 0.70 / 42 % | Overlays that partially obscure content |
| Regular | Translucent: 0.85 / 56 % | Default content-layer separation |
| Thick | Translucent: 1.00 / 70 % | Panels with fine text; best contrast |
| Chrome | Translucent: 1.00 / 80 % | Title and toolbar backing |
| WindowBackground | Solid | Window and inspector panes |
| ContentBackground | Solid | Documents, tables |
| UnderPage | Solid | Behind pages and scroll overscroll |
| Elevated | Solid | Raised content cards |

Standard materials have no refraction, rim, highlight or shadow. They share the window's single
backdrop capture, so they add no texture memory. Thicker materials give better contrast;
thinner ones keep more context. Text on them uses the vibrant label colours in `GlassStyle`.

## 9. Accessibility

| Setting | Behaviour |
|---|---|
| `GlassEngine.reduceTransparency` | Glass becomes frostier (blur ≥ 0.9) and more opaque; translucent standard materials become solid |
| `GlassEngine.increaseContrast` | Glass becomes more opaque and gains a contrasting 1 px border |
| `GlassEngine.reduceMotion` | Springs snap; elastic effects are off |

*(Planned: reading these from the OS on Windows and Linux.)*

## 10. Anti-patterns

* A glass app background, glass cards, glass tables or a glass inspector.
* Glass items inside a glass toolbar (glass on glass).
* Glowing or neon borders, rainbow edges, heavy gradients, or tint on everything.
* Clear glass over plain or bright content without dimming.
* Large text-heavy surfaces made of expressive (thick, highly lensing) glass.
* Hand-tuned colour chosen for looks rather than semantic material choice.

## 11. Roadmap for full conformance

1. Scroll-edge effects (soft dissolve and hard style) for content under glass.
2. Reading the OS accessibility settings (Windows: SPI high contrast and transparency; Linux:
   portal settings).
3. `GlassStyle.concentric()` helper, with `GlassToolbar` and `GlassSidebar` selection using it.
4. Light-appearance tuning of the standard materials.
5. Motion compared frame by frame against Apple's reference videos (not yet done).
6. Apple model follow-ups (§6.1): the per-element light/dark polarity flip of the glass
   colour, and the selection lens (negative refraction with a pinned edge).
