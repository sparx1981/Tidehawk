# Road surfaces • Build 47

The alignment, station heights, strip indices and bridge layout are unchanged.
The competing road is looked up at build time in 12 m bins. The second UV
pair carries overlap strength and the strongest adjoining paving strength.
At a crossing this suppresses the verges, edge chips and paint of both
ribbons. Every repeated boundary row retains its station distance, world
projection and crossing attributes. Detail does not restart at batch seams.

## Reproduction

Run Blender 4.3 with `blender -b -t 2 -P tools/roads/kit.py` at project root.
It exports the scenery kit and /tmp/road47/Aggregate.glb. In Subcraft 0.8.4,
open the GLB, create /tmp/road47/maps and run gravel.rhai. The saved editable
project is Aggregate.subcraft. Run
`python tools/roads/pack.py /tmp/road47/maps` with NumPy, SciPy and Pillow,
then import in Godot with mipmaps enabled.

| Texture | Interpretation |
| --- | --- |
| BaseColor | sRGB, converted to linear by the source_color sampler |
| Normal | OpenGL Y+, no green inversion |
| ORM | Linear occlusion, roughness and metallic |
| Macro | Linear fitted 16-bit source height, roughness, low-frequency tint |
| Detail | Linear normal XY, grain centred on 0.5 |

Subcraft supplies the mineral base, binder variation, chipped edges, grime,
bleaching and abrasion. Lane-specific wear, fatigue cracks, steering wander,
wheel grooves and water accumulation use distance and weather in the shader.
The material scores use exponent four after normalization. Near the ground,
one parallax correction uses a second height lookup. Steep faces blend three
projections instead. Wheel berms are a shading effect. The collision mesh
does not change. The Citadel applies a related finish to its concrete squares
and walkways using the original street classification and crossing layout.

The projection pool has 72 road-only slots with 12 reserved for fading
impact marks. A separate beam cookie, one spotlight and a short brake fill
follow the closest parked vehicle within 31 m. The spotlight does not allocate
a shadow map. Detail-grid contact shadows use the existing baked mask. The
system does not implement moving traffic or persistent wheel deformation.

## Source review

- [Rally](https://github.com/sparx1981/Rally/tree/866d7ea/scripts) uses boxed
  gate sections, paired rails, bound straw and batched roadside models.
- [PaperRacers](https://github.com/sparx1981/PaperRacers/tree/c860657/assets/models)
  contains a forklift, jetty, tug, trawler, rocks, lighthouse and animals.
  The post and rail generators are useful references. Its credited Meshy
  models were left out of this pass.
- [PaperRacersLandmarks](https://github.com/sparx1981/PaperRacersLandmarks/tree/bae8d1c)
  contained only a README on the default branch.
- [Maze3D](https://github.com/sparx1981/Maze3D/tree/2914b25) builds procedural
  props in Kotlin, including cones, stacked hay and street lamps. The Blender
  kit adapts the bound straw detail to Tidehawk's scale.

## Verification

Run `godot --headless -s tools/roads/check.gd` for grades, penetration,
junction attributes, fences, pool reuse, light range and firing tests.
For paired views use the same script and rendering settings for both builds,
e.g. `godot --resolution 960x444 --fixed-fps 60 -s tools/roads/fields.gd -- /tmp/after- tar tar_low`.
Repeat for city, dirt and marsh, with and without the _low suffix, then cane.
Compare printed camera transforms before evaluating the images. Desktop
llvmpipe primitive counts describe the whole frame. Android FPS and GPU timing
require a device.

## Matched frame counts

Build 46 to Build 47 development passes. The tar and city frames isolate the first pass.

| Camera | Draw calls | Frame primitives |
| --- | ---: | ---: |
| Frontier junction · Aerial | 145 → 145 | 245,714 → 245,714 |
| Frontier junction · Street | 306 → 306 | 382,270 → 382,270 |
| Citadel concrete · Aerial | 266 → 266 | 214,914 → 214,914 |
| Citadel concrete · Street | 281 → 281 | 234,937 → 234,937 |
| Red Barn Flats · Aerial | 279 → 285 | 1,068,259 → 1,087,941 |
| Red Barn Flats · Street | 289 → 294 | 3,172,210 → 3,079,038 |
| Wetland crossing · Aerial | 285 → 285 | 1,358,200 → 1,266,653 |
| Wetland crossing · Street | 366 → 367 | 3,074,964 → 2,818,936 |
| Cane Valley · Aerial | 364 → 273 | 1,370,301 → 1,470,557 |
