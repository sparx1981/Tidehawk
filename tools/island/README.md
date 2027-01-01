# Tidehawk island terrain and settlements

Version 0.33 uses a common elevation field for the 11 × 8 km world, the chart, streamed mesh tiles, collision, sea depth, road placement and flight clearance. The 557 × 404 grid has 19.95 m spacing. The freight pass retains its 4.9875 m GLB and the southern mission area retains its 0.57 m grid. The starter islands and wetlands keep their authored shoreline and receive a finer erosion signal on raised ground. The ferry channel, Citadel and the south strait keep local constraints for mission access.

## Data and attribution

Source heights come from [Mapzen Terrain Tiles](https://registry.opendata.aws/terrain-tiles/), a mixed-source elevation product. The build uses three Skadi grids. Only the fictional results are in the game. No satellite imagery, original street vectors or API credentials are required at runtime.

| Input | Local path | Use |
| --- | --- | --- |
| [Madeira](https://s3.amazonaws.com/elevation-tiles-prod/skadi/N32/N32W017.hgt.gz) | /tmp/m.gz | Western catchments, freight pass, fine relief |
| [Tenerife](https://s3.amazonaws.com/elevation-tiles-prod/skadi/N28/N28W017.hgt.gz) | /tmp/t.gz | North divide and Cloudspire volcanic slopes |
| [Maui](https://s3.amazonaws.com/elevation-tiles-prod/skadi/N20/N20W157.hgt.gz) | /tmp/h.gz | Eastern valleys and shelf modulation |
| [Funchal street extract](https://api.openstreetmap.org/api/0.6/map?bbox=-16.91,32.65,-16.9,32.66) | /tmp/m.osm | Building size and road span distributions |

[© OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL. BlenderGIS projected the Funchal highway ways, including bridge ways, and building outlines onto the Madeira reference terrain. The layout uses aggregate measurements from 1,335 filtered footprints and 4,060 edges. No real settlement was copied. The live extract may change.

## Rebuild

Run from the repository root with the source files above, Blender 4.3.2, BlenderGIS installed as BlenderGIS (domlysz/BlenderGIS 2add45ff), Python with NumPy and SciPy, and Godot 4.7.2.

1. Run `godot --headless -s tools/island/reference.gd` to save the old island envelope and trunk road samples.
2. Run `blender -b --python-exit-code 1 -P tools/island/greybox.py` for the three projected DEM meshes and OSM guides.
3. Run `python tools/island/bake.py`. The bake rotates and blends the cuts, preserves the protected areas and uses least-cost routes with slope and water penalties. It grades shared approaches, terraces the lots and exports island.f32, erosion.f32, forest.u8 and tools/roads/source.json. Then run `python tools/roads/plan.py`, which turns those paths into network.json: one clean crossing in each town, side roads that meet the main road square on, and short drives to the helipads. The forest density controls instanced tree batches streamed with the terrain.
4. Run `blender -b --python-exit-code 1 -P tools/valley/import.py` directly. The island bake already supplied /tmp/base.json. Running the original valley/base.gd here would overwrite the new boundary. The [Subcraft recipe](../valley/README.md) supplies the triplanar basalt maps.
5. Run `godot --headless --import`, then `godot --headless -s test.gd` and `godot --headless -s tools/valley/flight_test.gd`. Look for assertion failures as well as the exit code. Verify the APK with verify_release.py before distributing it.

For the matched western view, run `godot --fixed-fps 60 --audio-driver Dummy -s tools/island/aerial.gd -- /tmp/west.png` with Vulkan on a 1280 × 720 display. The camera is at (-2700, 325, -3130) looking at (-2850, 40, -3500) with a 57° field of view. The reference used 0.32 with the same external script.
