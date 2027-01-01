# Plants and regions of the island • build 75

All trees, bushes, ferns and boulders come from CC0 scans by Poly Haven, apart from the coconut and royal palms, which `nursery.py` draws because no free scan exists. The steps below write everything in `flora/plants`, `flora/grove.dat`, `regions.u8` and `land/`. FOLDER is any empty folder outside the project.

1. `python tools/flora/nursery.py` reduces the scans to leaf cards and simple wood. It needs numpy, pillow, scipy, bpy and fast-simplification. `press.gd` then writes three weights of each model and its leaf and bark pictures.
2. `regions.gd` exports the ground heights and `regions.py` draws the map of landscapes: `regions.u8` for the game and `land/regions_a.png` and `land/regions_b.png` for the ground shader.
3. `plant.gd` plants every tree. Run it in parts to use all cores, then once more with `join`.
4. `portrait.gd` photographs each tree from 16 sides and 3 heights, on a screen or under xvfb. `portraits.py` packs the pictures for the far trees.
5. `tools/land/soils.py` packs the ground scans. `tools/land/distant.gd` builds the far island. Run it again when heights, roads or beaches change.

What grows where is in `flora/ecology.gd`, and the names, sizes and trunk widths of the plants in `flora/garden.gd`.

```sh
godot --headless -s tools/flora/check.gd
godot --headless -s tools/check_biomes.gd
```

The files of the earlier plants (`flora/branch*`, `crown*`, `spray*`, `card*`, `palm_*`, `plant?_?.res`, `stand.gd`, `materials/botany`, `materials/basalt` and the tools for them) are kept in the project for reference. `export_presets.cfg` leaves them out of the app. The notes on them follow.

# Island flight vegetation and horizon • build 45

Flight uses the improved Grove Survey meshes, Subcraft maps, wind, wash and
overlapping distance bands. Grove Survey remains a separate fixed test patch.
The regional mix is an artistic approximation informed by elevation, the baked
forest field, local noise, slope and proximity to mapped landmarks.

| Habitat | Planting |
| --- | --- |
| Cays and coastal shelves | Coconut palms, occasional fig and kapok |
| Tidal delta | Low fig crowns over retained mangrove prop roots, taller figs and kapok on higher banks |
| Farmland | Short acacia, eucalyptus and fig clusters separated by fields |
| Drier mainland | Scattered acacia and eucalyptus, sparse golden grass |
| Moist forest and gorge | Fig, kapok, eucalyptus and a denser understory |
| Ridges and pass | Pine and eucalyptus thinning toward exposed summits |
| Town margins | Sparse palms, eucalyptus and acacia outside the port and city exclusion areas |

Flight streams a 13 × 13 window of 80 m sectors around the camera. The inner
nine sectors populate immediately on a jump. The queue fills two more sectors
per frame. Tree placement uses seeded candidates with variable minimum spacing
and reserved margins. Hand-placed palms and tidal root clusters have their
own spacing. Mission vegetation remains decorative. Survey trunk collisions
stay in the survey. The final billboards fade from 335 to 440 m. Nearby
canopy shade uses a terrain-space mask updated on sector crossings.

The sky retains the HDR panorama for lighting. The displayed sky and planar
reflection use a marine gradient. The existing mist pass blends the forward
view from 155 to 695 m, accounting for the sea plane even when transparent
water leaves the depth buffer untouched. The forward camera still clips at
780 m. No extra full-screen pass is required.

Run the regional, streaming and comparison checks from the project root.

```sh
godot --headless -s tools/check_biomes.gd
godot --headless -s tools/flora/check.gd
godot --fixed-fps 60 --resolution 1040x480 -s tools/biome_views.gd -- /tmp/flight-
```

Single-frame counters from the desktop mobile renderer using Vulkan llvmpipe.
The two offshore baselines use Build 44 APK data. Other baselines use Build
44 source. These are rendering primitives across passes, not physical device
triangle counts or FPS. Check the low delta crossing and a full climb in
both forward views on Android.

| View | Draw calls 44 | Draw calls 45 | Primitives 44 | Primitives 45 |
| --- | ---: | ---: | ---: | ---: |
| Chase offshore | 207 | 216 | 434314 | 436048 |
| Nose offshore | 123 | 128 | 332456 | 333724 |
| Chase inland | 746 | 680 | 1651342 | 1258654 |
| Nose inland | 679 | 596 | 1865036 | 1306304 |
| Cane Valley | 353 | 308 | 1385151 | 1092076 |
| Rainforest | 193 | 205 | 3963082 | 407827 |
| Ironclad Pass | 240 | 222 | 1255580 | 775409 |
| Tidal delta | 283 | 309 | 750002 | 1185270 |

# Coconut palm distance comparison • build 42

Grove Test A renders the build 41 canopy. B uses the same seeded TreeGen
coconut palm, with a tapered leaflet cutout close up and curved fronds
at intermediate distances. Wind, simulated rotor position, undergrowth,
terrain, camera, density, and grass are shared. For the other five
species the overhead atlas slice starts to appear at a shallower angle
to reduce the X-shaped silhouette. The final billboard remains unchanged.

Run `godot --headless -s tools/flora/palm.gd` after regenerating the
TreeGen sources. The bake expects Coconut Palm seed 1066 with 25 fronds
and 68 pairs of pinnae per frond. It reads the paired folded blade
anchors and tips, retains the reduced wooden skeleton and creates two
curved wings per frond with a mipmapped leaflet mask. The medium tier
uses 2030 triangles instead of 2710. The outer tier costs 1130 triangles
instead of the original six. Both use the existing MultiMesh slots.

Capture the zoom sweep on a display with
`godot --fixed-fps 60 -s tools/flora/compare.gd -- /tmp/palm- --palm`.
On Android, capture the scorecard, select Inspect, advance to Coconut
palm and sweep the right slider in both directions. Compare with Y while
stationary at 26, 36 and 55 m. Look for gaps between the two sides of
the frond, noisy tips or sudden changes in brightness. Manual zoom
releases the initial full-detail lock. The distances shown are camera
orbit radii. The renderer uses distances to the tree base.

| Matched desktop flight frame | Calls | Primitives | Resident foliage triangles |
| --- | ---: | ---: | ---: |
| A • Build 41 | 184 | 968022 | 1986074 |
| B • Fronds | 184 | 993402 | 2011454 |

Godot Mobile renderer on desktop llvmpipe, one frame per variant.
No device frame timing was available for this comparison. These meshes
remain in the survey until Android testing confirms the cost in motion.

# Wind, rotor wash and procedural grass • build 40

Mission trees and grass sample a world-space flow field. The base direction
comes from the coastal wind and weather. Two travelling waves modulate
gusts. Rotor position comes from the interpolated aircraft transform and
rotor hub, independent of camera mode. Wash pushes vegetation down and
outward, with slight swirl. It tapers from 5 to 30 m below the hub and
from a 4 m core to a radius of 13 m plus a quarter of the vertical gap.
This vertex approximation has no persistent turbulence simulation.

Grass uses 25 recycled MultiMeshes around the aircraft, with one new 15 m
cell populated per mission frame. Each cell has at most 300 tufts of nine
tapered blades, with no dynamic shadows or collisions. Noise breaks up
coverage. A deterministic seed per cell preserves placement on return.
Grass rejects low or steep ground, mapped roads, Citadel streets, roofs
and the immediate vicinity of zone markers. Decorative props without
footprint data can still overlap grass.

Grove Test A uses the build 39 survey sway without grass. B uses the new
airflow and grass. Both use build 39 species meshes. The flight measures
the full vegetation pass, including grass streaming. Inspect hides the
aircraft and simulates a hub 7 m above the focus and 3.5 m east, 1 m south.
Use Grass / LB for ground level, Wash / A to toggle wind only and Y to
compare with A. Standing still should show moving gusts even with wash off.
Use `godot --fixed-fps 60 -s tools/flora/compare.gd -- /tmp/grove- --wind`
for matching flight, kapok and ground stills. Record the phone scorecard
and fly a low pass in a mission to judge motion and frame pacing.

| Matched desktop flight frame | Calls | Primitives | Resident foliage triangles |
| --- | ---: | ---: | ---: |
| A • build 39 survey | 169 | 878706 | 1837250 |
| B • Wind | 184 | 968022 | 1986074 |

These are single-frame Godot Mobile counts on llvmpipe. The 148824
extra resident triangles represent 5512 tufts before culling. This
comparison does not establish FPS on a phone. Grove Test retains the
six detailed species. Missions retain their existing tree geometry.

# Species foliage and aerial canopy coverage • build 39

Grove Test A reproduces build 38. B retains its TreeGen meshes, placement,
Subcraft bark and leaf maps, wind, transition distances and ordered dither.
One extra mipmapped lookup on the two closest tiers defines a different
leaf arrangement per species. Run `godot --headless -s tools/flora/sprays.gd`
to regenerate all six packed textures. The fold UV runs from −1 to 1
across each blade and 0 to 1 along the stem. Red carries local shading
and veins, green changes the leaf tint, blue changes the normal and alpha
cuts out the shape. The cutoff relaxes at small projected sizes.

The third tier uses the existing aerial atlas cell on two extra triangles
per tree, in the same batch as the two upright planes. The crown shader
suppresses this cap near the horizon. The final billboard stays unchanged.

Run `godot --headless -s tools/flora/check.gd` for A/B and input checks.
On a display, capture six species with
`godot --fixed-fps 60 -s tools/flora/compare.gd -- /tmp/grove-`.
Append `--sweep` to capture a kapok at 21, 34, 57 and 85 m and a steep
74 m view instead. Both modes include a matching flight frame.

| Matched flight frame (Godot Mobile on desktop llvmpipe) | Calls | Primitives | Resident foliage triangles |
| --- | ---: | ---: | ---: |
| A • build 38 | 169 | 877762 | 1836306 |
| B • Sprays | 169 | 878706 | 1837250 |

These counts describe a single frame. They cannot predict the shader cost
on a phone. Capture the results screen on Android for mean FPS, P95,
draw calls, primitives and resident foliage triangles. Keep the change
confined to the survey until device performance and motion are verified.

# Subcraft and distance transitions • build 38

Grove Test A uses the build 37 mesh materials and discrete LODs. B uses
the Subcraft relief and complementary screen-space coverage. Both use the
same mesh resources and placement. The original phone test on SM-S948B
(Adreno 840) measured 115.11 FPS, 11.87 ms P95, 187 calls, 658370
primitives and 1553449 resident foliage triangles for the build 37 mesh.
This measurement does not establish performance on a mid-range phone.

| Matched desktop flight frame | Calls | Primitives | Resident foliage triangles |
| --- | ---: | ---: | ---: |
| Build 37 | 165 | 641998 | 1568691 |
| Blend | 169 | 877762 | 1836306 |

These are single Godot Mobile renderer frames on llvmpipe. Overlapping meshes
increase submission cost. Compare P95 and mean FPS on device before rollout.
No changes to mission trees in this build.

## Test the transitions

Run Grove Test, screenshot the scorecard, then select Inspect. Use the
right-side slider or the controller's left stick to move from 8 to 85 m.
This releases the close-up detail lock for the selected tree. Leave the
camera still and use Y or the centre button to compare A and B. Repeat
at 20–33 m and 49–69 m in both directions. Check for flicker at blade
edges, holes in crowns and sudden silhouette changes. The slider gives
orbit radius. The shader uses the actual camera distance to the trunk.
The outer tree transition spans 135–173 m and is visible on the hillside.
Understory tiers overlap at 17–25 and 33–43 m and fade out at 55–71 m.
Each tier is loaded 3 m early, matching the maximum travel between
batch updates. The shader recalculates coverage each frame. A fixed
pixel pattern avoids temporal noise but can look stippled while blending.

## Editable texture source

Open Botany.subcraft in Subcraft 0.8.4 to adjust the non-destructive layers.
To rebuild, create /tmp/patina38/maps and run
`blender -b -P tools/flora/relief.py` from the project root. Import
/tmp/patina38/Botany.glb into Subcraft, run botany.rhai via Plugins and
copy the BaseColor, Normal and ORM PNGs from the maps directory to
materials/botany, dropping the Botany_Botany_ prefix. Keep mipmaps enabled.
The left half is bark and the right half is leaf tissue. The shader uses
the OpenGL normal and the AO and roughness channels of the packed map.
Both surfaces are nonmetallic. The source project stays outside the APK.

# Branch geometry • build 37

The build 36 survey on SM-S948B / Adreno 840 measured the following.

| Pass | FPS | P95 ms | Calls | Primitives | Loaded flora triangles |
|---|---:|---:|---:|---:|---:|
| Build 35 | 115.90 | 10.88 | 171 | 954645 | 1874203 |
| Mixed | 112.28 | 14.59 | 188 | 550658 | 1441523 |

The mixed version reduced geometry but raised frame time. The device
screenshots showed doubled trunk edges and planar foliage intersections.
This run does not establish mid-range performance.

Build 37 replays the mixed version as A. B uses the same seeded transforms
and camera path. Within roughly 27 m, each tree uses 17,069–20,981 triangles.
A reduced mesh with 2,686–2,710 triangles extends to roughly 59 m. These
two thresholds have 4.55 m hysteresis on either side. More distant tiers
use the original crossed cards and billboard. The selected tree in Inspect
stays at the highest tier. Show A / Show B (Y or C) swaps both nearby tiers
without changing the orbit or timed scores. Cutout leaves increase both
geometry and fragment cost. Compare the Android P95 as well as mean FPS.

## Regenerating nearby trees

Follow the native importer preparation in the original bake instructions below.
Use the same ProcThreeTree checkout with meshoptimizer 0.25.0 installed in
addition to three. Run from the project root.

```sh
cp tools/flora/branches.mjs "$TREEGEN/"
cp tools/flora/branches.gd "$TREEGEN/plugins/godot/"
node "$TREEGEN/branches.mjs"
godot --headless --path "$TREEGEN/plugins/godot" -s branches.gd -- "$PWD/flora"
godot --headless --import
godot --headless -s tools/flora/check.gd
godot --audio-driver Dummy --fixed-fps 60 -s tools/flora/compare.gd -- /tmp/tree-view-
```

The bake simplifies each generated woody skeleton using MeshoptSimplifier.
Leaf sampling retains whole six-vertex folds and enlarges the retained
leaves to recover crown coverage. This is a mobile approximation. Some fine
twigs can be pruned. The near surface contains both wood and leaves in one
instanced draw per species and tier. No Meshy models are used.

# Mixed grove • build 36

The build 35 phone result (SM-S948B, Adreno 840) for the old TreeGen candidate
was 116.33 FPS, 10.88 ms P95, 171 calls, 954,549 primitives and 1,874,211
loaded flora triangles. The original pass was 119.95 FPS, 8.62 ms P95, 173
calls, 4,688,829 primitives and 2,617,116 loaded flora triangles. This is one
device measurement. The new forest still needs an Android run.

Grove Test now uses that earlier TreeGen candidate as A and the mixed forest
as B. The same timed chase route and camera settings are used. Distribution,
species, materials, grounding and geometry vary together in B. The flora
triangle estimate counts instanced meshes. The single static ground shade
mesh is included only in whole-scene primitives. Both variants remain
isolated from missions. Inspect (X or I) on the results page selects one
example of each species. Use the D-pad or Next and Previous to switch and
drag or use right stick to orbit. Return to results with X, I or Results.

## Rebuilding the mixed canopies

Keep the original bake below for the baseline and understory. With the same
TreeGen checkout and dependencies, from the Tidehawk project root run

```sh
cp tools/flora/crowns.mjs "$TREEGEN/"
node "$TREEGEN/crowns.mjs"
python tools/flora/bounds.py
godot --headless --import
godot --headless -s tools/flora/check.gd
```

The full-resolution procedural geometry is rasterized into depth slices from
two directions plus an overhead cap. Close trees have up to nine cropped
planes. Mid-distance trees have three, then two. The last tier faces the
camera. These approximations can reveal flat sections at grazing angles.
The canopy shade follows the sampled terrain, with no new sun shadow passes.
The mixed bake does not require satellite imagery or Meshy.

# Grove survey • build 35

Select Grove Test on the title screen (X on a controller, F8 on desktop).
Keep the app foregrounded for both passes. Screenshot the results, then tap or
press A to cycle through the two survey photos and the scorecard. Exit with B
or the upper-right exit control. No network upload or checkpoint writes.

A uses the shipping forest. B replaces its nearest nine tiles in this one test
area. The chase camera follows the same timed loop from (-3250, 137, -2701)
in both cases. Photos use the stationary starting pose and are read back before
timing. Each run measures 18 seconds of wall time after warm-up. Wind uses
shader time. Combat, mission progression and player input are suspended.
This isolates rendering and LOD cost. It cannot certify combat or world streaming.

Report the phone model, power mode, refresh rate and scorecard. FPS is frames
divided by elapsed seconds. P95 is the nearest-rank 95th percentile frame time.
Calls and primitives are RenderingServer totals averaged over sampled frames.
Primitives include non-triangle work. Flora tris are indexed triangles times
instance counts in the loaded grove batches before frustum culling, excluding
additional passes. They are not device GPU triangle counters.
Do not enable B in missions until a mid-range Android device sustains 60 FPS.
Repeat after warm-up to check thermal effects and inspect P95 against 16.67 ms.

## Offline bake

Use SamG-Coder/ProcThreeTree v2.31.0 (MIT notice alongside this file), Node 24,
three 0.187.0, NumPy, Pillow and Godot 4.7.2. From the Tidehawk root with
TREEGEN pointing at the separate checkout with dependencies installed, run

```sh
cp tools/flora/grow.mjs "$TREEGEN/"
(cd "$TREEGEN" && node grow.mjs)
python tools/flora/cards.py
project="$TREEGEN/plugins/godot"
touch "$project/project.godot"
cp tools/flora/bake.gd "$project/"
sed 's/^extends EditorImportPlugin/extends RefCounted/' "$project/addons/treegen/import.gd" > "$project/addons/treegen/runtime_import.gd"
godot --headless --path "$project" -s bake.gd -- "$PWD/flora"
godot --headless --import
godot --headless -s tools/flora/check.gd
```

The adapter uses TreeGen's growth engine and native Godot importer mesh reader
with an offline base class substitution because the editor plugin cannot run in
a SceneTree script. It bypasses the standalone scene exporter. Vertex clustering
builds three mobile tiers, preserving separate bark and leaves. Wind weights and
leaf masks travel in UV. Tree impostors are rasterized from the original geometry.
Nearby trunks use approximate capsules. The game flight height sampler still uses
terrain and roofs. The candidate is a bounded test, not a streaming replacement.
Placement uses seeded variable-radius Poisson rejection and the road/anchor
exclusion mask from tools/island/bake.py. Density and clearance still need
review before expanding to other tiles.

## Performance audit and deferred assets

- Grove batches reuse MultiMesh buffers. Trees switch at 36/78/154 m with
  6 m margins. Understory switches at 21/38/63 m with 3 m margins and
  disappears at the last boundary. B adds no shadow casters or fog passes.
  Existing sunlight has four splits over 62 m. Review existing nonhero casters.
- Ordnance has reusable draw batches and audio players. Shot nodes, lights and
  puff objects still allocate. Full projectile/particle/debris pooling is open.
  Terrain tiles and settlement lookup blocks partition some queries. Gun targeting
  still scans the list. No claim of a complete AI spatial index.
- The bake uses compressed Godot resources. Validate KTX2/Basis and Meshopt or
  Draco via glTF-Transform on the target importer before adopting them.
- Defer settlement and verge passes until the device gate. Capture matching views
  and counters independently for each. No Meshy generation without confirmation.
  After approval, retopologize and unwrap raw hero models in Blender. In Subcraft
  layer base fill, macro tint, edge chips, AO grime, local patina and scratches.
  Bake ORM (R AO, G roughness, B metallic) and OpenGL Y+ normals. Verify scale,
  pivots, collision, materials and LODs in Godot before swapping assets.
