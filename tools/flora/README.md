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
