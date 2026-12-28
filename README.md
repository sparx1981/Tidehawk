# Tidehawk

An original isometric helicopter game for Android, built in Godot 4.7.2. This first playable build has one sortie in Kestrel Sound. The aircraft, island geometry and sounds are generated from original code. The included material scans are CC0. No ROM, game data or external asset pack is required.

## Fly

Tap to launch or press A. Fly toward the gold marker. Destroy both guns at each marked island, then hold position over the pad for 1.65 seconds to bring the crew aboard. Return to the southern base with all three crews. Visit base at any time for repairs, fuel and rockets.

| Action | Touch | Android gamepad | Keyboard |
| --- | --- | --- | --- |
| Fly | Left stick | Left stick | Arrows |
| Cannon | Hold GUN | A, RB or RT | Space |
| Rocket | RKT | B or LB | R |
| Pause | II | Start | Esc |

Weapons lock on to the closest gun within 18 metres. The cannon has unlimited ammunition. Rockets destroy a gun in one hit. Connect USB or pair Bluetooth through Android first. Mappings depend on the Android driver. Press A to activate a connected pad.

## Rendering

Use the Mobile Vulkan renderer. A reduced-resolution reflected camera draws the scene above the sea plane. The water shader distorts this image with a moving normal map. The seabed shader projects animated caustics. Height samples and material maps provide local ambient occlusion. Weathering and relief come from seeded multi-scale noise, scratches and normal gradients. The aircraft uses roughness, rim lighting and directional shadows. The environment uses glow and ACES. Mist uses eight depth-limited volume samples. Leaf transmission approximates subsurface scattering with thickness-dependent absorption. These are mobile approximations. Models are procedural and the visual target is still in development.

## Build and test

Install Godot 4.7.2 and matching export templates. Configure the Android SDK and JDK in Godot editor settings. The preset exports unsigned for separate signing. Keep signing keys outside this repository.

```sh
godot --headless --import
godot --headless -s test.gd
godot --headless --export-release Android ../unsigned.apk
python normalize.py ../unsigned.apk ../normalized.apk
zipalign -P 16 -f 4 ../normalized.apk ../aligned.apk
apksigner sign --ks /path/to/keystore --out ../Tidehawk.apk ../aligned.apk
apksigner verify --verbose ../Tidehawk.apk
```

Run python generate.py with NumPy and Pillow to regenerate the optional source maps and effects. The generated assets are checked in. Test on real hardware before distribution, especially sustained frame rate, touch layout, controller disconnects and Android app resume.

## Material credits for 0.2

Poly Haven distributes the following [CC0 assets](https://polyhaven.com/license). The scans directory contains 1K diffuse, OpenGL normal and packed ambient occlusion, roughness and metallic maps. The runtime uses the diffuse and normal maps and the first two packed channels. The airframe has separately tuned metallic response.

| Asset | Artist | Use |
| --- | --- | --- |
| [Coast Sand 02](https://polyhaven.com/a/coast_sand_02) | Rob Tuytel | Beach and seabed |
| [Aerial Grass Rock](https://polyhaven.com/a/aerial_grass_rock) | Rob Tuytel | Upper shore |
| [Coast Land Rocks 01](https://polyhaven.com/a/coast_land_rocks_01) | Rob Tuytel and Rico Cilliers | Triplanar rock surfaces |
| [Hangar Concrete Floor](https://polyhaven.com/a/hangar_concrete_floor) | Dimitrios Savva | Helipads |
| [Green Metal Rust](https://polyhaven.com/a/green_metal_rust) | Rob Tuytel | Aircraft paint |

For visual regression checks, run Godot from the project directory with `godot -- --capture`. The editor executable saves flight02.png and hangar.png in the parent directory. The Android build skips this diagnostic path.
