# Hyoshi glass layer

A small set of wrappers around the shader glass. Scope is intentionally
limited to the glass components.

## Files

| File | Role | License |
|---|---|---|
| `glass_tokens.dart` | Clarity default, quantized blur radii, radii, chrome thresholds | AGPL-3.0 |
| `hyoshi_glass_surface.dart` | Frosted surface with shader-support and high-contrast fallbacks | AGPL-3.0 |
| `hyoshi_chrome_controller.dart` | Collapse-on-deliberate-drag controller for the nav bar | AGPL-3.0 |
| `glass_mode.dart` | `HyoshiGlassMode` (is the liquid style on?) and the background behind the pages (colour wash or gradient) | AGPL-3.0 |
| `glass_rim.dart` | The lit edge shared by every glass button | AGPL-3.0 |
| `glass_panel.dart` | Tinted glass behind menus and dialogs | AGPL-3.0 |
| `glass_field.dart` | Glass-capsule text field | AGPL-3.0 |
| `glass_menu.dart` | The pouring glass dropdown (from Mornye) | **LGPL-3.0-only** |
| `glass_dialog.dart` | Glass alert and its no-fade route (from Mornye) | **LGPL-3.0-only** |
| `glass_press.dart` | Swell, lean and pointer light on press (from Mornye) | **LGPL-3.0-only** |
| `liquid_backdrop.dart` | One bounded surface of the glass package, plus held lenses (from Mornye) | **LGPL-3.0-only** |
| `glass_slider.dart` | The iOS 27 slider with a lens thumb (from Mornye) | **LGPL-3.0-only** |
| `glass_switch.dart` | The iOS 27 switch with a lens thumb (from Mornye) | **LGPL-3.0-only** |
| `glass.dart` | Barrel export | AGPL-3.0 |

The shader-based liquid glass, scaffold and tab bar come from the MIT-licensed
`liquid_glass_widgets` package. `lib/main.dart` is a component gallery, not the
product UI.

## Interface style

Settings > Appearance > Interface style switches between Material and Liquid
glass. In Liquid glass each section is one glass panel (cheap quality, since it
scrolls), buttons are glass pills with the press response, sliders and switches
lift a thumb into a lens while held, the tab bar is always glass, and a soft
colour field sits behind the pages for the glass to bend.

## Licensing

`glass_press.dart`, `liquid_backdrop.dart`, `glass_menu.dart`,
`glass_dialog.dart`, `glass_slider.dart` and `glass_switch.dart` are derived
from Mornye (LGPL-3.0-only) and keep that license and their notices. Everything
else here was written for Hyoshi. See `docs/THIRD_PARTY.md` and
`third_party/mornye/`.
