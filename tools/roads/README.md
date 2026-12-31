# Rural roads and sights • Build 46

The road in the Dustbowl approach uses a graded cutting through the ridge.
It keeps an open sky over the carriageway. There is no tunnel interior.
The runway has one level slab. The farm spur links to the northern frontier
and branches to Silt Basin and Sunken Lock. The channel and northern inlet
remain wet under the new decks. Citadel's separate urban streets retain
their existing layout.

The five local alignments in `roads.gd` use a distance-weighted bed profile
and tapered cuts and fills. The larger network samples five points across
each station and fits a grade-limited upper envelope in both directions.
Reapplying that limit after smoothing handles uneven curve samples.
Short mesh sections bound culling. Bridge clearance queries use an 8 m
spatial index. Roadside kit pieces are decorative MultiMesh instances.

The surface treatment adapts the wandering wheel paths, aggregate relief,
wet hollows and tarmac variation in
[Rally's road shader](https://github.com/sparx1981/Rally/blob/866d7eabcad4f9d4d4d1592c0ba988f1f3482a79/shaders/road.gdshader).
Here UV.x runs from −1 to 1 over the carriageway and continues onto
sloping shoulders. World-space noise, aggregate roughness and the terrain
grass texture break up the margins. Bridge decks use a sealed edge.

## Rebuilding the kit

For Build 47 and later use [the updated workflow](SURFACES.md). These are the Build 46 instructions.

1. Run `blender -b -t 2 -P tools/roads/kit.py` at the project root with Blender 4.3.
   It exports `verge.glb` and the Subcraft bake mesh `/tmp/road46/Aggregate.glb`.
2. Open the saved `Aggregate.subcraft` stack to edit the layers. To rebuild
   from scratch, import the bake mesh into Subcraft 0.8.4, create
   `/tmp/road46/maps`, and run `gravel.rhai` from Plugins.
3. Copy the BaseColor, Normal and ORM maps from the output folder into
   `materials/road` without the Aggregate_Aggregate_ prefix. Keep mipmaps
   enabled and OpenGL Y+ normals. ORM packs occlusion, roughness and metallic.

## Checks

Run `godot --headless -s tools/roads/check.gd` for mesh clearance, grades
and free fire. The probe checks interior samples on both sides of the road,
excluding the shoulders which intentionally intersect terrain. It cannot
guarantee clearance at every point. In Chase the free sight sits at 43%
screen height. In Nose it sits at 50%. The test presses the weapon buttons
at three altitudes over water in hover, forward flight and a strafe. Tactical
retains heading-based aiming and nearby emplacements can still engage auto-lock.

Run `godot --fixed-fps 60 --resolution 1040x480 -s tools/roads/views.gd -- /tmp/flight-`
for the same five views. Test on Android by flying north from Dustbowl Strip
in Chase, following the wetland spur to the crossing, then firing over water
while strafing and changing altitude in Chase and Nose.

## Matched camera checks

Build 45 → 46, one frame per view at 1040 × 480 on Godot 4.7.2 Mobile
with desktop Vulkan software rendering. Primitives include the whole view.
The count is not a road triangle count. Vegetation and visibility can
change with grading. Physical Android frame times still need measurement.

| View | Draw calls | Primitives |
| --- | ---: | ---: |
| Dustbowl approach | 773 → 784 | 3,370,420 → 3,356,027 |
| Ridge cutting | 317 → 293 | 1,070,569 → 1,410,259 |
| Delta | 377 → 389 | 1,414,909 → 1,493,776 |
| North bridge | 252 → 259 | 1,379,818 → 1,116,648 |
| Ironclad Pass | 224 → 225 | 705,129 → 697,381 |

The Ironclad Pass camera is obstructed by the existing structure in both
builds. Use that pair for frame counts only.
