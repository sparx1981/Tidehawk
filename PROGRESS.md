# Tidehawk progress

## Current milestone

- World Design Specification reviewed. Godot 4 and the existing Android flight and rescue loop remain the implementation base.
- The world registry contains six territories, fifteen ranked hostile areas and one HQ. Kestrel Sound supplies the playable prototype for Tidehawk Atoll, Beacon Cay, Saltmarsh Point and Breaker Ridge. Ranks 4–15 are catalogued for future world construction.
- The world map opens via the radar, M or controller Back. It pauses the sortie and shows nearby discovered areas and rescued sites. Discovery, rescues, and sortie completion persist in a single local checkpoint. Rescued sites unlock low-speed refuel, repair and rocket services. Retry resumes from HQ. Cleared guns at rescued sites stay cleared. Finishing the sortie opens free flight.

- Selectable map markers show pad availability. Safe fast travel runs between Tidehawk Atoll and liberated forward pads. A low-speed hover over an unlocked origin pad is required. Nearby hostile guns, shots in flight and an active winch block travel.
- Beacon Cay has a striped lighthouse, Saltmarsh Point has a stilt boathouse and jetty, and Breaker Ridge has a shallow rocky spine with a radar station. These are visual landmarks within the existing flight and rescue spaces.
- Checkpoint version 2 records individual emplacements using stable IDs and loads version 1 saves. Individual wrecks persist before and after a crew rescue.
- The red cargo containers share the tested Subcraft 1K material. The blue and yellow containers and coastal rocks still use their existing materials.

## Next

- Expand the terrain past the starter areas and define authored mission locations for ranks 4–7. Add structure interaction and sightline handling as those missions need them.
- Continue Subcraft rollout to the coastal rock and scenery materials after the first playable world slice. Defer Meshy geometry work.
- Replace the launcher artwork once the original PNG or JPEG is available to the build environment.
- Android hardware testing is pending. Economy, save slots and the rest of the world are subsequent milestones.
