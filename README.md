# Wallpick

A wallpaper picker for Wayland: pictures, videos and shaders on one shelf, one key away.

![Browsing a shelf of wallpapers, choosing a live aurora, then another shader](docs/demo.webp)

Works on compositors with layer-shell. Tested on Hyprland 0.56 and sway 1.12. GNOME has no layer-shell, so not there.

## Install

With Nix:

```sh
nix run github:nazzacode/wallpick
```

To keep it, add the flake as an input and `wallpick.packages.${system}.default` to your packages. It brings everything it needs.

Without: install [quickshell](https://quickshell.org) and ffmpeg from your distribution, then

```sh
git clone https://github.com/nazzacode/wallpick ~/.local/share/wallpick
mkdir -p ~/.local/bin && ln -s ~/.local/share/wallpick/bin/wallpick ~/.local/bin/
```

Videos also need [mpvpaper](https://github.com/GhostNaN/mpvpaper). Shaders need [neowall](https://github.com/1ay1/neowall) and Python with moderngl. Wallpick tells you if one is missing when you pick something that needs it.

Bind a key and restore the wallpaper at login:

```lua
-- Hyprland
hl.bind("SUPER + w", hl.dsp.exec_cmd("wallpick"))
hl.on("hyprland.start", function() hl.exec_cmd("wallpick restore") end)
```

```
# sway
bindsym Mod4+w exec wallpick
exec wallpick restore
```

Put wallpapers in `~/Pictures/Wallpapers`. Subfolders are fine.

## Keys

| | |
|---|---|
| `←` `→`, wheel, `h` `l` | browse |
| `Enter`, click the middle card | use it |
| `/` | search by name |
| `Tab`, `1` to `4` | all, videos, shaders, stills |
| `-` `+` | speed of the wallpaper on screen, remembered for each one |
| `f` | freeze: hold the picture still |
| `b` | pause on battery |
| `c` | pause when covered by a fullscreen or maximised window |
| `Esc` | close |

Everything is also a command: `wallpick help`.

## Settings

`~/.config/wallpick/config`, all optional. [config.example](config.example) lists every setting with its default. The usual one:

```
folders = ~/Pictures/Wallpapers:/mnt/photos/desktop
```

Colours, font and size: `~/.config/wallpick/theme.json`, for example `{ "base": "#1d1d1f", "fg": "#f2f2f5", "ui": "Cantarell", "size": 14 }`. With DankMaterialShell installed, its colours are used.

If another program already draws your wallpaper, turn that off, or set `layer = bottom` to draw above it.

## Shaders

Any [Shadertoy](https://www.shadertoy.com)-style file with a `mainImage` and no input textures works: save it as `.glsl` in your folder. Check its licence before you share it. Shadertoy's default does not allow commercial use.

A slow shader can freeze a whole desktop, because a GPU cannot interrupt a long draw. So wallpick measures each one at a tiny size first and does not start it if it would take more than 40 ms a frame. A shader is remembered for the next login only after it has run for 30 seconds.

Three come with it: Aurora, Bloom and Tide.

## How it works

`bin/wallpick` is a shell script that owns the files and the players. `shell/` is a small Quickshell program that stays running: it draws the shelf and the stills, and notices fullscreen windows, the charger and new monitors. Pausing stops the player process, so a held wallpaper costs nothing. The wallpaper also stands still while the shelf is open.

Tests: `bash tests/engine_test.sh`, or `nix flake check`.

## Credits

[Quickshell](https://quickshell.org), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall). Ideas from wallpaperCarousel and qs-wallpaper-picker: thumbnails kept ready in memory, a live preview on the middle card, search by name.

MIT licence.
