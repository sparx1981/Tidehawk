# Tidehawk

An original isometric helicopter game for Android, built in Godot 4.7.2. Version 0.4 has one sortie in Kestrel Sound. The aircraft, island geometry and sounds are generated from original code. The included material scans are CC0. No ROM, game data or external asset pack is required.

## Fly

Tap to launch or press A. Fly toward the gold marker. Destroy both guns at each marked island, then hold position over the pad for 1.65 seconds to bring the crew aboard. Return to the southern base with all three crews. Visit base at any time for repairs, fuel and rockets.

| Action | Touch | Android gamepad | Keyboard |
| --- | --- | --- | --- |
| Fly | Left stick | Left stick | Arrows |
| Cannon | Hold GUN | A, RB or RT | Space |
| Rocket | RKT | B or LB | R |
| Pause | II | Start | Esc |

A gold sight marks the closest gun within 18 metres. When there is no lock, the white sight shows where a shot will land. Hold the cannon for continuous fire or tap the rocket button for one open-water shot. Against locked targets, hold the rocket button to keep firing while targets remain.

The cannon has unlimited ammunition. One rocket or six cannon hits destroy a gun. Damage applies on impact. The targeting system accounts for ammunition already in flight.

Connect USB or pair Bluetooth through Android first. Mappings depend on the Android driver. Press A to activate a connected pad.

## Rendering

The game targets Godot's Mobile Vulkan renderer. The aircraft and mission geometry are unchanged in 0.4.

- **Weapons.** Cannon tracers, alternating rocket pods, motor light and exhaust follow the projectile path. Impact debris, dust, spray and muzzle flashes share a batch capped at 512 particles. The tracers and rockets use arcade trajectories. Free fire samples the terrain and sea, while automatic targeting follows the chosen emplacement. Scenery props do not block rounds.
- **Water.** A 96 × 96 moving height field solves a damped wave equation at 24 Hz. The simulation retains overlapping cells when the aircraft moves. Impact impulses and the rotor disturb the same field. Land blocks waves and the outer cells damp them. The water shader uses the field for vertex displacement, surface slopes and foam.
- **Lighting and shadows.** Warm sunlight casts four blended shadow cascades. A cool fill, procedural sky reflections, a shadowed aircraft searchlight and short-lived explosion lights illuminate the scene. Eight samples along each camera ray estimate haze and sun shafts. Occlusion for the shafts uses screen depth, so offscreen objects cannot block them.
- **Rotor wash.** The water surface drops beneath the rotor, rises near the edge of the disk and distorts planar reflections. Six recent positions drive trailing waves and foam. Wash strength falls with height and speed. The water uses a reduced-resolution mirror camera, animated normal maps, Fresnel response and seabed caustics.
- **Dust, spray and smoke.** The renderer integrates density inside local boxes with up to fourteen samples per pixel. The terrain height map switches the downdraft from dust to spray along shorelines. Destroyed guns emit heated smoke that drifts, expands and fades over fourteen seconds. These are shader approximations of fluid motion.
- **Materials.** Terrain samples and packed maps provide ambient occlusion. Seeded noise, scratches and normal gradients add surface detail. Leaf transmission approximates subsurface scattering. The final image uses glow and ACES tone mapping.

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

Run `python generate.py` with NumPy and Pillow to regenerate the source maps and original effects. Run `python weapon_audio.py` with NumPy to regenerate the cannon, launch, metal impact and splash audio. The generated assets are checked in. Test on real hardware before distribution, especially sustained frame rate, touch layout, controller disconnects and Android app resume.

## Material credits

Poly Haven distributes the following [CC0 assets](https://polyhaven.com/license). The scans directory contains 1K diffuse, OpenGL normal and packed ambient occlusion, roughness and metallic maps. The runtime uses the diffuse and normal maps and the first two packed channels. The airframe has separately tuned metallic response.

| Asset | Artist | Use |
| --- | --- | --- |
| [Coast Sand 02](https://polyhaven.com/a/coast_sand_02) | Rob Tuytel | Beach and seabed |
| [Aerial Grass Rock](https://polyhaven.com/a/aerial_grass_rock) | Rob Tuytel | Upper shore |
| [Coast Land Rocks 01](https://polyhaven.com/a/coast_land_rocks_01) | Rob Tuytel and Rico Cilliers | Triplanar rock surfaces |
| [Hangar Concrete Floor](https://polyhaven.com/a/hangar_concrete_floor) | Dimitrios Savva | Helipads |
| [Green Metal Rust](https://polyhaven.com/a/green_metal_rust) | Rob Tuytel | Aircraft paint |

For visual regression checks, run Godot from the project directory with `godot -- --capture`. The editor executable saves rocket.png, splash.png, ripples.png, cannon.png and detonation.png in the parent directory. The Android build skips this diagnostic path.
