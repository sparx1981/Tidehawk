# Ironclad freight pass

For current builds follow the [island rebuild](../island/README.md). The following historical 0.32 instructions describe the first pass.

This first 798 m square replaces four coarse tiles between Ironclad Pass and Cloudspire Peak. Head for (1145, -3280) on the eastern highlands road. Version 0.33 extends the workflow to the rest of the world.

## Provenance and rebuild

- [Mapzen Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) provide the [Skadi N32W017 elevation grid](https://s3.amazonaws.com/elevation-tiles-prod/skadi/N32/N32W017.hgt.gz). Save as /tmp/m.gz. This multi-source DEM is not a direct OpenTopography download.
- [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL. Save [the reference extract](https://api.openstreetmap.org/api/0.6/map?bbox=-16.91,32.65,-16.9,32.66) as /tmp/m.osm. The reference is live and may change. BlenderGIS imports highways including bridge ways and building polygons with elevation projection. The script reports crossing statistics. No OSM geometry or satellite imagery is exported. The road, bridge and industrial plots are original designs.
- From the project root, run `godot --headless -s tools/valley/base.gd` to sample the original perimeter, then `blender -b -P tools/valley/import.py` with BlenderGIS installed as BlenderGIS. Tested with Blender 4.3.2 and domlysz/BlenderGIS 2add45ff. The script resamples the basin in EPSG:3857, rotates two cuts independently, blends ridgelines, carves the road and freight yard and fades back into the old terrain. The export includes only the selected fictional mesh. The companion little-endian float32 grid shares its diagonal and vertex spacing. Godot builds a static triangle collider from the GLB and samples the grid for flight and placement.
- Run `blender -b -P tools/valley/stone.py`. Open /tmp/Basalt.glb in Subcraft 0.8.4 and run basalt.rhai from Plugins. Copy BaseColor, Normal and ORM from /tmp/rocks into materials/basalt with the basalt_Basalt_ prefix removed. The land shader projects these across three axes on steep slopes. Run `godot --headless --import` after rebuilding.
- Run `godot --headless -s tools/valley/flight_test.gd` and `godot --headless -s test.gd`. Check the log for script errors as well as exit status. For the comparison use `godot --fixed-fps 60 --audio-driver Dummy -s tools/valley/aerial.gd -- /tmp/pass.png` on a Vulkan display. The baseline includes the weather work with the original terrain and the same camera.

## Flight checks for 0.32

Each route starts at rest five metres above the sampled surface. The harness advances the same controller used in the physics callback for 900 steps of 1/60 s with full stick. It asserts 64 m/s after two seconds and at least 2.9 m of clearance throughout. The urban samples include the rotor margin on roofs. These figures measure simulated positions, not Android frame times.

| Route | Highest sampled surface (m) | Minimum clearance (m) | Largest vertical step (m) |
| --- | ---: | ---: | ---: |
| Open water | 0.00 | 5.00 | 0.13 |
| Ridge eastbound | 127.20 | 4.52 | 1.47 |
| Bridge approach | 147.38 | 4.51 | 0.72 |
| Freight sheds | 152.23 | 5.01 | 0.75 |
| Citadel | 36.20 | 4.42 | 0.39 |
| Diagonal | 130.80 | 5.01 | 1.21 |
| Ridge westbound | 127.23 | 4.52 | 1.89 |

The brake is linear at 48 m/s². A full-speed stop takes about 1.33 s and 42 m, so ease off ahead of the pad. With opposite stick, the rate blends toward 72 m/s² using smoothstep of the negated direction dot product. At zero stick the controller brakes to rest. The analytical altitude spring uses a damping ratio of 1 in each direction, with respective natural frequencies of 6 and 3 rad/s. The target adds 3.8 m at hover (4.85 m with cargo), up to another 10 m at speed, with a 5 m sea-level minimum. The controller samples up to 45 points over 1.4 s of projected motion and eases out the furthest samples.
