# Crowd texture checks

The bridge imports both soldier sheets with mipmaps and binds each imported texture directly. Keep the import settings in prepare.sh with the change to bridge.gd. Restage from source when switching. The staging script measures the raider alpha bounds in Godot before import. The test checks that the resulting 48-pixel trim agrees with the original imported image. Restage from scratch to regenerate the setting after an atlas edit.

Run from the repository root with Godot 4.7.2 Web templates, Playwright and Chromium.

    stage=$(bash tools/sheet-check/export.sh)
    CHROMIUM=/usr/bin/chromium node tools/sheet-check/run.cjs "$stage/build/web"

The disposable project duplicates each input under a control name with default import settings. Never ship this test export. The headless test regenerates the previous mip chain from the base image, compares all bytes and verifies that the shader references the imported resource. The Web test switches only the two material samplers in a frozen scene and compares pixel buffers across three camera positions.

On ff39b1e the 2,304 × 768 and 1,536 × 256 RGBA8 base images total
8,650,752 bytes (8.25 MiB). Previously the bridge retained those textures
alongside separate mipmapped copies. This is a raw texture storage
calculation. Process memory and physical phone FPS were not measured.
The instrumented Web package grew by 548,064 bytes before HTTP compression.
See tools/cabinet-start for the paired timings.
