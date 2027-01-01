#!/bin/sh
set -eu
tree=${1:?Pass a local Kaft build directory}
dest="$tree/applications/icons"
mkdir -p "$dest"
rsvg-convert -w 424 -h 424 -b white "$tree/applications/kaft/resources/kaft/icons/logo.svg" |
    magick png:- -resize 106x106 -background white -gravity center -extent 106x128 -colorspace Gray -depth 8 -type Palette -compress none "BMP3:$dest/kaft_app.bmp"
magick "$dest/kaft_app.bmp" -negate -depth 8 -type Palette -compress none "BMP3:$dest/kaft_app_f.bmp"
for suffix in '' _f; do
    cp "$dest/kaft_app$suffix.bmp" "$dest/desktop_app_kaft$suffix.bmp"
done
