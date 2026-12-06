<h1 align="center">Hearth</h1>

<p align="center">
  Mix Blanket's ambient loops from the Omarchy bar, with a live ambient colour wash.
</p>

<p align="center">
  <img alt="Omarchy plugin" src="https://img.shields.io/badge/Omarchy-plugin-8D8D8D">
  <img alt="Version 0.2.0" src="https://img.shields.io/badge/version-0.2.0-8D8D8D">
  <img alt="14 bundled loops" src="https://img.shields.io/badge/sounds-14%20bundled-8D8D8D">
  <img alt="Offline" src="https://img.shields.io/badge/network-none-8D8D8D">
  <img alt="License MIT" src="https://img.shields.io/badge/license-MIT-8D8D8D">
</p>

<p align="center">
  <img alt="Storm night mix" src="screenshots/panel.png" width="350">
  <img alt="Hearth fireplace mix" src="screenshots/hearth.png" width="350">
</p>

## Install

```sh
omarchy plugin add https://github.com/cempack/hearth.git --enable
```

Needs [`mpv`](https://mpv.io/) and `python3` on `PATH`. No network calls, no secrets; all 14 loops are bundled from [Blanket](https://apps.gnome.org/Blanket/) (see [sounds/ATTRIBUTION.md](sounds/ATTRIBUTION.md)).

## Use

- **Left-click** the bar flame to open the panel; **middle-click** to play or pause without opening it.
- **Click** a sound ring to toggle it; **drag vertically** or **scroll** on a ring to adjust its volume.
- **Presets:** Storm night, Deep work, Cafe, Sleep, Shore, Forest, Hearth, Commute.

| Key | |
| --- | --- |
| `Arrows` / `h j k l` | move between sounds |
| `Space` / `↵` | toggle highlighted sound |
| `+` / `-` | adjust highlighted sound volume |
| `[` / `]` | adjust master volume |
| `p` | play or pause the whole mix |
| `x` | clear the mix |
| `Esc` | close |

Your mix is saved in `~/.local/state/omarchy/hearth/mix.json` and resumes across shell restarts.

## Remove

```sh
omarchy plugin remove io.github.cempack.hearth
rm -rf ~/.local/state/omarchy/hearth
```

QML and JavaScript are MIT ([LICENSE](LICENSE)); bundled audio keeps Blanket's CC0 / CC BY / CC BY-SA licenses.
