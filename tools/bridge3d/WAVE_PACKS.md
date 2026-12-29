# Web pack trial

Godot 4.7.2, Web release preset at 8d280d7. Decimal MB of game data only. Engine WASM, JavaScript and HTTP overhead are separate. Gzip figures use level 6 locally.

| Export | Full | Core | Wave 2 | Wave 3 | Full gzip | Core gzip |
|---|---:|---:|---:|---:|---:|---:|
| Original import | 32.50 | 24.22 | 4.65 | 3.62 | 32.20 | 23.96 |
| Staged hull | 29.97 | 21.70 | 4.65 | 3.62 | 29.68 | 21.45 |
| Original with compress.sh | 23.08 | | | | 19.81 | |
| Staged hull with compress.sh | 21.69 | 17.33 | 2.46 | 1.90 | 19.04 | 15.39 |

prepare.sh skips the normal and metallic/roughness maps disabled by dreadnought() on the parts mesh. The source GLB and color map remain intact. This removes 2,525,372 bytes from the default export or 1,399,096 with GPU compression. The GPU export here contains S3TC. Verify WebGL extension support and hero texture readback on real phones before switching the default. Keep the ordinary compact export available.

## Repeat the isolated pack test

Run from the checkout with Godot on PATH and model files fetched.

```bash
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
# For the GPU variant, run compress.sh on "$d" then repeat the import.
godot --headless --path "$d" --export-pack Web "$d/build/full.pck"
python3 tools/bridge3d/wave_packs.py "$d/build/full.pck" "$d/build/split"
mkdir "$d/build/check"
echo config_version=5 > "$d/build/check/project.godot"
cp tools/bridge3d/pack_check.gd "$d/build/check/"
godot --headless --path "$d/build/check" -s pack_check.gd -- "$d/build/split"
```

The offline splitter checks all file payloads against the exported pack. The isolated Godot check mounts each pack in order, checks model availability, instantiates the scenes and checks their albedo textures. This proves pack separation. The current game still ships one complete PCK.

## Runtime integration order

1. Replace later-wave GLB preloads in bridge.gd, queen.gd and thresher.gd with loading after mount. Defer actor creation and shader warmup. Guard pose, hit, muzzle, fall and warmup paths until actors exist. Keep shared assets in core.
2. Ship core as index.pck using the correct byte count in the Web shell. Request the next pack during the preceding wave, using a build-specific URL and local filename. Load via ProjectSettings.load_resource_pack on the main thread after a successful download. A Wave 2 practice start needs the second pack immediately.
3. At a missing pack boundary, hold the simulation before entering the gates. Show progress, retry and return to menu. Keep input history and replay ticks frozen. Test offline, interrupted transfers, stale caches and practice retries before switching builds.
4. Check actual mobile network transfer, peak memory and frame time during mount. Count the new species atlases once available. A separate download alone does not release GPU memory.

## Runtime pilot on Wave 3

The earlier table predates early walkers and runners. Both must now ship with core for Wave 1. Only the Queen and Thresher are deferred. A full uncompressed comparison export with both hull maps retained measured 33,359,548 bytes. The split gave 27,268,664 / 2,469,660 / 3,621,392 bytes. Engine files are unchanged.

The ordinary Web and desktop builds remain self-contained. To create a separate split Web variant, run this on a fresh index.html export before any HTML inlining. Use a new output directory. Serve the whole directory together on the same origin.

```bash
python3 -B tools/bridge3d/split_web.py "$d/build/web" "$d/build/split"
mkdir -p "$d/build/check"
echo config_version=5 > "$d/build/check/project.godot"
cp tools/bridge3d/split_check.gd "$d/build/check/"
godot --headless --path "$d/build/check" -s split_check.gd -- "$d/build/split"
```

The shell supplies content hashes. Wave 1 prefetches the Queen and Wave 2 prefetches the Thresher. During a slow or failed transition the simulation and replay stop together. Retry downloads the missing pack. The menu remains available. The isolated test supplies a corrupt body before each valid download. Mounting and constructing the actors still run on the main thread. Profile these costs on phones before enabling this variant by default. Single-file distribution should keep the original complete export.

## Browser recovery regression

Use Godot 4.7.2 with Web templates, Node with Playwright and Chromium. From the checkout run the script below, then use the absolute staging directory it prints on the first line as D. Set CHROMIUM to a local executable if using system Chromium.

```bash
bash tools/bridge3d/web_run.sh
CHROMIUM=/usr/bin/chromium node tools/bridge3d/web_run.cjs "$D/build/check"
```

This creates a disposable test scene and a native control recording. Never distribute the test export as a playable build. The local server flips one byte on the first request for each boss. The test presses Retry after each failure and checks that blocked physics updates preserve the input count, both transitions occur in order, each pack is requested twice, and the victory tick and recruit count match the replayed native control. The browser batches up to 320 physics steps per rendered frame. Use this for correctness, not frame rate or device performance. The harness does not compare every intermediate browser state.

## Fast boss stage

For the lower-latency split variant, use a fresh stage from prepare.sh and run
`bash tools/bridge3d/fast_boss.sh "$d"` after the first import and before
exporting Web. Then run split_web.py as above. The automated browser run uses
this variant. Skip fast_boss.sh for smaller transfers. Keep the two exports
in separate directories.

Godot stores the deferred 1024px textures with mipmaps in raw format, and
the Queen mesh includes baked wing and limb weights. The skin stays in the
Queen pack. No resolution reduction or GPU compression extension is required.
The loader verifies 512 KiB per idle frame and loads one texture or model per
step. The bridge only activates the prepared actor at the appropriate wave.
Retry changes the request URL while retaining the original digest.

| Player pack | Compact MB | Fast MB |
|---|---:|---:|
| Core | 33.52 | 33.53 |
| Queen | 2.47 | 5.26 |
| Thresher | 3.62 | 8.89 |

These are file sizes before transport compression. The additional 8.06 MB is
deferred. Test the transfer time on a slow network before shipping by default.
The browser harness expects the first unqualified response for each boss to
fail integrity verification. It also exits and reopens practice while the
first request is active, then runs the whole campaign. A passing run checks
that no second copy of the same initial request was needed.
