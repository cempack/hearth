# Hearth

Tend a mix of ambient sound from the Omarchy bar. The voices and grouping
come from [Blanket](https://apps.gnome.org/Blanket/): rain, storm, cafe,
fireplace, noise, and the rest, mixed from a theme-aware popout that keeps
playing after it closes.

The bar mark is the same nerd-font flame as the rest of the shell. Idle
tiles are just glyphs; lit ones bloom in that sound's color with a volume
ring. While anything is playing, the panel washes with drifting ambient
color — rain cools the room, fire warms it, mixed voices blend — then
settles dimly when you pause.

## Requirements

- Omarchy 4 with the Quickshell shell
- [`mpv`](https://mpv.io/) on `PATH` (playback). The panel still opens without it and shows an install hint.
- `python3` on `PATH` (used only to send volume commands to mpv over a unix socket)
- `mkdir`, `head`, `test`, and `timeout` from coreutils

No network calls. No secrets. Bundled loops are the recordings shipped with
Blanket 0.8.0; authors and licenses are in
[sounds/ATTRIBUTION.md](sounds/ATTRIBUTION.md).

## Install

```sh
omarchy plugin add https://github.com/cempack/hearth.git --enable
```

For a local checkout:

```sh
omarchy plugin validate "$PWD"
PLUGIN_ID="$(jq -r .id manifest.json)"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
mkdir -p "$PLUGIN_DIR"
rsync -a --delete --exclude .git --exclude tests "$PWD/" "$PLUGIN_DIR/"
omarchy-shell shell rescanPlugins
omarchy plugin enable "$PLUGIN_ID" --section right
```

Omarchy rejects a plugin folder that is a symlink, and also rejects symlinks
inside the plugin. Copy or `rsync` the files.

To move the widget later:

```sh
omarchy bar move io.github.cempack.hearth --section right
```

If a QML layout change does not appear after saving under the user plugin
directory, restart the shell:

```sh
omarchy restart shell
```

## Usage

Click the hearth in the bar to open or close the panel. Middle-click
play/pauses the whole mix without opening the panel.

- Click a tile to light or extinguish that sound (this also starts the mix)
- Drag up/down or scroll on a tile to change its volume
- Preset chips apply **Storm night**, **Deep work**, **Cafe**, **Sleep**,
  **Shore**, **Forest**, **Hearth**, or **Commute**
- The master slider at the top scales every voice, the same way Blanket multiplies each
  sound by the global volume

The mix is saved at `~/.local/state/omarchy/hearth/mix.json` and resumes after
a shell restart.

## Keyboard

With the panel open:

- Arrows / `h` `j` `k` `l` — move the tile cursor
- Space or Enter — toggle the highlighted sound
- `p` — play or pause the mix
- Escape — close
- Tab — switch to an adjacent bar panel

IPC (after the widget is enabled):

```sh
omarchy-shell io.github.cempack.hearth toggle
omarchy-shell io.github.cempack.hearth togglePlay
omarchy-shell io.github.cempack.hearth play
omarchy-shell io.github.cempack.hearth pause
omarchy-shell io.github.cempack.hearth open
omarchy-shell io.github.cempack.hearth close
```

## Security

- mpv is started with an argument array. User-supplied names never go through
  `bash -c` or `bar.run`.
- Only the fourteen bundled files under `sounds/` are played. Paths are
  constrained to `[a-z0-9-]+.ogg` inside the plugin directory.
- Volume IPC is `python3 hearth-ipc.py <socket> <payload>` with a constant
  helper script; the socket path is built from a safe sound id under
  `XDG_RUNTIME_DIR`.
- State JSON stores only play/pause, volumes, and the last preset name.
  Reads of `mix.json` run only after `test -f` confirms a regular file, are
  capped with `timeout` plus `head -c`, and are rejected if larger than
  8KiB; the parser copies only the fourteen catalog voices. A FIFO or hung
  read cannot block the shell: the child is deadline-killed and the reload
  gate does not restart around it.

## Tests

```sh
./tests/run
```

## Remove

```sh
omarchy plugin disable io.github.cempack.hearth
omarchy plugin remove io.github.cempack.hearth --yes
```

Then delete `~/.local/state/omarchy/hearth` if you want the saved mix gone too.

## License

Hearth's QML and JavaScript are MIT. The audio loops retain their original
licenses (CC0, CC BY, CC BY-SA, or public domain) as documented by Blanket in
[SOUNDS_LICENSING.md](https://github.com/rafaelmardojai/blanket/blob/master/SOUNDS_LICENSING.md).
