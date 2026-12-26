#!/usr/bin/env bash
# bash tests/engine_test.sh · bin/wallpick against stand-in players, in a throwaway home. Needs ffmpeg
# shellcheck disable=SC2016 # the stand-ins expand these, not us
set -uo pipefail
repo=$(dirname "$(dirname "$(realpath "$0")")")
T=$(mktemp -d); export HOME=$T/home XDG_RUNTIME_DIR=$T/run WALLPICK_POWER=$T/power PATH=$T/bin:$PATH
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK NIRI_SOCKET
mkdir -p "$HOME/Pictures/Wallpapers/more" "$HOME/.config/wallpick" "$XDG_RUNTIME_DIR" "$T/bin" "$T/power/AC"
run=$XDG_RUNTIME_DIR/wallpick state=$HOME/.local/state/wallpick
# stand-ins: mpvpaper and neowall sleep; quickshell says yes; the shader tool costs what the file name says
for p in mpvpaper neowall; do printf '#!%s\necho "$0 $*" >> "%s/calls"\nwhile :; do sleep 0.2; done\n' "$BASH" "$T" > "$T/bin/$p"; done
printf '#!%s\necho "$*" >> "%s/ipc"\n' "$BASH" "$T" > "$T/bin/quickshell"
printf '#!%s\nexit 0\n' "$BASH" > "$T/bin/notify-send"
chmod +x "$T"/bin/*
cp -r "$repo/bin" "$repo/shaders" "$T/"; mkdir -p "$T/app"; mv "$T/shaders" "$T/app/"; mkdir "$T/app/bin"; cp "$repo/bin/wallpick" "$T/app/bin/"
printf '#!%s\n[ "$1" = cost ] || exit 1\ncase $2 in *heavy*) echo 90000000 ;; *) echo 1000 ;; esac\n' "$BASH" > "$T/app/bin/wallpick-shader"; chmod +x "$T/app/bin/wallpick-shader"
w=$T/app/bin/wallpick
trap 'for p in "$T"/pids/*; do [ -e "$p" ] && kill -9 -- "-$(basename "$p")" 2>/dev/null; done; rm -rf "${T:?}"' EXIT
mkdir "$T/pids"

n=0 bad=0
ok() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; bad=$((bad + 1)); fi; }
pid() { local p; p=$(cat "$run/pid" 2>/dev/null) && touch "$T/pids/$p" && echo "$p"; }
st() { local s; s=$(sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | cut -c1); case $s in T) echo held ;; '') echo gone ;; *) echo moving ;; esac; }
old() { touch -d '10 seconds ago' "$run/pid"; } # past the grace period of a new player

W=$HOME/Pictures/Wallpapers
ffmpeg -nostdin -loglevel error -y -f lavfi -i testsrc=s=320x200:d=2 "$W/a clip.mp4"
ffmpeg -nostdin -loglevel error -y -f lavfi -i testsrc=s=320x200:d=1 -frames:v 1 "$W/pic.jpg"
cp "$W/pic.jpg" "$W/more/pic.jpg"; cp "$repo/shaders/tide.glsl" "$W/heavy.glsl"; touch "$W/notes.txt"

ok "finds files, subfolders and bundled shaders" "$("$w" list | tail -n +2 | cut -f1 | sort | uniq -c | tr -s ' \n' ' ')" " 4 shader 2 still 1 video "
echo 'folders = ~/Pictures/Wallpapers/more   # only these' > "$HOME/.config/wallpick/config"; echo 'bundled = 0' >> "$HOME/.config/wallpick/config"
ok "config: folder with ~ and a comment" "$("$w" list | tail -n +2 | cut -f2)" "$W/more/pic.jpg"
h=$HOME/.local/share/wallpapers; mkdir -p "$h/.trash"; cp "$W/pic.jpg" "$h/in.jpg"; cp "$W/pic.jpg" "$h/.trash/out.jpg"; cp "$W/pic.jpg" "$h/._pic.jpg"
echo 'folders = ~/.local/share/wallpapers' > "$HOME/.config/wallpick/config"; echo 'bundled = 0' >> "$HOME/.config/wallpick/config"
ok "a folder under a hidden one counts, hidden things inside it don't" "$("$w" list | tail -n +2 | cut -f2)" "$h/in.jpg"
rm "$HOME/.config/wallpick/config"

"$w" thumbs
ok "same file name in two folders, two thumbs" "$("$w" list | grep pic.jpg | cut -f3 | sort -u | wc -l)" 2
ok "video gets a preview sheet" "$("$w" list | grep clip | cut -f4 | grep -c strip.jpg)" 1

echo Mains > "$T/power/AC/type"; echo 1 > "$T/power/AC/online"
"$w" "$W/a clip.mp4" > /dev/null; p=$(pid)
ok "video plays" "$(st "$p")" moving
ok "video is remembered" "$(cat "$state/current")" "$W/a clip.mp4"
old
echo 0 > "$T/power/AC/online"; "$w" apply; ok "battery: held" "$(st "$p")" held
ok "the picker is told why" "$("$w" list | head -1 | cut -f7)" battery
"$w" battery off; ok "battery switch off: moves" "$(st "$p")" moving
"$w" battery on; echo 1 > "$T/power/AC/online"; "$w" apply; ok "plugged in: moves" "$(st "$p")" moving
"$w" flag covered 1; ok "covered: held" "$(st "$p")" held
"$w" covered off; ok "covered switch off: moves" "$(st "$p")" moving
"$w" covered on; "$w" flag covered 0; ok "uncovered: moves" "$(st "$p")" moving
"$w" freeze; ok "freeze: held" "$(st "$p")" held
"$w" freeze; ok "freeze again: moves" "$(st "$p")" moving
"$w" flag open 1; ok "picker open: held" "$(st "$p")" held
ok "and that is no reason to show" "$("$w" list | head -1 | cut -f7)" ""
"$w" flag open 0; ok "picker closed: moves" "$(st "$p")" moving

"$w" speed 0.5 > /dev/null; q=$(pid)
ok "speed reaches the player" "$(grep -c 'speed=0.5' "$T/calls")" 1
sleep 3; ok "the old player is gone" "$(st "$p")" gone
"$w" speed fast 2>/dev/null; ok "speed wants a number" "$?" 1

"$w" "$W/pic.jpg" > /dev/null; sleep 3; ok "a still retires the player" "$(st "$q")" gone
"$w" "$W/a clip.mp4" > /dev/null; pid > /dev/null; ok "speed is kept per wallpaper" "$("$w" list | head -1 | cut -f6)" 0.5

"$w" "$W/heavy.glsl" > /dev/null 2>&1; ok "a heavy shader is refused" "$?" 1
ok "and the wallpaper stays" "$("$w" list | head -1 | cut -f2)" "$W/a clip.mp4"
"$w" "$T/app/shaders/tide.glsl" > /dev/null; p=$(pid)
ok "a light shader starts" "$(st "$p")" moving
ok "but is not remembered yet" "$(cat "$state/current")" "$W/a clip.mp4"
"$w" "$W/notes.txt" 2>/dev/null; ok "other files are refused" "$?" 1
"$w" off; ok "off" "$(st "$p")" gone
"$w" next > /dev/null; pid > /dev/null; ok "next after nothing = first" "$("$w" list | head -1 | cut -f2)" "$("$w" list | sed -n 2p | cut -f2)"
"$w" off
"$w" restore > /dev/null; ok "restore with nothing chosen = first still" "$("$w" list | head -1 | cut -f2)" "$W/more/pic.jpg"
echo "$n checks, $bad failed"; [ $bad = 0 ]
