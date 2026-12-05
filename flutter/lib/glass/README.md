# Hyoshi glass layer

A small set of wrappers used by the future Flutter UI. Scope is intentionally
limited to the glass components — no form pages, no Python bridge yet.

## Files

| File | Role |
|---|---|
| `glass_tokens.dart` | Clarity default, quantized blur radii, radii, chrome thresholds |
| `hyoshi_glass_surface.dart` | Frosted surface with shader-support and high-contrast fallbacks |
| `hyoshi_chrome_controller.dart` | Collapse-on-deliberate-drag controller for the nav bar |
| `glass.dart` | Barrel export |

The shader-based liquid glass, scaffold and tab bar come from the MIT-licensed
`liquid_glass_widgets` package. `lib/main.dart` is a component gallery, not the
product UI.

## Approach

- Reuse four blur filters instead of constructing one per clarity frame.
- Gate translucency on `ImageFilter.isShaderFilterSupported` and high contrast.
- Share a chrome controller between the scroll body and the bottom bar so only
  deliberate vertical drags hide navigation.
- Read clarity from a single token source so later settings can drive it.

This code was written from the public APIs and techniques used by other
Flutter glass implementations; no source files were copied. See
`docs/THIRD_PARTY.md` for licenses and attribution.
