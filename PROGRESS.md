# Tidehawk progress

## Current milestone

- Version 0.47 (48) adds the first economy and upgrade loop from world design sections 11–13. Open HQ Hangar from the title or pause screen with RB, H or touch. Purchases require a slow hover over the Atoll pad outside combat. Confirm a second time to spend. Fast cooling costs 600 credits and changes the cannon interval from 130 to 90 ms. Composite armor costs 1,200 credits and one blueprint and reduces flak damage from 8 to 6.
- Search Cane Valley, Red Barn Flats and the marsh maintenance yard. Within 20 m the crate is logged. Cycle discovered caches with Caches, L3 or L on the regional chart, then use Waypoint or X. Hold within 2.3 m at 8 m AGL or lower and under 3 m/s for 1.65 s. Recovery pays 350 credits and one blueprint once. The beacon at Red Barn Flats moved 5 m off the road, including a matching legacy waypoint.
- Checkpoint v7 reads versions 1–6. It computes available funds from completed objectives less installed modules. Each destroyed AA gun pays 250, each liberated starter pad 1,500, the Dustbowl recorder 400 and six contract completions 600 each. The six are Mistfall, Ironclad, Cloudspire, Port Sovereign, Citadel and HQ survey handover. Saved currency totals are informational.
- Run `godot --headless -s tools/hangar/check.gd` and `godot --headless -s test.gd`. The first suite deliberately attempts two invalid writes to verify rollback. Use `godot --resolution 960x444 --fixed-fps 60 -s tools/hangar/views.gd -- /tmp/flight-` for the Red Barn poses from Build 47 and the new screens. Both camera transforms matched. Desktop Vulkan software rendering reported 285 → 289 draws and 1,087,941 → 1,033,383 primitives aerially, 294 → 307 draws and 3,079,038 → 2,955,860 primitives in Nose. These are single frames, with vegetation subject to streaming. Device frame times and triangle counts remain unmeasured.
- All 7 new checks and 23 existing regression groups passed on desktop against the 258 assets extracted from the signed Android package. The manifest and changelog identify version 0.47, Build 48.
- Next, check update-in-place on Android, resume a pre-48 save and verify the map and hangar with touch and a gamepad. Profile the additional crate draws on hardware before expanding to more sites. Future work includes blueprint runs and active loadouts.

## Previous milestones

- Version 0.46 (47) applies the world design brief to agricultural plots in Cane Valley and Red Barn Flats and a maintenance enclosure in the wetlands. The freight and farm vehicles are parked scenery. The route centre lines, profile limits and bridge spans from 0.45 are unchanged.
- The road shader now reads fitted Subcraft height, packed normal detail and continuous crossing masks. Citadel concrete uses the same relief helpers. The 72-slot decal pool includes twelve short-lived scorch projectors. See [surface workflow, references and matched views](tools/roads/SURFACES.md).
- Next, test the approach to the northern farm bridge in Nose, then the junction at (-426, -720) and the streets around Citadel Core in both cameras on Android. Check frame pacing under rain, especially as the closest vehicle lights activate. A physical Android test is outstanding. Moving vehicles, persistent wheel imprints and further traffic simulation remain future work.

- Android package checks passed on desktop for 443,355 pavement samples, crossing masks, panel counts, pooled impacts, vehicle lighting, aiming and all 23 existing regressions.

- Version 0.33 expands the BlenderGIS terrain workflow to the world grid and adds 16 settlements, 181 buildings and 39 km of roads. See tools/island for data sources, rebuild steps and tests. The freight pass GLB retains its own higher resolution and shares the Subcraft cliff material with the mainland.
- Flight now uses a 60 Hz controller with cubic stick response. Verify low-speed approaches and turns on Android with both touch and physical controllers.

- A moving coastal squall at Port Sovereign ties 3D rain, mist, softer daylight, foliage, wet terrain, rotor-wash drift and harbor chop to the same world-space weather field. The world chart draws the current rain area.

- Android launcher art uses the original cardboard badge with its exterior matte removed and a deep teal adaptive background. The badge stays readable under round and rounded-square masks.
- HQ now receives the completed mainland survey. Hover over the Tidehawk Atoll pad to hand over the log and unlock the saved debrief. The operations hut has a status lamp for the handover.

- Citadel Core has a terrain-following street network, sidewalks and a paved civic square linked to the road from Port Sovereign. The district map uses the same street and building positions as the flight view and supports precise rooftop waypoints.

- Citadel Core closes the mainland survey with three roof scans and a return to the civic helipad. Building heights feed automatic flight clearance, the camera and rotor wash. The chart follows the next scan target and completed stops persist.

- Tactical, Chase and Nose views cycle through one touch control, R3 or V. The chosen view persists across sessions. In-flight guides follow the camera, while the radar stays north-up and shows the aircraft heading. The water mesh follows the aircraft so reflections, waves and wakes render in the distant regions.

- Port Sovereign has a three-leg harbor survey with a sounding launch, channel buoys and a wake on the water. Use a partial stick for formation flying. The launch waits for the helicopter to return to formation and resumes from the last buoy after a retry.

- The chase camera checks the line to the aircraft against the streamed terrain. It rises above ridges on steep approaches such as the Cloudspire summit pad.

- Cloudspire Peak has a three-gate relay route and a summit activation hover. Relay links autosave individually and activation can complete the Cloudspire survey. Ridge antennas, status lights and localized highland mist distinguish the summit.

- Ironclad Pass has a sling-load supply run from the lower platform to the pass pad. The load swings under acceleration, limits cruise and blocks fast travel while aboard. A steady delivery persists and can log Ironclad as the active survey.

- The world and regional charts support panning, zoom, centering on the helicopter and saved waypoints at sites or free positions. The purple flight guide is independent of the gold mission objective. Ironclad Pass has new roadside retaining walls and limestone outcrops.

- Mistfall Gorge has a ranger rescue from its river platform to the relay pad. Pickup and delivery require a low, steady hover. Completed rescue state persists alongside earlier checkpoints. Wooded banks and directional river riffles distinguish the gorge.

- The 11 km × 8 km flyable footprint includes all fifteen site ranks. A full-world chart shows terrain and major roads. The regional chart keeps the original southern sites legible. The broader terrain loads in a bounded set of nearby tiles while the southern terrain keeps its finer grid.
- Mistfall Gorge, Ironclad Pass and Cloudspire Peak cover the Eastern Highlands. The eastern harbor and city bring Port Sovereign and Citadel Core into the survey route. Surveyed distant pads support refuelling, repairs and HQ fast travel, and open-area cruise increases flight range.

- Central Wetlands extends the connected mainland north with a mangrove-lined tidal channel, a sheltered basin and a road junction at Heron Delta. Heron Delta, Silt Basin and Sunken Lock add three survey beacons after Western Agricultural. The channel has calmer water and carries rotor-wash disturbances.

- Western Agricultural is one connected mainland province, with wooded ridges, bays, inland valleys and a road linking ranks 4–7. The existing rescue islands sit offshore. The larger chart draws the terrain itself, and flight clearance and rotor effects read the full height surface on the mainland.

- Android launcher icons now use the supplied Tidehawk cardboard artwork, including an inset foreground for adaptive launcher masks.

- Title and pause menus display the release version and Android build number. The in-game changelog explains where to find recent features. The APK verifier checks that the Android manifest, export preset and shipped changelog agree.

- World Design Specification reviewed. Godot 4 and the existing Android flight and rescue loop remain the implementation base.
- The world registry contains six territories, fifteen ranked hostile areas and one HQ. Kestrel Sound supplies the playable prototype for Tidehawk Atoll, Beacon Cay, Saltmarsh Point and Breaker Ridge. Western Agricultural adds four flyable sites at ranks 4–7. Central Wetlands contains ranks 8–10. Eastern Highlands and the Urban Stronghold cover ranks 11–15.
- The world map opens via the radar, M or controller Back. It pauses the sortie and shows nearby discovered areas and rescued sites. Discovery, rescues, and sortie completion persist in a single local checkpoint. Rescued sites unlock low-speed refuel, repair and rocket services. Retry resumes from HQ. Cleared guns at rescued sites stay cleared. Finishing the sortie opens free flight.

- Selectable map markers show pad availability. Safe fast travel runs between Tidehawk Atoll and liberated forward pads. A low-speed hover over an unlocked origin pad is required. Nearby hostile guns, shots in flight and an active winch block travel.
- Beacon Cay has a striped lighthouse, Saltmarsh Point has a stilt boathouse and jetty, and Breaker Ridge has a shallow rocky spine with a radar station. These are visual landmarks within the existing flight and rescue spaces.
- Checkpoint version 6 includes highland and urban surveys. Versions 1–5 still load, including individual emplacements, western survey progress and the flight recorder where recorded. Individual wrecks persist before and after a crew rescue.
- After the Kestrel Sound rescue, log four western beacons by hovering in order. Cane rows, a barn and silo, a rocky bluff and an old airstrip distinguish the four stops. The shore profile, rotor wash and terrain effects cover the extended grid.
- Dustbowl Strip has an in-flight recorder recovery at a wreck west of the runway. A nearby pilot sees the wreck marker and winches up the recorder from a steady hover. Recovery persists across retries and can be completed during the survey route.
- The red cargo containers share the tested Subcraft 1K material. The blue and yellow containers and coastal rocks still use their existing materials.

## Next

- Add bespoke missions, finer terrain and environmental detail across the full-scale interior. Profile cruise, tile loading and mobile frame times on Android hardware.
- Continue Subcraft rollout to the coastal rock and scenery materials after the first playable world slice. Defer Meshy geometry work.
- Android hardware testing is pending. Save slots, additional upgrades and more world activities remain open.
