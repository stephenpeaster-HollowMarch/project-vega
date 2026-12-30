#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/film.* && -f "$d/stage/film.gd" ]] || exit 2
work=$(mktemp -d "$d/.variant.XXXXXX")
cp "$d/stage/film.gd" "$work/film.gd"
git show 307c030f513d3f115a13820b62e36738fa58e3c1:tools/bridge3d/bridge.gd >"$work/bridge.gd"
patch --batch -s -d "$work" -p3 <tools/film-residency/candidate.patch
cp "$work/film.gd" "$d/stage/candidate.gd"
cp tools/film-residency/check.gd "$d/src/check.gd"
sed -n '/^ if hero.visible and b.hero!=0: film.release_poses()/,/^ alternate.visible=not hero.visible/p' "$work/bridge.gd" >>"$d/src/check.gd"
patch --batch -s -o "$work/lazy.gd" "$d/stage/film.gd" <tools/film-residency/lazy.patch
cp "$work/lazy.gd" "$d/stage/lazy.gd"
