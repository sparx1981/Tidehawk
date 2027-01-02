# Tidehawk progress

## Current milestone

- Version 0.90 (91) corrects the size of the picture. Until now the whole game, buttons and text included, was drawn 720 lines high and then stretched over the screen. The stretch mode `viewport` in `project.godot` did that. Nobody had noticed, and version 0.89 chose its render scales as if the 3D picture filled the screen, so its automatic settings would have looked blurred.
- The display is now drawn at the full size of the screen (`canvas_items`). Only the 3D world has its own size, set by the render scale, which goes down to 40%.
- HIGH draws the 3D world up to 1080 lines high and the automatic choice never goes below 860 for it. Before, every level had 720 at most.
- Settings files from older versions keep the number of lines they had. A choice that 0.89 made by itself is measured again.
- Meshes and textures keep the detail that suits the 3D picture and not the finer screen. See `detail()` in `flight_settings.gd`.
- The performance test reports the size of the 3D picture next to that of the screen.
- The shimmer behind the engines copies the right part of the screen, and it no longer bends the weapon pods out of shape.
- All 49 test suites pass. Nobody has tried this version on a phone yet.
- Next: the closed test on Google Play, voices and music by ElevenLabs, buttons you can move and small things to hang in the cockpit.

## Previous milestones

- Version 0.89 (90) is about speed. It also raises the helicopter's ceiling to 150 m, brings the world map up to date and prepares the game for a closed test on Google Play.
- The largest brake was in the game's own code. It read plant data back from the graphics chip several times per frame, and each time the whole game waited. That is gone, in the forests, the meadows, the gorge and the collapsing buildings.
- Parked cars, moored boats, animals and calm water now take turns instead of all being worked out in every step. Ground that nothing collides with no longer builds a collision shape while you fly.
- The graphics chip skips ground that trees and houses hide, draws the mirror picture only when water is in view, and measures mist only where mist can be.
- At the very first start the game measures the phone for a few seconds and picks the best level for a steady 60. Nothing changes by itself after that. FIND BEST FOR THIS PHONE in the Graphics tab measures again. The quality levels now limit the lines of the 3D picture, because a 1440-line phone screen is finer than the eye can see.
- The performance test compares every option with the full picture just before and after, so a phone that warms up no longer spoils the list of savings. The report lists the time of each part of the code.
- The helicopter climbs to 150 m above whatever lies below, faster the higher it is.
- The world map shows the four regions with their rulers and progress, 16 towns, 13 villages, stalls, landmarks and the garage of a getaway. Places has a page for the sites, one for the missions of each region and one for towns.
- New pages for privacy, credits and licenses in the settings. Vibration works on phones now: the app had never asked for that permission.
- All 49 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.88 (89) adds lifelike faces up close, real depth on roads, stony ground and walls, and swimming with your arms in view.
- Walk up to someone, or look through a scope, and they have pores, wrinkles, wet eyes, lashes, real brows, beards and hair. Light goes soft and red as it passes through the skin. Everybody whose face shows has such a head, about 70 people. Faces stay still, as chosen.
- The finer heads show for the nearest two to four people only, by quality level, and are read in the background. Caps and straw hats are smoother, hair sits under hats, and the portraits of the commanders are new.
- Road stones stand about 3.5 cm high, hide what is behind them and throw small shadows. Setts, cracks, gravel, stony ground, cliffs, bricks and stone walls have depth as well.
- A breaststroke at normal speed, a front crawl while running and gentle treading when still, with splashes, rings and drops on the view. Guns cannot be used in the water.
- Graphics settings have two new rows: Surface depth and Faces up close. The performance test measures the first.
- All 49 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.87 (88) adds nine large missions, a full performance test, new road surfaces, see-through car windows, spinning rotors on the title and a clearer main menu.
- Empty stretches of the map now hold something: a missile silo in the hills, a lost temple and a gold mine in the rainforest, a beach hotel, an oil platform, a prison island, and a cargo ship that never stops sailing.
- Two missions steal a vehicle and bring it home with the army behind it. An armored truck has 2.5 km of mountain road ahead of it and ends in a garage. A smugglers' boat crosses 3.3 km of sea to a boathouse. Followers come first, then a roadblock, then a helicopter. Both vehicles drop mines, and both stay yours.
- There are 38 missions of 21 kinds now, next to the four commanders and the general.
- After going back to the main menu, Resume and New game are both there. New game asks first.
- The rotors turn on the title picture.
- Shoot at a car from the front and the driver brakes hard, startled. Shoot from behind and they speed up and swerve away.
- The performance test flies through every region, the city in a storm and a battle, finds the slow places, measures what each graphics option costs there and suggests settings. The full report can be copied.
- Roads are made of setts, stones, red earth or asphalt, with cracks, patches, holes and sunken edges. The surface really dips, and wheels feel it.
- Cars, trucks and boats have see-through glass with a cabin and a driver behind it. Every tyre reads "Polymorphic Studios".
- Heavy trucks break through a roadblock and throw the cars aside.
- People can step from a boat onto a jetty or climb a ship's ladder.
- `tools/benchmark/check.gd` is new, and the operations check plays all new missions from start to finish.
- All 49 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.86 (87) adds a campaign with four regional commanders and a general, 29 missions, flare guns, car damage, roadside places, old graffiti and a fiction notice.
- The campaign is played in any order. Missions draw a region's commander out of hiding: one point each, two for a caught officer, four needed. With four in custody, General Moreno can be reached.
- There are 13 kinds of mission: checkpoints that stay yours, officers, hideouts, forest hunts, depots, village defence, wildfire rescue, burning the harvest, a roadside ambush, a drug boat, the embassy, the airfield and the Mistfall dam.
- The commanders talk on the radio with their own voices and portraits. Headquarters calls about missions close by. Everything has a sign on the map and the radar, and a mission can be tracked.
- Nine seconds after an alarm a soldier raises a flare pistol. Stop that soldier and no help comes.
- Vehicles show crashes and bullets: broken lamps, cracked and missing glass, bent ends, hanging and lost bumpers, soot and explosions.
- Headlights throw one soft pool of light in place of two hard circles, and cost less to draw.
- Cars and people no longer sink through the road onto the ground below it.
- 81 small places break up the forests and the long roads: thatched yards, food stalls, shrines and huts on the wet side, painted plaster houses, food stands and ranches on the dry side. Groups of trees are in flower, and there are open glades.
- Graffiti is rare and old. It peels, fades and grows mould to suit its wall: stencils, roller slogans, torn posters, painted-over patches and faded shop signs.
- The two roads on the rims of Mistfall Gorge now join the main road and meet at the dam. No other mainland road is cut off.
- Sunbeams in the forest slant and spread from the sun again. A name clash between two shaders had turned them into upright columns.
- A short notice at the start says the story is fiction. Any tap skips it, and Settings shows it as well.
- `tools/operations/check.gd` and `tools/hamlets/check.gd` are new, and the road check covers the new roads.
- All 38 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.85 (86) gives soldiers, villagers and crews real human bodies, rebuilds every helicopter close to a real type with see-through glass, adds the Little Bird, and brings driving buttons.
- Everyone in the world starts from the open MakeHuman body: men and women, different faces, skin tones, builds, hair, clothes and gear. `tools/cast` makes them. One table of movements drives them all in the shader, so a person costs one draw call.
- The scout looks like a Kiowa, the gunship like an Apache, the stealth helicopter like a Comanche and the transport like a Black Hawk, without real markings. Panel lines, rivets, soot, wear, rotor heads, cockpits and weapons are modelled. `tools/aero` makes them, with layers from SubCraft.
- Cockpit glass is see-through. It shows the pilots at work, mirrors the sky at low angles and glints in the sun.
- The enemy flies a scout with a glass nose and a gunship with two glass bubbles. The Warden's is bigger and darker, with armor plates.
- The Little Bird costs 2,500 CR. Choose twin miniguns and 7 small rockets, or four soldiers on the side benches who shoot by themselves while you keep a light gun. Changing is free at base.
- Land and water vehicles have two steering arrows at the bottom left, and GAS, BRAKE and HORN at the bottom right. FIRE replaces HORN where there is a gun. Holding BRAKE drives backward, and both pedals together slide.
- Villagers, drivers and fishers run, speed up or steer away when shots or blasts come near. They calm down after a while.
- Side guns fire from the left and right in turn. The stealth helicopter folds its wheels away in flight.
- Corner shade no longer leaves a fine grid on curved surfaces. Four neighbouring points now share their samples.
- The hangar picks a camera side without trees in front of the helicopter.
- The old helicopter models and their three shaders are gone.
- `tools/cast/check.gd` and `tools/aero/check.gd` are new.
- All 36 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.84 (85) gives the pilot real arms and hands, and four detailed guns instead of one.
- The arms start from the open MakeHuman body. They wear a flight suit, leather gloves and a watch that shows the time on the island. Wrists are as thick as real ones and never bend further than a real arm does.
- Carbine, quiet pistol, shotgun and long rifle, each with its own rounds, sound, recoil, reload and reach. Change with the button above FIRE, LB, the keys 1 to 4, Q or the mouse wheel.
- Hands hold the guns with solved finger poses. They change magazines, push in shells, work the pump and the bolt, and the trigger finger pulls.
- Cloth, leather, steel, polymer and wood were layered with SubCraft. Rain soaks the cloth and the leather, and edges show wear.
- The telescope bends the view at its rim, splits colours there, carries drops in rain and glares toward the sun. Aiming over plain sights softens what is close to the eye and the edges of the view.
- The Light tab has a new row, Scope and focus. The quality level sets it: off on Low, the telescope only on Medium, both on High and Ultra.
- The quiet pistol is heard from 9 m instead of 34 m, which helps missions inside bases.
- A dark band down the left edge of the screen on sloping ground, on the highest corner shade setting, is gone.
- `tools/gear/check.gd` is new and covers the models, the wrists, the hands on the guns, reloads, changing guns, the glass and what each gun does. The walking test now waits for the reload time of each gun.
- All 34 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.83 (84) adds sunbeams, haze, lamp glow, real tree shadows, speed effects, wheel tracks and an edge to the map.
- Sunbeams fan out behind trees, buildings and clouds, and rays fall between the trees of the jungle. They are strongest at sunrise and sunset.
- Every landscape has its own haze, and the sea no longer turns white under a low sun. The picture brightens slowly under trees, and a blast close by dazzles for a moment.
- Street lamps, headlights, pads, guard posts and fires glow at night. Street lamps and headlights light the ground.
- Trees and the things beside roads now cast real shadows with soft edges. Shadows reach 150 m instead of 62 m on High, and further when you fly higher.
- Soft corner shade darkens corners and the places where things touch the ground.
- The view opens up at high speed and the rim of the picture blurs. Reduced motion turns both off.
- Wheels and tank tracks leave ruts in mud, sand and fields. They fill with water in the rain and fade after a few minutes.
- Settings has a new Light tab with nine rows. The quality level sets most of them, and settings from older versions keep their level.
- Past the edge of the map you get ten seconds to turn back. Then one homing missile comes after another until you are inside again. Flares work on them.
- `tools/light/check.gd` is new and covers the light, the shadows, the speed effects and the ruts. `tools/mayday/check.gd` also covers the edge of the map.
- All 33 test suites pass. Nobody has tried this version on a phone yet.

- Version 0.82 (83) adds Mistfall Gorge with its waterfalls and dam, a cathedral in Citadel Core, enemy posters, crocodiles and jaguars.
- The gorge in the western rainforest has cliffs 50 metres high, a lake with a fishing boat at each end, and streams that fall from both rims. You hear the falls from across the lake.
- A dam closes the upper end, with a power house and a switchyard. You can land on its crest and walk on it. Destroy its three transformers for 500 CR, and Ironclad Pass gets no reinforcements and aims its missiles poorly.
- The list of map symbols now has two columns, so that it fits the screen.
- Twelve enemy posters stand beside the mainland's roads, three in each region. The last one is the banner on the cathedral. One rocket brings a poster down for 100 CR.
- Each poster that falls makes the guards of its region see less far and aim worse. With all three down they see 20% less and spread their shots 60% wider.
- The cathedral stands at the north end of Citadel Core's middle street, with two bell towers and a dome.
- Crocodiles lie on the banks of the delta, slide into the water when you come near, and climb back out later. Jaguars watch you from afar and run when you come closer. Some are black. Like all animals here they always get away, and none of them attacks.
- The dam is on the map from the start. Posters appear on it once you have been near them.
- The low golden haze is a little paler, because it looked brown in front of dark cliffs.
- All trees were planted again, so that none stands in the lake or in front of a poster.
- `tools/sway/check.gd` is new and covers the gorge, the dam, the posters and the cathedral. `tools/life/check.gd` also covers the new animals.
- All thirty-two test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.81 (82) adds a quiet dirt bike, a jet ski and a transport helicopter.
- Guards hear the electric bike from 7 metres instead of 24. It leans into bends, rests on its stand and has one seat, so freed prisoners wait for something bigger.
- The jet ski is the fastest thing on the water and turns tightest. It carries three floating mines that arm after a second and sink a patrol boat each. A mooring loads new ones.
- The transport helicopter has an open cabin with two door gunners. They shoot only at enemies who are already alerted, and they cover you when you get out. It burns 30% less fuel and holds two fewer rockets.
- Land the transport anywhere and press VEHICLES to unload the bike or the scout 4x4. Park it beside the helicopter and choose FLY to take it along again.
- The vehicle list fits seven rows, and its camera now picks a side without huts or trees in the way.
- Tracers of the rifle, the vehicle guns and the door guns are short streaks. They used to be lines of 170 metres.
- `tools/carriers/check.gd` is new and covers all three vehicles, the mines, the door gunners and the bay.
- All thirty-one test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.80 (81) gives the radio a voice. Headquarters, your co-pilot, the enemy and the host of Radio Pelican speak 156 lines, recorded with a free computer voice and a radio effect. The words appear on screen too.
- Warnings cut in at once and the order they interrupted comes back. Remarks wait for silence and come once every quarter minute at most.
- Music follows the danger: nothing in calm air, a low pulse near the enemy, drums and guitar in a fight, and brass and fast guitar once help arrives or an alarm rings in a base. It fades over 1.5 to 3 seconds, and warnings halve it.
- The MUSIC button plays Radio Pelican in any vehicle: three songs with the host in between.
- All music is written in code, with no recordings and no paid tools.
- Settings has new rows for music, voices, text size, how much people talk and the enemy radio.
- `tools/radio/check.gd` is new and covers the lines, who may speak, 20 things that set off a line, the music and the station.
- All thirty test suites pass on desktop. The sound was checked by measurement and by speech recognition, not by ear. Nobody has tried this on a phone yet.

- Version 0.79 (80) adds jobs inside nine small walled bases: three sabotage jobs, three thefts and three rescues. You walk or drive in, do the job and get out again.
- Headquarters calls each job in over the radio with a short written message. A teal sign shows it on the radar and the map. Voices follow in the next version.
- Guards walk rounds, look ahead and hear running, engines, shots and blasts. Arcs on the screen show who is looking. You can knock a guard out from behind.
- Being seen raises the alarm but never ends the job. Three more soldiers come down the road, twice at most, until you cut the power. Staying unseen adds 300 CR to the 600 CR.
- Blown up generators leave Heron Delta, Mistfall Gorge or Cloudspire Peak without reinforcements and with poor missile aim. Plans and prisoners mark hidden finds.
- Freed prisoners follow you and climb into the helicopter or any vehicle. They cannot be hurt.
- Rockets can bring down the fence panels. The ground inside the bases and the tracks to them are worn bare, and the trees around them were planted again.
- `tools/missions/check.gd` is new and covers all of this.
- All twenty-nine test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.78 (79) makes every land and sea vehicle in the world drivable. Walk up to one and press GET IN.
- 67 parked pickups, farm trucks and freight trucks and 25 moored fishing boats are there to take. Stopped drivers and fishers lend theirs too. Parked ones return home after you leave the area.
- Gunfire makes enemy crews run. Their gun trucks, army trucks, fuel tankers, tanks and boats stay behind, damaged but usable. Rockets still wreck them.
- Each kind drives differently. Tanks turn on the spot, fire a cannon that reloads slowly and flatten cars. Heavy trucks push lighter ones aside. Unarmed vehicles have a horn in place of a gun.
- Vehicles you leave stay where they are. They block the way, take damage, burn out and can be used again. The twelve nearest are kept.
- The pad menu parks a found vehicle beside the pad while you choose, and gives it back if you cancel.
- Bumpers now stop at the true ends of enemy trucks and tanks. Long ones could be driven into before.
- The frigate, a boss ship, is the one vessel you cannot take. Aircraft are not included.
- `tools/rides/check.gd` is new and covers all of this.
- After the release, 95 files of the earlier plants were deleted with the owner's approval. Commit `ea862bd` still has them.
- All twenty-eight test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.77 (78) lets buildings and trees take damage. Rockets blow holes you can see the room through, break windows, leave soot and start fires. Bullets leave pits.
- Sheds, barns, silos, huts and small houses come down after enough hits and leave a heap of rubble. Large blocks are gutted but stay up. People run out before a house falls.
- Rockets knock trees over and can set them alight. A burning tree loses its leaves, blackens, falls and can light the grass. Long gunfire cuts a trunk through.
- In dry country a fire sometimes gets away and runs before the wind for a hundred metres or more. Roads, water, green land, rain and burnt ground stop it.
- Free shots from the helicopter, vehicles and the rifle now end at the first wall, trunk, crown or rock. Shots at a locked target are unchanged.
- Damage lasts until the game is closed. It is not written to the save.
- `tools/demolition/check.gd` is new and covers all of this.
- All twenty-seven test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.76 (77) rebuilds every building, landmark and enemy base in detail. Houses, shops, flats, offices and halls have balconies, shutters, awnings, stairs, tanks and coolers.
- Enemy gun pits, launchers, bunkers, towers, masts, depots, hangars, helicopters, planes, patrol boats and the frigate are new, and so are the three kinds of wreck. Guns fire from the same places as before.
- Paint peels, iron rusts, plaster falls off to the brick and concrete cracks. The wear sheet is layered in SubCraft. Each building, base and vehicle shows a different part of it and a different age.
- All windows still show rooms that shift as you fly past.
- Solid shapes follow the real outline of each building, so you can land on any roof.
- `tools/walls/check.gd` is new: no face points inward, hits match what is drawn, roofs are where the pilot is told they are, and the wear sheet has no seams.
- All twenty-six test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.75 (76) fixes flights that ended without a reason. Near the starting islands and the Heron Coast, the tank used to last only 63 to 74 seconds at full speed. Then the screen said "Aircraft lost" and nothing else.
- Fuel use is now the same everywhere. A full tank lasts about 7 minutes at full speed and 16 in a hover.
- `mayday.gd` warns at 30, 15 and 6 percent fuel, and at 40 and 20 percent hull. Each warning names the closest open pad with its distance and direction. The last one counts down the seconds.
- An empty tank stops the engine. The helicopter spins down, crashes and explodes, and leaves a burning wreck. An aircraft that is shot down falls the same way.
- The lost screen always names the cause. Bumps say what was hit and how much hull is left. The edge of the map asks the pilot to turn back.
- In 42 test flights of 45 seconds at full speed over the whole map, none ended or lost any hull.
- All twenty-five test suites pass on desktop. Nobody has tried this on a phone yet.

- Version 0.74 (75) rebuilds all plants and the ground, with seven landscapes that look clearly different.
- 466,596 trees and boulders are planted once by `tools/flora/plant.gd` and stored in `flora/grove.dat`. The models come from free Poly Haven scans. Rainforest has up to several hundred trees in each 120 m block, and a check makes sure no forest has holes.
- Trees no longer change model as you move. Leaf cards fold together with distance, then the tree fades into a picture of itself taken from 16 sides and 3 heights.
- The ground has its own grass, soil and rock in each landscape. Farmland has ploughed fields and crops in rows. The whole island stays in view to 5.8 km.
- `arrivals.gd` shows the name of a landscape when you enter it.
- Over thick forest the helicopter skims the treetops, and leaves between the camera and the player fade out.
- The settings have a new Trees and plants choice. The performance test now tries all four quality levels and sets the best one for the phone.
- The game starts about 1.4 seconds faster on the test computer, because the heights of the starting islands are stored in `land/shelf.f32`.
- The earlier plant files stay in the project but are left out of the app.
- All twenty-four test suites pass on desktop. Nobody has tried the new forests on a phone yet.

- Version 0.73 (74) brings the islands to life with animals, people, traffic and sound.
- `creatures.gd` shapes thirteen kinds of animal in code: gulls, parrots, egrets, black kites, bats, goats, cows, deer, monkeys, dolphins, turtles, fish and crabs. `flock.gdshader` beats wings and tails for whole flocks in one draw call. `beast.gdshader` walks, gallops and grazes.
- `wildlife.gd` picks the animals from the plants that grow on each patch of land, so egrets keep to the delta and goats to dry ground. Bats replace parrots and kites at night.
- Animals always get away. They flee shots, blasts, the rotor, vehicles and running feet. Nothing can hit them.
- `townsfolk.gd` puts up to twelve villagers in each town. They stroll by the road, stop to rest, wave at a calm helicopter and run indoors from a fight. Farm hands return once their land is free. People fish from beaches and from small boats.
- Up to seven civilian cars and trucks drive the paved roads near you. They keep to their lane, take turns at crossroads, and stop and sound the horn for somebody in the road. They are solid.
- `ambience.gd` mixes surf, wind, birdsong, crickets and frogs by place, hour and weather. It falls silent for storms and fights. `tools/life/voices.py` makes all 22 recordings from scratch. The settings have a Nature and people volume.
- Lower quality levels show fewer animals, people and cars.
- Fixed a rare crash at the start, present since build 73. Models were shaped on every core at once, and Godot can crash when two threads run a line of script for the first time together. `foundry.gd` now loads ready-made models from `models/`, written by `tools/models/bake.gd`.
- The start takes 6.5 seconds on the build machine, 5.5 of them for terrain. That is part of the terrain work.
- All twenty-four test suites pass on desktop. Nobody has listened to the new sounds on a phone yet.

- Version 0.72 (73) replaces the boxy soldiers, parked vehicles and small items, from the phone feedback.
- `forge.gd` is the shared modelling kit: soft-edged boxes, round tubes, and skins stretched over curved sections, each with lighter versions for distance. `paintwork.gdshaderinc` gives them worn paint, cloth, glass and bare metal.
- `people.gd` sculpts every person: ten kinds of soldier, the tower guard, your gunner and boat driver, the Mistfall crew and the survivors. `people.gdshader` bends them, so they walk, raise a weapon at you, fall over and get up again. Shots leave the end of the raised weapon.
- `motor_pool.gd` builds pickups, freight trucks, gun trucks, army trucks, tankers and tanks. In `machine.gdshader` wheels roll and steer, tracks run and only the barrel of a tank lifts.
- `parking.gd` leaves 67 vehicles beside roads, in town streets and on farms. There were three. Each stands level, is solid, and keeps clear of roads, trees and buildings.
- `stores.gd` holds crates, supply cases, drums, sacks, hay bales, rafts, flight recorders and missiles.
- All models are shaped at the start on every processor core, in 0.2 seconds on the build machine.
- All twenty-three test suites pass on desktop. The new model check covers size, moving parts, steps, falls, wheels, parked spots and faces that point the wrong way.

- Version 0.71 (72) adds sandy beaches, from the phone feedback. Before, every shore was a brown rocky bank.
- `beaches.gd` lists 16 bays: 13 on the mainland, two on the farm coast and one on the home island. Each is a smooth profile from the shallows over dry sand to low dunes, blended into the rocky coast at both ends.
- Mainland bays replace the 20 m terrain squares with a 5 m patch. `height_at`, collision and the mesh read the same numbers. The detailed islands are reshaped in their own grid.
- The ground shader takes the share of sand from the vertex colors, so sand can climb the dunes. Trees and grass keep off it, palms stand behind it, and rocks and driftwood lie along it.
- Lines of surf roll up the shallow water and run out on the sand. They grow with the weather, like the waves.
- The world map shows the beaches.
- All twenty-two test suites pass on desktop. The new beach check covers slopes, joins, collision, trees, moorings, patrol lanes, pads and roads.

- Version 0.70 (71) rebuilds every road junction, from the phone feedback.
- Before, roads simply lay across each other. Up to six met in one town centre, side roads ran beside the road they joined, and five helipads had a road over them.
- `tools/roads/plan.py` now cleans up the baked paths. Each of the 16 towns has one four-way crossing and every long road arrives along a street. Side roads meet the main road close to square, and never run beside it. Roads pass the helipads and short drives lead to them.
- `road_junctions.gd` finds where roads meet, stops each road short and fills the middle with one level piece. Corners are rounded and carry the edge line on. Towns have zebra crossings, side roads have stop lines, and the main road keeps its centre line. Streets that lead nowhere end in a rounded kerb and a sign.
- Two depot sheds at the freight pass stood on the road and have moved.
- Vehicles and boots now rest on the road surface everywhere. Before, they sank about 30 cm into most of it, and only raised stretches counted as ROAD.
- Convoys cut the corner in towns instead of turning on the spot. The world map draws the finished curves.
- All twenty-one test suites pass on desktop. The road check now walks every junction: spacing, angles, level joins, no overlaps and no buildings on the road. The valley flight test works again after the change of flight speed.

- Version 0.69 (70) answers the first phone feedback: calmer flying, a proper icon and a sea that follows the weather.
- `flight_motion.gd` eases speed instead of stepping it. Top speed is 42 m/s instead of 64, full speed takes 3.3 s instead of 2, and turning starts and ends softly at 1.7 rad/s instead of 2.2. Turning to a target while firing tops out at 5.5 rad/s instead of 9. The aircraft leans with its acceleration.
- The touch sticks had 88 pixels of travel, about a centimetre on a phone. They now have 112, with a soft centre. Weapon buttons win where they sit close to the turning stick.
- New Flight speed setting, 60% to 150%. At 150% the top speed is close to the old one.
- Balanced for the lower speed: fuel per kilometre, wreck speed, enemy lead, homing rockets, the Heron Run limit (22 s) and the Shark mouth goal (14 s).
- `tools/icon/make.py` cuts the artwork from its white surround and carries the cardboard frame out to the edge of every launcher shape.
- `swell.gd` and `tide.gdshader` share one set of waves. Six kinds of weather set their strength, from 6 cm in fog to about a metre in a storm, with rollers, white caps and heavier surf. Boats, the launch, enemy ships, buoys and swimmers ride them.
- All twenty-one test suites pass on desktop. New checks cover smooth handling, waves in each kind of weather and sailing through a storm. The feel on a real phone still needs the pilot's verdict.

- Version 0.68 (69) adds a full settings menu and three save slots.
- `flight_settings.gd` holds 34 options in one table, in five tabs: gameplay, graphics, audio, controls and display. Each row is a set of choices or a slider, with an explanation beside it. Older settings files carry over.
- New options: difficulty, aim assist, auto-fire, camera follow, time of day, four quality levels, frame rate limit, smooth edges, shadows, water reflections, grass, smoke, separate sliders for weather and warnings, look speed, a floating left stick, vibration, opacity, radar, marker colors, damage flash and reduced motion. The defaults play exactly like 0.67.
- The marker colors were picked by simulating three kinds of color blindness. The standard gold and red, and the pink and blue, were close to identical for some players.
- `saves.gd` keeps the automatic save and three slots in the same file format. It asks before it replaces anything, writes to a spare file first, and rebuilds the world from the file after a load.
- `haptics.gd` shakes the phone or the controller for hits, crashes, landings, rockets and the guns.
- The title shows CONTINUE once there is a game to go on with. The pause screen gained SAVE GAME and MAIN MENU. The Android back button now closes a screen or pauses instead of quitting. The grove test moved into the GRAPHICS tab as PERFORMANCE TEST.
- Not done from the design document: changing the button layout, text size and subtitles.
- All twenty-one test suites pass on desktop. `tools/settings/check.gd` is new, and `test_controls.gd` works again. Vibration, the back button and the speed of each quality level are untested on a real phone.

- Version 0.67 (68) adds an armed patrol boat at pads beside water, the fourth vehicle in the VEHICLES menu. It costs 1,800 CR.
- `boat_kit.gd` builds the model in code: an inflatable hull with grab lines, a wheel stand, two outboard motors and a gunner with twin guns at the bow. It has 8,638 triangles.
- `boat.gd` holds the sailing: the same waves as the water shader, planing, banking, shores, low bridges, bobbing at rest, sinking, spray, a foam trail, buoys and the display. One step takes about 0.1 ms on this desktop. `rover.gd` still holds the gun, cameras, bumps and damage for all four vehicles.
- Twelve pads have a mooring, at most 110 m away. `tools/boats/docks.gd` picks them, and checks that each one has deep water, a clear run out and a way to the open sea.
- Measured top speed is 86 km/h, and a hard stop takes 24 m. In 1,700 m of random sailing the boat never touched land or went through a wall. In the test, the twin guns sank a two-boat patrol in 20 seconds.
- The crew can step onto a beach, swim, climb back in, or be winched up by the helicopter. A lost boat sinks and a new one waits at the next mooring. Crates that float at sea can be lifted aboard.
- The world map shows moorings once it is zoomed in, and the symbol key lists them.
- Land vehicles now lean out of a bend. In 0.66 they leaned into it.
- All nineteen test suites pass on desktop. `tools/boats/check.gd` is new. Touch steering, sound balance and speed are untested on a real phone.

- Version 0.66 (67) adds three land vehicles that swap with the helicopter at any open service pad.
- `rover_kit.gd` builds the models in code. Their shapes start from the three large off-roaders in Paper Rally, folded smaller and given military parts: a bull bar, roof gun and spare fuel on the scout, armor plates, a ram and a turret on the patrol wagon, and long springs, a roll cage and a bed gun on the supply truck. Each has 10,000 to 12,500 triangles.
- `rover.gd` holds the driving: four wheel heights, grip, sliding, hills, hops, landings, wading, bumps, ramming, the gun, three cameras, headlights, tyre tracks, dust, engine sound and the display. One step takes about 0.6 ms on this desktop.
- `garage.gd` is the menu at the pads. It finds a clear, level parking spot beside all 16 pads and shows the real vehicle there before you choose or buy. It opens within 20 ms.
- Measured off-road top speeds are 86, 65 and 112 km/h. In random driving over 1,800 m no vehicle went through a wall or under the ground.
- A simple test driver that circles in the open made 27 raids of up to 75 seconds, one per vehicle at nine sites. It cleared four sites at ranks 4 to 6, lost ten vehicles and sank two. At ranks 11 to 15 it took out at most four targets. The helicopter test pilot clears ranks 4, 8 and 10 in 28 to 57 seconds, so the air is still the faster way in.
- Grass now fades around the player. Before, it thinned out once a pilot on foot walked 44 m from the helicopter. It also lies flat under a vehicle and in its track.
- Collected supply caches no longer leave an invisible box behind, and the world map shows a parked helicopter and vehicle.
- All eighteen test suites pass on desktop. `tools/garage/check.gd` is new, and `tools/garage/raid.gd` measures fights by vehicle. Touch driving, sound balance and speed are untested on a real phone.

- Version 0.65 (66) lets the pilot get out and walk in first person with a rifle.
- `walker.gd` holds the pilot: getting in and out, walking, running, jumping, swimming, falling, the rifle, health, touch controls and the on-foot display. Everything that looks for the player now reads `g.player`, which is the helicopter or the pilot.
- Solid scenery, trunks, vehicles and the parked helicopter block the pilot. `solids.gd` gained straight-line tests, so the same shapes stop rounds and hide the pilot from enemy troops.
- The rifle is hitscan: two rounds for a rifleman, 24 for a gun truck, 150 for a tank. Enemy rounds hurt the pilot about twice as much as the hull. Missile launchers cannot lock on to a person.
- A plain simulated fighter that walks straight in went down 3 times in 18 tries of 100 seconds, and took out few targets before the rifle was strengthened. Sites are still meant to be cleared from the air.
- If the helicopter is more than 25 m away and no enemy is firing, it can be called over to flat ground nearby.
- All seventeen test suites pass on desktop. `tools/walker/check.gd` is new, and `tools/walker/assault.gd` measures fights on foot. Touch aiming is untested on a real phone.

- Version 0.64 (65) makes the helicopter collide with the world and lets it land.
- `solids.gd` turns 1,991 static pieces of scenery into boxes and tubes in an 8 m grid: buildings, walls, silos, masts, parked vehicles, rails and bridge piers. It answers two questions: which way is out, and how high is the top here. Walking in first person will use it too.
- `impacts.gd` handles bumps, falling trees, landing and take-off. Damage grows with closing speed: 1 or 2 hull for a touch, about 9 at 12 m/s, about 22 at 20 m/s, and a wreck above 42 m/s. Reactive plates do not absorb crashes. Thin trees snap. Crowns only rustle.
- The terrain follower now also rises over trunks, masts and low roofs near the path once you move faster than 3 m/s. Full-speed runs through the coast woods lose no hull.
- Hold altitude down at a hover to land on any flat ground, road, pad or roof. Water, steep ground, close trees and sling loads are refused with a reason. The rotor slows, the fuselage follows the slope, and fuel use stops.
- The test pilot, which does not avoid scenery, lost 892 hull over 16 fights at six sites, against 900 in build 64. About 140 of that came from hitting scenery, all in the highlands.
- All sixteen test suites pass on desktop. `tools/impacts/check.gd` is new. Collisions take 0.1 ms a step in the city on this desktop. Android play is untested.

- Version 0.63 (64) adds rocket teams that lock on when you fly high near a held site, as in Far Cry.
- `skywatch.gd` needs two things before a lock: at least 9 m of height added by the player, and 18 m above the ground or rooftops. Height added by the terrain follower never counts, so flying low over hills is always safe.
- The warning lasts 3.4 seconds in clear daylight and longer at night, in bad weather or in the stealth helicopter. One rocket flies at a time. It turns well up high and poorly once you are low. An ignored rocket costs 22 hull.
- The lock shows a closing ring, a progress bar, a red altitude reading and an arrow on the radar. The map card of a held site mentions the 18 m limit. The first lock explains the rule once per session.
- All fifteen test suites pass on desktop. `tools/skywatch/check.gd` is new and covers the height rules, smoke, jamming, flares, leaving, timing and all 12 held sites. Android play is untested.

- Version 0.62 (63) puts rooms behind the windows of every town and city building.
- The method follows PolyForm: the shader follows the eye through the glass to a wall, floor or ceiling of the room and looks up that point in a picture of the room. Two windows share each room. No geometry is added.
- The 16 rooms are original. `tools/rooms/render.gd` builds and draws offices, a meeting room, an operations room, a radio room, servers, bunks, an armory, a store, a lounge, a bedroom, a kitchen, a canteen, a workshop, a clinic and a hallway. PolyForm's own pictures were not used because they contain furniture models that need a credit in the app.
- Windows are set back into the wall, with frames, sills, blinds and some street doors. Buildings have single windows, wide bands or tall glass. Glass reflects the sky and ripples a little. Floors now count up from the street.
- At night about half the rooms are lit. Dark rooms show only screens and lamps. Distant buildings keep a soft glow.
- Drawing time matches the old flat windows on the desktop software renderer, in three city views. All fourteen test suites pass on desktop. Android speed is unmeasured.

- Version 0.61 (62) adds a 24-minute day and night, moving clouds and changing weather.
- `heavens.gd` blends 14 sets of light across the day. The original fixed afternoon is one of them, at 16:47, so that view is unchanged. New games start at 09:00 in fair weather.
- The sky now has lit drifting clouds, cloud banks on the horizon, a sun, a moon and stars. Cloud shadows on the ground follow the same cover. Water, mist, smoke, rain and rotors all follow the hour.
- There are six kinds of weather. Rain, lightning and thunder now cover the whole island at times. Fog comes only between 02:00 and 08:00. The squall near Port Sovereign still moves on its own.
- Guards see 60% as far at night, and less in rain or fog. Garrisons use up to two searchlights each after dark, which raise the alarm. Storm wind moves the helicopter by up to 1.7 m/s.
- City windows light up, pads and posts get lamps, and the landing light reaches further after dark. Saves move to version 12 and keep the hour and weather. Older saves start a fair morning.
- All thirteen test suites pass on desktop. `tools/sky/check.gd` is new and covers the day, weather, wind, guards, searchlights, lamps and saves. Android speed is unmeasured.

- Version 0.60 (61) makes the grass thicker and more varied, and makes rocket explosions and fire stronger. It is the first of nine builds from the latest request.
- `flora/meadow.gd` now fills 49 cells with three detail levels. Each of the seven regions has its own clump shape, colors and height, with flowers, ferns, broad leaves, reeds, crop stalks or seed heads. A view holds 5,000 to 15,000 clumps, up from 500 to 4,700.
- A rocket blast now reaches 3.6 m, up from 2.6 m, with full damage near the middle and a third of it at the rim. Direct hits also damage neighbors. Nearby troops are thrown down, and a close blast hurts and pushes the helicopter.
- `blaze.gd` runs ground fires and second explosions. Fire creeps through dry grass with the wind, stops at roads, roofs and wet ground, burns troops and fuel, and damages a helicopter hovering low over it. At most 20 fires burn at once.
- Blasts knock over trees, which stay down for the session, and leave burnt patches in the grass.
- A scripted pilot flew 35 matched fights across 12 sites before and after. Average time went from 59 to 58 seconds and average hull lost from 66 to 61, so the difficulty is about the same.
- All twelve test suites pass on desktop. `tools/blaze/check.gd` is new and covers grass, blasts, fire and falling trees. Android speed with the thicker grass is unmeasured.

- Version 0.59 (60) adds side jobs across the island: six supply convoys on the roads, four boat patrols, five guarded smuggler crates, and a flight recorder at every site. They pay 10,750 credits in all. Each pays once.
- `sidework.gd` lists every job, route and last log. `raids.gd` moves each convoy as a single point while it is far away and turns it into a small garrison within 170 m, so `hostiles.gd` drives, aims and damages it like any other. `salvage.gd` places the wrecks and crates and runs the pickups.
- A stopped convoy marks the closest undiscovered find on the map. Replacements leave after five minutes, without pay, until the site that sends them is free.
- The world map shows convoys as red arrows that point the way they travel. A waypoint set on one follows it. A new row of filters keeps missions, threats, safe zones or collectibles.
- Recovering all 15 recorders earns the Rescue orange paint. Every hangar item now costs 75,000 credits, against 75,250 from the main campaign without side jobs. Saves move to version 11, and older saves load with no side jobs done.
- All eleven test suites pass on desktop. `tools/raids/check.gd` is new and covers routes, combat, pay, pickups, the map and saves. Android timing and touch play are unmeasured.

- Version 0.58 (59) adds two helicopters to fly: a heavy gunship for 4,000 credits, and a stealth helicopter for 5,000 credits and a blueprint. The hangar opens on a new Aircraft page with a live preview and bars that compare each one with the aircraft in use.
- `armory.gd` holds how each one flies in `FRAMES`: top speed, thrust, turn rate, damage taken, gun and rocket strength, rocket load, size, and how far guards and radar weapons reach it. The scout keeps its old numbers. `airframe.gd` holds the models, paint, weapon mounts and moving parts.
- The heavy gunship has tandem cockpits, a radar dome over the rotor, rocket pods and missile racks. The stealth helicopter has flat facets, a shrouded tail fan, five blades and bay doors that swing out to fire. Each is built from code when first shown. In the hangar the scene took 389 draws with the scout, 263 with the gunship and 265 with the stealth helicopter.
- `tools/hostiles/pilot.gd` flew nine clears at Silt Basin, Ironclad Pass and Port Sovereign with each. The scout took 708 seconds and 825 hull damage, the gunship 491 and 550, and the stealth helicopter 735 and 603. The pilot always flies straight in, so it does not show the value of a quiet approach.
- Every item now costs 74,400 credits and six blueprints, against 75,250 and six from a full campaign. Saves from earlier builds start in the scout.
- All ten test suites pass on desktop, with new checks for handling, previews, sight range, missile tracking, size and saves. Android timing and touch play are unmeasured.

- Version 0.57 (58) adds four paint jobs: desert tan, jungle digital, city gray and a shark mouth. The hangar shows each one on the live aircraft as soon as it is selected, and the aircraft returns to its fitted color when the page closes.
- `livery.gdshaderinc` holds the patterns. `hull.gdshader` uses them on the fuselage and the new `panel.gdshader` on wings, fins and cowlings. Factory green keeps its scanned metal and its old shader path, so its look is unchanged. `airframe.gd` swaps the materials.
- Each color costs 400 or 600 credits, or comes free for a feat: freeing a territory, or finishing Heron Run in under 12 seconds. Feats are derived from the liberated sites and the best time, so a save cannot claim one that did not happen.
- Camouflage that matches the territory cuts the range garrisons spot the aircraft from by 15%. It has no effect once the alarm sounds. The shark mouth is for looks only.
- Every item now costs 65,400 credits and five blueprints. All ten test suites pass on desktop. The patterns are procedural and run only on aircraft pixels. Android timing and touch play are unmeasured.

- Version 0.56 (57) adds protection to the loadout: reactive armor and a defense slot with flares, a smoke screen or a radar jammer. `defenses.gd` runs them, and missiles and garrisons ask it what they can still see. The first level of each needs a blueprint.
- A fitted defense adds a third touch button left of GUN and RKT. X or the left trigger does the same on a controller, and F on a keyboard. The ring shows what is left of the effect, then the wait. Pads and camps reload it.
- Flares draw every guided missile within 60 m away from the aircraft and spoil gunners' aim for 2.6 seconds. Smoke blocks all aim at an aircraft inside a 7.5 m cloud. The jammer stops anti-air guns, launchers, aircraft and radio calls within 60 m. Starter island guns obey smoke and the jammer too.
- Reactive plates absorb hits of 9 or more damage whole: missiles, tank shells, mortar shells and fuel blasts. Two to four plates show above the hull bar. Composite armor now also reduces damage from fuel blasts, which ignored it before.
- Muzzle flashes, sparks, debris, missile trails and impact smoke were not drawn beyond about 72 m from the starting pad unless it was in view, because their batch had a fixed culling box. The box now covers the whole world, and the hostiles suite checks it.
- `tools/hostiles/pilot.gd` flew nine clears at Silt Basin, Ironclad Pass and Port Sovereign with each defense. Hull damage fell from 825 in all to 693 with flares, 633 with smoke and 570 with the jammer at level 1, and to 363 with composite armor and flares at level 3. Two runs at each site cost 497 without armor, 373 with composite and 395 with reactive at level 1.
- Every level of every part now costs 63,600 credits and five blueprints, against 75,250 and six from a full campaign. All ten test suites pass on desktop. Android timing, touch play and sound balance are unmeasured.

- Version 0.55 (56) turns the hangar into a loadout: one kind of ammo, two extras and one armor part. Parts are bought once and swapped free of charge at HQ. Each has three levels, cheap first and dearer after. `armory.gd` lists every part with its prices, levels and effects, and `hangar.gd` draws the screen beside the live helicopter.
- Armor-piercing, incendiary and EMP rounds each suit one group of targets, and every enemy belongs to exactly one group. Incendiary rounds set soft targets alight and flames jump to others within about 2.5 m. EMP rounds stall a machine after two to four hits, silence a radio and blind a radar while it lasts, then leave a gap before the next stall. The map card names the rounds that suit a held site it has details for.
- The splash extender widens rocket blasts from 2.6 m to as much as 4.4 m. Rocket racks raise the load from 8 to as many as 14, including refills, retries and supply crates. Fast cooling and High Ground can now work together, so their bonuses and the ammo bonus add up instead of multiplying, and the three commanders take half of any bonus.
- Saves move to version 10 with `modules` levels and a `loadout`. Build 55 saves keep both cannon perks and the composite armor at level 1, all fitted. Unknown parts, impossible levels, overfilled slots and unaffordable purchases are refused before anything loads.
- `tools/hostiles/pilot.gd` takes a loadout. Two runs at each of four sites took 525 seconds in all with standard rounds, 465 with armor piercing, 483 with incendiary and 467 with EMP, each at level 1. Armor piercing, fast cooling, racks and composite armor at level 3 took 258 seconds, for about a quarter of the hull damage standard rounds cost.
- Every level of every part costs 37,200 credits and one blueprint. A full campaign pays 75,250 credits and six blueprints, which leaves room for defenses, paint and new aircraft.
- All ten test suites pass on desktop. The hangar, blueprint and hostiles suites now use loadouts. Android timing and touch play are unmeasured.

- Version 0.54 (55) replaces the world, regional and district charts with one full-screen map that zooms from the whole island to a city street. `atlas.gd` holds the map, and about 500 lines of chart code left `flight.gd`.
- `atlas.gdshader` colours the zone each site controls: red for held, green for freed and grey for not found. Territory borders are solid and site borders dashed. A tapped spot uses the same rule in script. Both agreed at all 19,833 land points sampled away from border lines in three rendered views.
- The site card gives the reward, boss, enemy types, distance, direction and fuel. The fuel estimate assumes a straight flight. `tools/atlas/check.gd` compares it with the game's fuel rule on six routes at full speed and a third of it.
- Next goal follows the flight display, then the lowest-ranked site still held. The place list and symbol key open as panels. Pinch zoom is new. The controller's Y button now selects the next goal, and R3 centers on the helicopter in every view.
- The 3D view stops drawing behind the map. Matched views on software Vulkan at 1280 × 720 measured 112 draws for the whole island, 156 for the south and 85 for the city, against 347 in flight. Drawing the symbols took 0.8–1.0 ms of script time on desktop, or 2.1 ms with the place list open. They redraw 20 times a second when nothing moves.
- All ten test suites pass on desktop, including the new map suite. `test.gd` and the hangar, blueprint and hostiles suites now use the one-map controls. Android timing and touch play are unmeasured. The map filter chips in world design section 13 are not built.

- Version 0.53 (54) garrisons the Urban Stronghold, Port Sovereign and Citadel Core, so all twelve mainland sites are now held. Liberation pays 2,800 and 3,000 credits and one blueprint each. Heavy tanks pay 450, deck guns and flak mounts 200, the Warden 1,000 and the frigate 1,200.
- The frigate sails a closed ring off the port. `strongholds.gd` mounts its four guns as separate posts, and `hostiles.gd` ignores hits on the hull until all four are gone. Destroyed guns stay destroyed after a retry. The port perimeter is centered between the pad and the harbor.
- Citadel Core has crews and launchers on its roofs, patrols on the numbered streets in `citadel_streets.gd`, and the Warden, a gunship with three weapons that climbs over buildings. Strike jets launch from the hangar at both sites and follow the marked attack line.
- Buildings and hills stop guided missiles. Attack aircraft lines are drawn at flight height in Chase and Nose, where the ground line could fall off the screen. An arrow beside every marked attack points to the shortest way out.
- City pads now open when the garrison falls, not when the survey is logged. A pilot who had already logged either site must clear it to use its pad again. Both sites have a field camp. The contracts and their rewards are unchanged.
- `tools/hostiles/pilot.gd` measured the hull a clear costs. At full speed, three runs per site cost 66–150% at Port Sovereign and 64–136% at Citadel Core, in 107–177 seconds. Slow, wide circles cost 248–260% and 242–322%.
- Matched views on software Vulkan at 1280 × 720 measured 259 → 265 draws at the port and 222 → 246 in the city from Tactical. From Chase they measured 224 → 229 and 415 → 462. Eight seconds into a fight, Chase reached 328 and 553, the highest of any site. The worst site averaged 0.47 ms of script time per tick on desktop. All nine test suites pass on desktop. Android timing and touch play are unmeasured.

- Version 0.52 (53) extends the garrisons to the Eastern Highlands: Mistfall Gorge, Ironclad Pass and Cloudspire Peak. Ten of the twelve mainland sites are now held. Liberation pays 2,400, 2,500 and 2,600 credits. Bunkers, missile launchers and radars pay 250, tanks 350, gunships 400 and the Juggernaut 800.
- Highland pads now open when the garrison falls, not when the contract is logged. A pilot who had already logged a highland survey must clear that site to use its pad again. The contracts and their rewards are unchanged.
- Each highland site has a field camp at least 30 m outside its perimeter for repair, fuel, rockets and retries. `hostiles.gd` settles the camps and `world_zones.gd` numbers them from 100 as service pads. A teal radar arrow points to the nearest pad or camp below 45 hull or 22 fuel.
- Radar guides missile launchers, and homing falls to 38% once every radar at the site is down. Bunkers cannot fire behind them. Spotters mark a fixed circle for 1.7 seconds before shells land. Gunships alternate cannon and rockets. Berserkers run beneath the aircraft. Clearing Ironclad Pass pays one blueprint for its commander, derived from the liberated sites in the save.
- `tools/hostiles/pilot.gd` measured the hull a clear costs. At full speed, two or three runs per site cost 73–74% at Mistfall Gorge, 126–142% at Ironclad Pass and 100–140% at Cloudspire Peak. Slow, wide circles cost 148–208%, 250–408% and 288–368%, so expect two to four trips to the camp.
- Rockets no longer raise an orientation error on very short steps far from the map origin.
- Matched views on software Vulkan at 1280 × 720 measured 196 → 230, 167 → 181 and 146 → 164 draws, with 2–4% more primitives. The worst site averaged 0.42 ms of script time per tick on desktop. All nine test suites pass on desktop. `test.gd` now expects highland pads to need liberation. Android timing and touch play are unmeasured.

- Version 0.51 (52) extends the garrisons to the Central Wetlands: Heron Delta, Silt Basin and Sunken Lock. Seven of the twelve mainland sites are now held. Liberation pays 2,000, 2,100 and 2,200 credits. Patrol boats and scout helicopters pay 300 and hangars 250.
- Patrol boats follow the generated tidal channel or a route of open water. `boat_track` rejects any route whose lanes are too shallow or pass under a road deck. Scout helicopters circle the site, then orbit the aircraft during an alarm and climb over terrain and roofs. The second radio wave can add one.
- Seaplanes launch from a hangar during an alarm, up to three sorties. Each run marks a fixed red line for 1.35 seconds, then rakes it. The test checks that leaving the line costs no hull and staying does, and that destroying the hangar stops the sorties.
- The loss screen names what shot the aircraft down. Calm garrisons more than 50 m beyond their perimeter update ten times a second, and patrols use stored distances. The worst site fell from 1.05 to 0.44 ms of script time per tick on desktop.
- `tools/hostiles/pilot.gd` cleared each site three times in both styles. At full speed a clear cost 18–58% hull at Heron Delta, 51–52% at Silt Basin and 26–88% at Sunken Lock. Slow, wide circles cost 66–120%, 114–202% and 174–180%.
- Matched views on software Vulkan at 1280 × 720 measured 378 → 421, 312 → 350 and 333 → 376 draws, with about 2% more primitives. All nine test suites pass on desktop. Android timing and touch play are unmeasured.

- Version 0.50 (51) starts sections 5 and 6 of the world design. Garrisons hold the four Western Agricultural sites once the starter rescue is complete. Each has marked targets (AA guns, checkpoints, watchtowers, radio masts, fuel depots, gun trucks, convoys) and troops (riflemen, skirmishers, rocket troops, heavy gunners, incendiaries, medics, radio operators). Destroying every target liberates the site and opens its forward pad for repair, fuel, rockets and travel through HQ.
- `strongholds.gd` holds the posts, bounties and rewards. `hostiles.gd` settles each post on dry, level ground clear of roads, buildings and caches, then runs detection, fire, homing rockets, alarms, reinforcements, medics, chain explosions and crates. `hostile_kit.gd` builds the models in code as single vertex-coloured meshes. Garrisons load within 125 m of their perimeter and unload at 185 m.
- Terrain and rooftops block detection and aimed fire. An alarm lets a radio mast or operator call up to two waves. Wrecked trucks drop 35% fuel and four rockets. Section 11 sets the bounties: checkpoints and towers 150 credits, AA, masts and depots 250, convoys 300, and 1,500–1,800 for each site. Troops and reinforcements pay nothing.
- Save v9 adds the liberated sites and reads v1–8. Destroyed targets persist one by one. After a loss the flight continues from the nearest open pad without reloading the scene.
- Run `godot --headless --fixed-fps 60 -s tools/hostiles/check.gd` for rules and saves. `tools/hostiles/pilot.gd` flies each garrison through the touch controls and reports the hull it costs. At full speed a clear costs 0–28% hull. With slow, wide circles it costs about 30% at Cane Valley and 104–124% at Dustbowl Strip, so a careless pilot must break off to repair.
- `tools/hostiles/views.gd` takes matched views with and without the garrison. Software Vulkan at 1280 × 720 measured 279 → 305, 305 → 346, 284 → 310 and 309 → 352 draws, with 1–2% more primitives. The worst site averaged 0.6 ms of script time per tick on desktop. Android timing is unmeasured.

- Version 0.49 (50) adapts the supplied cardboard diorama artwork for loading and the title menu. Shared art keeps the Polymorphic Studio credit, helicopter and title framed on wide displays. The title footer has Launch, HQ Hangar, Settings, Grove Test, Changelog and the version number.
- Startup loads the flight scene in the background. Progress then updates as terrain, flight systems and vegetation are prepared. The artwork stays visible until checkpoint restoration and flight setup are complete. Touching the artwork leaves the title open. The Launch button and controller confirmation start the game.
- Run `godot --headless -s tools/title/check.gd` to check startup and title navigation. Run the same script with a display and an output prefix after `--` to capture both screens. Actual startup time on physical Android remains to be measured.

- Version 0.48 (49) adds Heron Run, the first Blueprint Run from world design sections 11–13. Open the regional chart and tap Blueprint Run, press R3 or use T. Set a waypoint with X or the Waypoint button. Approach the first ring from the east. Pass through all eight rings westbound in 18 seconds to unlock High Ground. The start is near Heron Delta. The finish is at Sunken Lock.
- The run follows the generated tidal channel. Two shadowless rings mark the current and following gates. Gate tests use the helicopter’s swept segment at 60 Hz. Leaving the current leg by more than 32 m starts a three-second grace period. Timeout, loss, travel and leaving the course reset the attempt. Replay improves a personal best without generating repeat credit rewards. The chart and pause menu freeze the timer.
- The hangar retains ownership separately from the chosen cannon perk. At HQ, switch for free between purchased Fast cooling and unlocked High Ground. High Ground doubles cannon damage against an emplacement when firing at least 8 m above its base. Rockets and armor are unchanged. Save v8 retains the best time in milliseconds and the selected perk. Pre-v8 pilots keep Fast cooling selected if owned.
- The matched aerial and Nose camera comparisons used Build 48’s packaged scene and the updated scene with `tools/blueprint/views.gd`. Vulkan software rendering measured 294 → 296 draws and 1,099,575 → 1,101,111 primitives aerially, 819 → 821 draws and 2,556,820 → 2,558,356 primitives in Nose. These are frame samples on desktop. Physical Android timing and triangle counts are still pending.
- All 35 test groups passed against 260 assets extracted from the signed APK on desktop. The new 60 Hz controller test cleared the route in 9.676 seconds. Other checks include v7 migration, timeout, a missed gate, perk swaps, ammunition damage and the existing hangar and campaign regressions. Reproduce with `godot --headless -s tools/blueprint/check.gd`, `godot --headless -s tools/hangar/check.gd` and `godot --headless -s test.gd`.
- Next, verify the cyan start ring in sunlight, controller steering and timing on Android. Try an update over 0.47 with Fast cooling purchased. Check the best time survives app restart. If the route and phone performance hold up, add a second course with vertical gates in Mistfall Gorge.

- Version 0.47 (48) adds the first economy and upgrade loop from world design sections 11–13. Open HQ Hangar from the title or pause screen with RB, H or touch. Purchases require a slow hover over the Atoll pad outside combat. Confirm a second time to spend. Fast cooling costs 600 credits and changes the cannon interval from 130 to 90 ms. Composite armor costs 1,200 credits and one blueprint and reduces flak damage from 8 to 6.
- Search Cane Valley, Red Barn Flats and the marsh maintenance yard. Within 20 m the crate is logged. Cycle discovered caches with Caches, L3 or L on the regional chart, then use Waypoint or X. Hold within 2.3 m at 8 m AGL or lower and under 3 m/s for 1.65 s. Recovery pays 350 credits and one blueprint once. The beacon at Red Barn Flats moved 5 m off the road, including a matching legacy waypoint.
- Checkpoint v7 reads versions 1–6. It computes available funds from completed objectives less installed modules. Each destroyed AA gun pays 250, each liberated starter pad 1,500, the Dustbowl recorder 400 and six contract completions 600 each. The six are Mistfall, Ironclad, Cloudspire, Port Sovereign, Citadel and HQ survey handover. Saved currency totals are informational.
- Run `godot --headless -s tools/hangar/check.gd` and `godot --headless -s test.gd`. The first suite deliberately attempts two invalid writes to verify rollback. Use `godot --resolution 960x444 --fixed-fps 60 -s tools/hangar/views.gd -- /tmp/flight-` for the Red Barn poses from Build 47 and the new screens. Both camera transforms matched. Desktop Vulkan software rendering reported 285 → 289 draws and 1,087,941 → 1,033,383 primitives aerially, 294 → 307 draws and 3,079,038 → 2,955,860 primitives in Nose. These are single frames, with vegetation subject to streaming. Device frame times and triangle counts remain unmeasured.
- All 7 new checks and 23 existing regression groups passed on desktop against the 258 assets extracted from the signed Android package. The manifest and changelog identify version 0.47, Build 48.
- Next, check update-in-place on Android, resume a pre-48 save and verify the map and hangar with touch and a gamepad. Profile the additional crate draws on hardware before expanding to more sites.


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
