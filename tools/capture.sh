#!/bin/zsh
# Records the site's raw material from the game itself into raw/ (not tracked; about 4 GB).   tools/capture.sh [hero] [play] [menus]
# The game is the Godot project next to this repository (GAME=../TowerDefense). Windows open on the screen while it runs.
#   hero:  the title screen's own scene without its name and button (--film), wide and tall
#   play:  stretches of play with sound: a Rift level and a boss fight as the bot plays them (886x1920), and the late towers
#          at full strength in the developer's test level, recorded larger so that a part of the picture can be used
#   menus: the map, the Armory and the perk cards as pictures
# Afterwards: pick the cuts (raw/preview.txt) and the frames (raw/shots/*.png, see the end of this file), then tools/media.sh
# and tools/build.py.
set -u
cd ${0:A:h}/..
ROOT=$PWD
GAME=${GAME:-$ROOT/../TowerDefense}
RAW=$ROOT/raw
mkdir -p $RAW/shots $RAW/saves
COMMON=(--ads=off --unlock --safe=0,177,0,102)        # no ads, every level open, the insets of an iPhone with a home bar

# The movie writer ignores --resolution, so the size goes through a temporary override.cfg in the game's folder.
movie() {   # movie OUT.avi WIDTH HEIGHT flags...
  local out=$1 w=$2 h=$3; shift 3
  [[ -e $GAME/override.cfg ]] && { echo "override.cfg exists already in $GAME"; return 1; }
  printf '[display]\n\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\n\n[editor]\n\nmovie_writer/mjpeg_quality=0.95\n' $w $h > $GAME/override.cfg
  godot --path $GAME --fixed-fps 30 --write-movie $out -- "$@"
  rm -f $GAME/override.cfg
}
trap 'rm -f $GAME/override.cfg' EXIT INT TERM

# A save of its own for each run, so the player's own save is never touched: every tower and the whole tech tree, or part of it.
save() {   # save NAME "tower,tower,..." all|some
  python3 - $RAW/saves/$1.json "$2" $3 <<'EOF'
import json, sys
towers = "blaster mortar cryo tesla lance missile flamer nuke gravity".split()
tech = [f"{t}_{n}" for t in towers for n in ("1", "2", "a", "5")] + ["command_" + c for c in "seed early slot plating repair stand reroll charge overload".split()]
if sys.argv[3] == "some": tech = "blaster_1 blaster_2 blaster_a tesla_1 tesla_2 tesla_a missile_1 missile_2 mortar_1 cryo_1 nuke_1 nuke_2 command_seed command_early".split()
enemies = "brood brute carrier crawler dasher dreadnought hive_tyrant jammer juggernaut mender phantom rift_leviathan shellback skitter warden wasp".split()
seen = {"tower_" + t: True for t in towers}             # everything met before, so no "new enemy" card stops a recording
seen.update({"enemy_" + e: True for e in enemies}, tut_spec=True)
json.dump({"version": 1, "towers": towers, "loadout": sys.argv[2].split(","), "abilities": ["orbital", "stasis"], "tech": {t: True for t in tech},
           "seen": seen, "no_ads": True}, open(sys.argv[1], "w"))
EOF
}

if [[ $# == 0 || " $* " == *" hero "* ]]; then
  save title tesla,missile,nuke,gravity,flamer all
  movie $RAW/hero_wide.avi 3072 1318 "${COMMON[@]}" --film --mute --save=$RAW/saves/title.json --quit_after=26
  movie $RAW/hero_tall.avi 1532 1800 "${COMMON[@]}" --film --mute --save=$RAW/saves/title.json --quit_after=26
fi
if [[ $# == 0 || " $* " == *" play "* ]]; then
  save rift tesla,missile,nuke,gravity,flamer all
  save boss tesla,missile,nuke,gravity,flamer all
  save late blaster,tesla,missile,mortar some
  movie $RAW/rift.avi 886 1920 "${COMMON[@]}" --save=$RAW/saves/rift.json --level=17 --bot=smart --speed=1 --seed=5 --quit_after=260
  movie $RAW/boss.avi 886 1920 "${COMMON[@]}" --save=$RAW/saves/boss.json --level=8 --bot=smart --dev=boss,follow --speed=1 --seed=3 --quit_after=170
  # The test level gives 9000 lives and a million coins, which no player has: the site only shows the part of the picture
  # below the top bar (the crop in raw/preview.txt and in the 02_nuke line below).
  movie $RAW/late2.avi 1240 2688 "${COMMON[@]}" --save=$RAW/saves/late.json --level=21 --dev=late \
    --late=nuke_tsar,flamer_wildfire,gravity_wormhole,nuke_fallout,flamer_blowtorch,gravity_horizon --tier=5 --late_hp=3 --quit_after=55
fi
if [[ $# == 0 || " $* " == *" menus "* ]]; then
  save map tesla,missile,nuke,gravity,flamer all
  save armory blaster,tesla,missile,mortar some
  mkdir -p $RAW/menu_map $RAW/menu_armory $RAW/menu_perks
  godot --path $GAME --resolution 886x1920 -- "${COMMON[@]}" --mute --save=$RAW/saves/map.json --screen=map --shots=$RAW/menu_map --shot_every=1.5 --quit_after=5
  godot --path $GAME --resolution 886x1920 -- "${COMMON[@]}" --mute --save=$RAW/saves/armory.json --screen=armory --tab=nuke --shots=$RAW/menu_armory --shot_every=1.5 --quit_after=5
  # the perk cards: the game's own touch test stops on them and saves r11_perks.png. With ads off the test never finishes
  # by itself, hence the time limit (the picture is there after about a minute).
  godot --path $GAME --resolution 886x1920 res://game/hud/hud_drive.tscn -- --drive=4 --full "${COMMON[@]}" --mute --save=$RAW/saves/map.json --shots=$RAW/menu_perks --quit_after=100
  cp $RAW/menu_map/shot_003.png $RAW/shots/03_map.png
  cp $RAW/menu_armory/shot_003.png $RAW/shots/04_armory.png
  cp $RAW/menu_perks/r11_perks.png $RAW/shots/05_perks.png
fi

# The frames and cuts of 27 December 2026 (a run with the same seed gives the same level, but check the times before reusing them):
#   ffmpeg -ss 24   -i raw/boss.avi  -frames:v 1 raw/shots/01_boss.png
#   ffmpeg -ss 42.4 -i raw/late2.avi -frames:v 1 -vf crop=856:1854:384:350,scale=886:1920:flags=lanczos raw/shots/02_nuke.png
#   ffmpeg -ss 236  -i raw/rift.avi  -frames:v 1 raw/shots/06_storm.png
# raw/preview.txt, one cut per line as "file start seconds [w:h:x:y]":
#   rift.avi 53.5 6.5
#   boss.avi 14.2 7.5
#   late2.avi 41.05 6.5 856:1854:384:350
#   rift.avi 222 6.5
ls -la $RAW
