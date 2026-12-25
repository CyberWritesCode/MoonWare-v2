# Changelog

## 2026-12-25, evening: effects

### Added

- Every theme has its own effect instead of the same rain: fog in Pacifica, steam in Kabuki, searchlights in Dogtown, welding sparks in Watson, lanterns in Westbrook, air traffic in City Center, confetti and fireflies in Heywood, chimney smoke in Santo Domingo, sand and a tumbleweed in the Badlands. Night City keeps the rain and Shizuka the petals.
- `"effect"` in your own `theme.json` picks any of them, plus `stars` and `none`. [THEMES.md](THEMES.md) has the list.

### Changed

- Kabuki's signs flicker more. The Badlands no longer dim signs that are not there.

## 2026-12-25

### Added

- The installer asks which themes you want and which one to start with. Enter installs all. `--themes` and `--theme` do the same without questions.
- `moonware-theme`: list, hide, show and remove themes, or make your own from a picture.
- Your own themes in `~/.config/moonware-themes`. Updates leave them alone. [THEMES.md](THEMES.md) explains how.
- Six districts: Watson, Westbrook, City Center, Heywood, Santo Domingo and Badlands.
- Shizuka, a calm theme for music and a breather. Very early development, and heavily opinionated.
- An optional heavy bar made with Quickshell. Waybar stays the default.
- Pictures in the README.

### Changed

- Glitches run in every district, not only Dogtown. Shizuka has none.
- Updating keeps the theme you were using instead of going back to Night City.

### Known issues

- Right-click menus on tray icons may not open in the heavy bar.
- The login screen shows Night City when you use your own theme.

## 2026-12-24

- Discord theme that follows the wallpaper.
- Terminal look, and fastfetch with the MoonWare style when you run it by hand.
- Fixed kitty and login on VirtualBox, and kitty reopening maximized.
- README: what to do when an HDMI screen stays black after sleep.

## 2026-12-23

- First public version, with an installer for Arch Linux.
- Colour picker, window and lock glitches on Dogtown.
