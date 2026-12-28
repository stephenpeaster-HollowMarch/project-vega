set -eu
cd "$(dirname "$0")"
out=../../build/web/vega
mkdir -p "$out"
./node_modules/.bin/esbuild viewer.js --bundle --minify --outfile="$out/viewer.js"
cp index.html "$out/"
cp ../../assets/barlow/*ttf "$out/font.ttf"
cp ../../assets/barlow/OFL.txt "$out/"
cp node_modules/three/LICENSE "$out/three-license.txt"
