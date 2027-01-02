# Tidehawk

An original isometric helicopter game for Android, built in Godot 4.7.2. The game includes the Kestrel Sound rescue sortie, a four-site western survey and a flight recorder recovery at Dustbowl Strip. The aircraft, island geometry and sounds are generated from original code. The included material scans are CC0. No ROM, game data or external asset pack is required.

## Fly

On the world map, gold squares mark 16 new settlements. Place a waypoint on a square and follow the roads through the [island terrain](tools/island/README.md). The western junction at (-2850, -3500) is a useful first stop.

Follow the Ironclad–Cloudspire road to the [freight pass](tools/valley/README.md). Flight runs at 60 Hz. Full stick in any direction gives 42 m/s and half stick about 5 m/s, including near pads and with cargo. Speed eases toward what the stick asks for: up to 16 m/s² of acceleration, 24 m/s² of braking and 30 m/s² against the current direction, and the pull itself builds up over about a tenth of a second. Full speed takes 3.3 seconds and stopping from it 40 m. Turning reaches 1.7 rad/s and also starts and ends softly. The Flight speed setting scales the speed and the pull from 60% to 150%. A critically damped altitude spring uses 6 rad/s climbing and 3 rad/s descending with 1.4 seconds of preview.

When the game starts, a short notice says that the story is fiction. It fades after three seconds, and any tap or key skips it. The same words are at the bottom of the Display tab in Settings.

The title and pause menus show the version and Android build number. Tap **Changelog**, press controller **Y**, or press **C** to read changes and find recently added locations. Use the arrow buttons, D-pad, or left/right keys to page through releases.

Tap to launch or press A. Fly toward the gold marker. Destroy both guns at each marked island, then hold position over the pad for 1.65 seconds to bring the crew aboard. Return to the southern base with all three crews. Visit base at any time for repairs, fuel and rockets.

| Action | Touch | Android gamepad | Keyboard |
| --- | --- | --- | --- |
| Move and strafe | Left stick | Left stick | Arrows |
| Turn | Right stick horizontally | Right stick horizontally | Q / E |
| Climb and descend | Right stick vertically | Right stick vertically | W / S |
| Cannon | Hold GUN | A, RB or RT | Space |
| Rocket | RKT | B or LB | R |
| Defense, once one is fitted | The third button | X or LT | F |
| Cycle camera | View | Right stick click (R3) | V |
| Pause | II | Start | Esc |

Both sticks work together. Movement follows the camera and keeps the aircraft heading until you turn or fire at a locked target. The altitude display shows metres above ground and the selected height adjustment. Releasing the stick holds that adjustment as terrain changes. The helicopter climbs to 150 m above whatever lies below it, and the display then reads TOP. The climb setting defaults to 8 m/s and nearly doubles above 70 m, so the top takes about 12 seconds. Touch sticks have 112 pixels of travel and are soft near the middle, so a small slip of the thumb does very little. Terrain preview, rooftop clearance and sling clearance can override a descent. At speed the helicopter also rises over tree trunks, masts and low roofs in its path. Over thick forest it skims the treetops, and sinks between the trees only when you stop. Leaves between the camera and you fade out. Fast travel resets the adjustment.

A full tank lasts about 7 minutes at full speed and 16 minutes in a hover. The game warns at 30%, 15% and 6% fuel and names the closest pad or camp. If the tank runs dry, the engine stops and the helicopter crashes and explodes. The hull also warns at 40% and 20%. The screen after a loss always says what caused it.

To land, slow to a hover and hold altitude down. The helicopter settles on any pad, road, roof, beach or field that is flat enough and clear of trees. It will not land on water or with cargo on the hook. Once down, the rotor slows and no fuel is used. Pads still repair and refuel. Climb, or push the move stick fully, to take off.

Bumps hurt. A slow touch costs 1 or 2 hull and pushes you away. At 12 m/s a wall or thick tree costs about 9 hull, at 20 m/s about 22, and above 37 m/s it is a wreck. Thin trees snap. Ramming an enemy aircraft damages both of you. Brushing through leaves is free.

Once landed, press **GET OUT** (E on a keyboard, Y on a controller) to walk in first person. You see the pilot's gloved hands, flight suit and watch, and carry four guns with no limit on magazines. The watch shows the time on the island.

| Gun | Rounds | Reach | Heard from | Good at |
| --- | --- | --- | --- | --- |
| Carbine | 30 | 70 m | 34 m | Everything at short and middle range, with a red dot sight |
| Quiet pistol | 15 | 45 m | 9 m | Quiet work inside bases |
| Shotgun | 6 | 38 m | 46 m | One shot up close. Shells go in one at a time, and firing stops the loading |
| Long rifle | 5 | 320 m | 62 m | One round for a soldier, five for a gun truck. Hold still: the view breathes through the telescope |

| On foot | Touch | Controller | Keyboard and mouse |
| --- | --- | --- | --- |
| Walk, and run with a full push | Left stick | Left stick | WASD or arrows, Shift runs |
| Look | Drag the right side | Right stick | Mouse |
| Fire | FIRE, and drag it to turn | RT or RB | Left button or Ctrl |
| Aim | AIM switches on and off | Hold LT | Hold the right button |
| Jump | JUMP | A | Space |
| Change gun | Tap the gun above FIRE | LB | 1 to 4, Q or the wheel |
| Reload | Automatic when empty | X | R |
| Get in, get out, call the helicopter | Teal button | Y | E |

Two rounds from the carbine stop a rifleman. Trucks and guns take far more, and tanks shrug most of it off, so clear big sites from the air. Troops notice you much later on foot, above all when you stand still and hold fire. Walls, trees, hills and the parked helicopter stop their rounds. Red edges and a wedge show who is shooting. Health returns after five quiet seconds. Supply caches, flight recorders and smuggler crates can be picked up on foot. You can swim: a calm breaststroke, or a front crawl while you run. Guns stay dry, so you cannot fire in the water. A fall of more than about four metres hurts. If you are more than 25 m away and nobody is firing, call the helicopter and it lands close by. If you go down, you continue from the nearest open pad.

When you are stopped at an open pad, press **VEHICLES** (G on a keyboard, D-pad up on a controller) to swap the helicopter for a land vehicle or, near water, a boat. The vehicle stands beside the pad while you choose. The helicopter waits where you left it, and the same menu at any other open pad brings it there. A vehicle you have bought stays yours. The four small starting islands have little room to drive, so take the boat there or begin at a mainland pad.

| Vehicle | Price | Road / off-road | Good at |
| --- | --- | --- | --- |
| Scout 4x4 | Free | 112 / 86 km/h | Steep banks and quick turns, with a light roof gun |
| Patrol wagon | 2,000 CR | 90 / 65 km/h | Taking hits and ramming barricades and gun trucks, with twin guns in a turret |
| Supply truck | 1,500 CR | 137 / 112 km/h | Jumps, with a heavy gun in the bed |
| Quiet dirt bike | 1,500 CR | 119 / 108 km/h | Getting close unheard and climbing anything. No gun, no armor, one seat |
| Patrol boat | 1,800 CR | 86 km/h on water | Rivers, coasts and sinking boat patrols, with twin guns at the bow |
| Jet ski | 1,200 CR | 115 km/h on water | Speed, tight turns and three floating mines. No gun, one seat |

Guards hear the electric bike only from 7 metres, and other vehicles from 24. The jet ski's FIRE button drops a mine behind it. A mine arms after about a second, goes off beside an enemy hull or after 14 seconds, and hurts you too if you stay close. Deck guns protect a frigate's hull, so silence those first. A mooring fills the rack again.

The transport helicopter from the hangar takes the bike or the scout 4x4 along. Land anywhere, press **VEHICLES** and choose one. To load it again, park within 12 m, open the same menu and choose FLY. Vehicles must be bought at a pad first.

The patrol boat and the jet ski are moored beside an orange buoy with a teal light, up to 110 m from its pad. Twelve pads have a mooring: Tidehawk Atoll, every southern site and Port Sovereign. Mistfall Gorge, Ironclad Pass, Cloudspire Peak and Citadel Core have no water near them. Zoom in on the world map to see the moorings as anchors. Stop beside an open one to repair the boat or swap vehicles. The boat handles like the land vehicles, but it takes longer to stop, and it rides the waves. Waves follow the weather: almost flat in fog, low when it is clear, and up to a metre high with white caps in a storm. In rough water the boat leaps from crest to crest. Slow down near a shore, because hitting one at speed costs hull. From the boat you step out onto a beach or into the water, and you can climb back in. If you are swimming with no boat, call the helicopter and it winches you up. A destroyed boat sinks, and a new one waits at the next mooring.

| Driving | Touch | Controller | Keyboard and mouse |
| --- | --- | --- | --- |
| Steer | ◀ and ▶, bottom left | Left stick | A and D, or arrows |
| Gas | GAS, bottom right | RT | W or up |
| Brake, then reverse | BRAKE. Keep holding to drive backward | LT | S or down |
| Look and aim | Drag the right side | Right stick | Mouse |
| Fire, in vehicles with a gun | FIRE | RB or A | Left button or Ctrl |
| Horn, in vehicles without one | HORN | RB or A | Left button or Ctrl |
| Handbrake, to slide | Gas and brake together | B | Space |
| Camera: high, chase or driver | View | Right stick click | V |
| Get out, get in | Teal button | Y | E |

The gun turns by itself toward the target nearest the middle of the screen. It has no ammunition limit, but it stops to cool when the GUN bar runs out. Wheels and tank tracks leave ruts in mud, sand and fields. Ruts fill with water in the rain and fade after a few minutes. Driving into troops knocks them down. Small trees break, while walls, thick trunks and hard landings cost hull. Vehicles wade through shallow water and stop at the edge of deep water, but one that leaps in sinks. Missile launchers cannot track a vehicle, and troops notice it later when it moves slowly and holds fire. Walls and hills hide it. Pads repair it. Supply caches, flight recorders, smuggler crates and ordinary survey beacons can be reached by road. Lifts, rescues and relay flights still need the helicopter. When a vehicle is destroyed you are thrown clear with 60 health.

#### Vehicles you find

Every land and sea vehicle in the world can be taken, except the frigate. On foot, walk up to one and press the teal **GET IN** button. Its name shows above it, and gold marks on the radar show others nearby. Found vehicles are free and are not saved.

| Vehicle | Where | Road / off-road | Handling |
| --- | --- | --- | --- |
| Pickup | Parked by roads and houses, or stopped in traffic | 108 / 68 km/h | Quick, but soft |
| Farm truck | Farms | 90 / 65 km/h | Loaded with hay, so it leans in bends |
| Freight truck | Yards, harbors and roads | 90 / 49 km/h | Slow to start and hard to stop |
| Gun truck | Enemy patrols and bases | 104 / 76 km/h | A machine gun in the bed |
| Army truck | Enemy convoys and bases | 86 / 58 km/h | Heavy enough to push through barricades |
| Fuel tanker | Enemy convoys and bases | 83 / 47 km/h | Explodes when it is destroyed |
| Tank | Enemy bases | 47 / 43 km/h | Turns on the spot, with a cannon and thick armor |
| Heavy tank, Juggernaut | Late bases | 38 / 34 and 31 / 29 km/h | More armor and firepower, less speed |
| Fishing boat | Moored off beaches, or with a fisher aboard | 41 km/h on water | Small and light |
| Raider boat | Enemy rivers and coasts | 70 km/h on water | One gun at the bow |
| Armored truck | A base in the hills, and then your garage | 68 / 47 km/h | Very tough. Breaks through roadblocks and drops mines |
| Smugglers' boat | A harbor, and then your boathouse | 91 km/h on water | The fastest thing at sea. Drops mines |

To get an enemy vehicle, beat it with gunfire. The crew runs and leaves it damaged but usable. Rockets wreck it. Drivers and fishers lend theirs when they have stopped. Unarmed vehicles have a **HORN** button in place of FIRE. Tanks flatten cars, and heavy trucks push lighter ones aside. A vehicle you leave stays there until you are far away.

A connected gamepad hides the flight touch overlay. Disconnect the last controller to restore it. The Android back button closes the open screen or pauses the game. It only quits from the title.

### Settings

Open **Settings** from the title or pause screen by touch, LB or F2. Tap a choice or drag a slider. On a controller, LB and RB change tabs and the D-pad picks a row and changes it. The panel on the right explains each row. Changes save by themselves, and settings from older versions carry over.

| Tab | What you can change |
| --- | --- |
| Gameplay | Difficulty, aim assist, auto-fire, camera view, camera follow, time of day, radio talk |
| Graphics | Quality level, render scale, frame rate limit, smooth edges, water reflections, grass, trees and plants, smoke and debris |
| Light | Shadows, soft corner shade, sunbeams, haze, bloom, lamp glow, lens flare, scope and focus, motion blur, wider view at speed |
| Audio | Master, engines, weapons and effects, music, Radio Pelican, radio voices, enemy radio, weather, nature and people, warnings |
| Controls | Turn, climb and look speed, up and down for flight and for looking, stick dead zone, fixed or floating left stick, vibration |
| Display | Display and touch button opacity, radar, radio text, marker colors, damage flash, reduced motion, and the privacy text, credits and licenses |

- **Difficulty.** Story halves the damage from hits and fire, spreads enemy fire wider and uses 40% less fuel. Tactical adds half as much damage again and tightens enemy fire.
- **Quality.** High is the full look. Low turns off reflections and most light effects and draws a third of the grass. Ultra keeps full trees much further away and is meant for strong phones. Each level also limits how many lines high the 3D picture is, since a phone screen is finer than the eye can see. The display on top is always drawn at the full size of the screen. At the very first start the game measures your phone for a few seconds on the title and picks the best level that runs at a steady 60. After that nothing changes by itself. **Find best for this phone** in the Graphics tab measures again. **Performance test** in the Graphics tab opens from the title. It takes about two minutes: it flies through every region, the city in a storm and a battle, then switches each graphics option down at the slowest spot to see what it costs, each time compared with the full picture just before and after. The report also shows which part of the game's code takes the most time. The result names the slow places, says what holds your phone back and suggests settings. One button applies them, and another copies the full report.
- **Marker colors.** Two sets are easier to tell apart with red-green or blue-yellow color blindness, and a third is brighter. They change the map, the radar and the display.

### Saved games

The game saves itself as you play. Three slots keep copies. Open **Saves** from the title, or **Save game** while paused, by touch, X or F5. Pick a slot to save, load or delete. Anything that replaces or deletes a game asks first. Saving waits until nobody is shooting at you. Loading starts from Tidehawk Atoll with the progress of that slot. **Main menu** on the pause screen returns to the title. There, **Resume** goes on from the same place and **New game** starts again after it has asked. New game leaves the slots alone.

### Views and the world map

**Tactical** gives the original overhead view. **Chase** follows behind the helicopter as it turns, and **Nose** looks out from the front of the aircraft. Your chosen view is saved. Radar stays north-up and shows the helicopter's heading.

Tap the radar or press M or controller Back to open or close the world map. It pauses the sortie and reveals the starter sites as you approach them. Discovery and crew rescues autosave locally. Rescued sites open forward pads for fuel, repairs and rockets at low speed. After an aircraft loss during the starter rescue, retry starts at Tidehawk Atoll. On the mainland it continues from the nearest open pad. Individual destroyed emplacements remain as wrecks even if their crew has yet to be rescued. Older checkpoints are supported. From a slow hover over HQ or a liberated pad, select a marker by touch, D-pad or arrow keys, then choose **Travel here** or press A or Enter. Travel runs between HQ and liberated pads and pauses the mission only while the map is open. Hostile guns in range, shots in flight or an active winch block travel.

### Mainland garrisons

Hostile forces hold Cane Valley, Red Barn Flats, Limestone Bluff, Dustbowl Strip, Heron Delta, Silt Basin, Sunken Lock, Mistfall Gorge, Ironclad Pass, Cloudspire Peak, Port Sovereign and Citadel Core. A panel under the altitude display counts the targets left. Red bars mark the targets you must destroy. Clear them all to liberate the site, collect its reward and open the forward pad at its centre.

- Keep moving. Gunners lead their shots poorly at speed, and hills hide you.
- A red triangle marks rocket troops. When **MISSILE** flashes, fly across its path or put a ridge in the way.
- A gold radio symbol marks an operator. The radio mast and the operator each call gun trucks 16 seconds after an alarm. Destroy both to stop them.
- A green cross marks a medic, who revives fallen troops.
- Fuel depots and tankers explode and damage everything nearby, including you.
- Trucks drop a green crate. Fly over it for 35 fuel and four rockets.
- A flashing red line marks a seaplane's attack run. Fly off the line before it arrives. Destroy the hangar to ground the seaplanes.
- Scout helicopters circle you once the alarm sounds. Lock on and shoot them down for credits.
- A red circle marks a spotter's barrage. Leave it before the ring closes. Red eye symbols show the spotters.
- Radar guides missile launchers. Destroy every radar at a site and its missiles track poorly.
- Bunkers cover only the ground in front of them. Attack from behind.
- Three sites have a boss and pay a blueprint when you liberate them: the Juggernaut at Ironclad Pass, the frigate at Port Sovereign and the Warden at Citadel Core.
- The frigate takes no damage until its four deck guns are gone. The amber bar shows what the guns have left.
- Buildings and hills stop guided missiles. Put one between you and the launcher.
- A field camp stands outside each highland and city site. Hover over its pad to repair, refuel and rearm. When your hull or fuel runs low, a teal arrow on the radar points to the nearest pad or camp.

Destroyed targets stay destroyed after a loss or a restart. The world map colours held zones red and rings the airspace each garrison can reach.

### Day, night and weather

A full day lasts 24 minutes: about 16 minutes of daylight and 8 of dusk, night and dawn. The clock and weather are shown under the hull and fuel bars and on the world map. They are saved with your progress, and time stops while the game is paused.

- **Weather** changes every few minutes between clear, fair, cloudy, rain, storm and early morning fog.
- **Guards** see only 60% as far at night, and less in rain or fog. Stealth parts add to this.
- **Searchlights** sweep the ground at enemy sites after dark. If one finds you, the alarm sounds. Fly above them, go around, or destroy the post that carries one.
- **Storm wind** pushes the helicopter a little, mostly at speed. Lightning is a single soft pulse and never strobes.
- **Light.** Sunbeams fan out behind trees and buildings, strongest at sunrise and sunset. Each landscape has its own haze: mist in the jungle and the marsh, dust over dry land. The picture brightens slowly under trees, and a blast close by dazzles for a moment. Lamps, headlights, pads and fires glow at night, and street lamps light the ground below them.
- **Wet ground.** Rain soaks the earth in under a minute, and it takes over four minutes to dry. Wheels sink deeper while it is wet.

### Landscapes

Each part of the island looks different from the ground and from the air. Its name fades in when you cross into it, except during a fight.

| Landscape | Where | What grows there |
| --- | --- | --- |
| Palm coast | Along most shores | Leaning coconut palms over pale sand and low shrubs |
| Mangrove delta | Heron Delta and the river mouths in the south-west | Low mangroves on dark mud, with reeds and ferns |
| Red farmland | The first mainland sites and the plains of the south-east | Red soil, ploughed fields, crops in rows, hedges with royal palms |
| Golden savanna | The north-west | Dry yellow grass and scattered flat trees |
| Rainforest | The west, with Mistfall Gorge | A closed canopy with giant kapoks, groups of trees in flower, open glades, broad leaves and ferns below |
| Pine highlands | The mountains of the north | Tall pines on brown needles, mossy grass and pale rock |
| City gardens | The east, around Port Sovereign and Citadel Core | Purple jacarandas, royal palms and lawns |

Two places are worth a detour:

- **Mistfall Gorge** lies in the rainforest of the west. Streams drop from both rims into a lake between cliffs 50 m high, and a dam closes its upper end. You hear the falls before you see them. A road runs along each rim to the dam and joins the main road. Fly below the rim, land on top of the dam, or take the fishing boat that waits at each end of the lake.
- **The cathedral** of Citadel Core stands at the north end of the middle street, with two bell towers and a red dome. The garrison has hung its banner on one of them.

### Life on the islands

Animals live where they belong: egrets and monkeys in the delta, cows on the farms, parrots and deer in the rainforest, goats and black kites on dry hills, gulls and crabs on the beaches, and dolphins, turtles and fish in the sea. Crocodiles lie on the banks of the delta, and jaguars live in the rainforest. About a quarter of them have a black coat. Bats replace parrots and kites at night.

- **Animals always get away.** They flee from shots, blasts, the rotor, vehicles and running feet. Nothing you do can hurt them, and none of them hurts you. A crocodile slides into the water and waits there with its eyes and back showing, until you have left. A jaguar stands still and watches you first. It runs when you come closer.
- **Villagers** walk along the town roads and wave when you fly slowly nearby. When shots or blasts come near, they run away from them, hurry indoors and come back later. Quiet weapons only scare people close by. Most stay in at night and in heavy rain. Farm hands return to their fields once you free the land.
- **Fishers** stand on the beaches and work from small boats. They run or steer away when somebody shoots near them.
- **Cars and trucks** use the paved roads. They take turns at crossroads and stop for you. Shoot at one from the front and the driver brakes hard and sits there, startled. Shoot from behind and they speed up and swerve to get away. Other drivers nearby speed away from gunfire. They are solid, so you cannot walk or drive through them.
- **Damage to vehicles.** Crashes and bullets break headlights, crack windows and then knock them out, bend the nose and tail, and leave bumpers hanging until they fall off. A car that takes too much burns and explodes. A broken headlight gives no light.
- **Small places** stand along the roads and deep in the forest: 81 of them. The wet side of the island has thatched family yards, food stalls, carved shrines and bamboo poles. The dry side has painted plaster houses, food stands with bunting, and small ranches. Some families live in huts in forest clearings, far from any road.
- **Graffiti** is rare: one or two old pieces in a town, and a few on bridge piers. Sun, rain and mould have worn it down.
- **Sound** follows the place, hour and weather: surf on the shore, birdsong at dawn, crickets and frogs at night, and silence during a fight. Settings has a Nature and people volume.

Lower quality levels show fewer animals, people and cars.

### Flying high near enemy sites

Rocket teams watch the sky up to 90 m beyond every held site. If you raise the helicopter more than 9 m with the altitude stick and are 18 m or more above the ground or rooftops, they start to lock on. A ring closes around you, the beeps speed up, and a red arrow on the radar points at the team. After about 3.4 seconds a homing rocket leaves, and it costs 22 hull.

- Drop below 18 m, fly away, or put a hill between you and the team to lose the lock. Climbing that the helicopter does by itself over hills never counts.
- Smoke and the jammer stop a lock. Flares lead a rocket away. Night, fog, rain and the stealth helicopter make locks slower.
- Only one rocket flies at a time, with six seconds between them. Free the site to end the danger.

### Explosions and fire

A rocket does full damage close to the blast and less toward the edge. It also hits whatever stands beside the target, throws nearby troops down, flattens and burns the grass, and knocks over trees. Trucks, tanks and gun posts may explode a second time. Stay back from your own rockets, because a close blast hurts and pushes the helicopter.

Explosions can start fires. In dry and farm country the fire creeps through the grass with the wind, and it burns troops, trucks and fuel. Now and then the wind catches one and it runs for a hundred metres or more, lighting trees and scorching houses on its way. Roads, water, green land, rain and ground that has already burnt stop it. Hovering low over a fire damages the hull, so climb or move away.

### Damage to buildings and trees

Every building shows where it was hit. Bullets leave pits. Rockets break windows, blow holes you can see the room through, blacken the wall and throw rubble to the ground. Sheds, barns, silos, huts and small houses come down after enough hits and leave a burning heap. Large blocks are left gutted but stay standing. People run out before a house falls. The pads, towers and machines that missions need never fall.

Rockets and explosions knock trees over. A burning tree loses its leaves, turns black and falls, and can light the grass where it lands. Sustained gunfire cuts through a trunk, and a thick one takes longer. Buildings are whole again the next time you start the game.

### The campaign

Once the first rescue sortie is complete, the whole mainland opens up. Four commanders run a region each, and a general stands above them. Play the regions, and the missions inside them, in any order.

1. Finish missions in a region. Four points draw its commander out of hiding. A mission is worth one point, and a caught officer two.
2. Find the commander on the map, beat them and arrest them. Each one gives up a blueprint.
3. With all four in custody, General Moreno can be reached in the palace in the north-west. That ends the story, and the island stays open afterwards.

| Region | Commander | How they fight |
| --- | --- | --- |
| The Farmlands | Major Ilse Varga, the Harvester | A farm with a heavy armored machine on patrol around it |
| The Wetlands | Captain Odo Renk, the Ferryman | A warship off the coast. Its deck guns protect the hull |
| The Highlands | Colonel Sabine Krow, the Falconer | A large gunship over the mountains |
| The Stronghold | The Architect | A walled house, waves of guards, and cameras everywhere |
| Moreno's Palace | General Moreno | Everything he has left |

There are 38 missions of 21 kinds. Amber signs on the map and the radar show them, and headquarters calls about one that is close by.

| Mission | Count | Pay | What to do |
| --- | --- | --- | --- |
| Checkpoint | 8 | 250 CR | Beat the guards at a road block and raise your flag. It stays yours, with a pad, guards, a car and fast travel, and patrols leave that road |
| Catch an officer | 4 | 700 CR | Take them alive, without explosions. They drive off if you are slow. They mark hidden finds on your map |
| Hidden hideout | 4 | 400 CR | Search a wide circle on foot or low in the air. A signal beeps faster as you get closer |
| Forest hunt | 2 | 1,100 CR | Three teams hide under the trees, where nobody sees them from above. Land and find them on foot |
| Enemy depot | 2 | 1,300 CR | Burn four fuel stacks, with rockets or with charges set by hand |
| Defend a village | 2 | 1,200 CR | Hold out through three waves on foot, by road and by air |
| Wildfire rescue | 1 | 1,200 CR | Three of your soldiers are trapped in a ring of fire that closes in. Land inside it and fly them out |
| Burn the harvest | 1 | 1,100 CR | Set the fields and drying sheds alight. The smoke brings more soldiers |
| Roadside ambush | 1 | 1,000 CR | Put three charges on the road, hide, and set them off as the convoy passes |
| Drug boat | 1 | 1,000 CR | Find a fast boat without lights, then sink her before she gets away |
| Embassy under attack | 1 | 1,500 CR | Hold the gate, then fly four people out from the lawn |
| Secure the airfield | 1 | 1,500 CR | Clear the tower, the hangars and the terminal. Two cargo planes try to leave. The strip stays yours |
| Capture the dam | 1 | 1,600 CR | Clear the top of the Mistfall dam, stop three bomb clocks on foot and raise your flag. The dam stays yours |
| Hotel rescue | 1 | 1,400 CR | Five people are held in an empty beach hotel. Clear it on foot, untie them and fly them out |
| Lost temple | 1 | 1,400 CR | Read the tablet, press the stones in the right order and take the treasure before the enemy digs it out. Then carry it away |
| Gold mine | 1 | 1,500 CR | Open two cages with workers in them, then destroy the crusher and its belts |
| Missile silo | 1 | 1,700 CR | Shoot the vents and generators, which opens the door. Then go down and stop the launch before the clock runs out |
| Prison break | 1 | 1,700 CR | An island with searchlights. Cut the power, open the cells and bring four prisoners to a boat or helicopter |
| Take the oil platform | 1 | 1,800 CR | Land or climb up from a boat, clear three floors and raise your flag. It stays yours, with a pad far out at sea |
| Take the cargo ship | 1 | 1,900 CR | She keeps sailing while you land on her deck or climb the ladder from a boat. Fight your way to the bridge and take the wheel |
| Steal and escape | 2 | 1,800 CR | Steal a vehicle and bring it home a long way off, with the army behind you |

Nothing is lost when a mission goes wrong: it starts again once you are away. Some pay 300 CR more when nothing gets away. Tap a mission on the map and choose **Track** to follow it.

**Steal and escape.** One vehicle is an armored truck in a base in the hills, with 2.5 km of mountain road ahead of it. The other is a smugglers' boat in a harbor, with 3.3 km of open sea. The hunt builds up: gun trucks or boats behind you, then a roadblock, then a helicopter that turns back when its fuel is low. The truck breaks through a roadblock but cannot outrun anybody. The boat is faster than its hunters once they tire. Both drop **mines** with the button at the bottom right. The garage and the boathouse open only when nobody is near enough to see. Drive in and stop, and the vehicle is yours to use again and again.

**Flare guns.** Nine seconds after an alarm, one soldier stops and raises a flare pistol. If the red star goes up, help is on the way. Stop that soldier first and nobody comes, until the next one tries.

### Side jobs

Side jobs open once the first rescue sortie is complete.

| Side job | Count | Pay | How |
| --- | --- | --- | --- |
| Supply convoys | 6 | 300 CR each | Destroy every supply truck and tanker. Gun trucks, and later a tank or a scout helicopter, guard them |
| Boat patrols | 4 | 300 CR each | Sink every boat |
| Smuggler crates | 5 | 350 CR each, full fuel and full rockets | Hover below 9 m over the crate. You do not have to destroy the guards |
| Flight recorders | 15, one per site | 400 CR each | Hover below 9 m over the orange box beside the wreck |
| Mistfall power house | 1 | 500 CR | Destroy the three transformers at its foot. Two rockets each are enough. Guards, a flak gun and a patrol boat are in the way |
| Enemy posters | 12, three in each region of the mainland | 100 CR each | One rocket or about 25 cannon rounds bring one down. The last is the banner on the cathedral |

The dam feeds Ironclad Pass. Without it that site gets no reinforcements and its missiles track poorly.

Posters stand along the roads and go on your map once you have been near them. Each one that falls shakes the garrisons of its region: with all three gone, guards there see 20% less far and spread their shots 60% wider.

Convoys travel the real roads and patrols circle on the water all the time. Red arrows mark them on the map and on the rim of the radar. Each stopped convoy or patrol leaves supplies and marks the closest undiscovered crate or recorder on your map. A replacement sets out after five minutes until you free the site that sends it. Replacements still carry fuel and rockets but pay no more credits.

An orange arrow on the radar points to a nearby recorder. Recover one to read the crew's last log, which stays on the site's map card once the site is free. All 15 earn the Rescue orange paint.

### Jobs inside bases

Nine small walled bases stand beside the roads, each with one job inside. They open once the first story is done. Headquarters calls them in over the radio one at a time, starting with the closest, and a teal sign appears on the radar and the map. You can walk into any of them without a call.

| Base | Job | Afterwards |
| --- | --- | --- |
| Reed yard, Fogline yard, Summit yard | Plant a charge on both generators, then get clear within 22 seconds | Heron Delta, Mistfall Gorge or Cloudspire Peak gets no reinforcements, and its missiles track poorly |
| Milestone yard, Quarry yard, Signal yard | Take the plans from the tent | Two hidden finds are marked on your map |
| Kapok yard, Creeper yard, Dockside yard | Open the cage and lead two prisoners to any vehicle or the helicopter | They tell you about one hidden find |

Each job pays 600 CR, and 300 CR more if nobody saw you. It is done once you are 45 m away. Nothing is lost if it goes wrong: fly off or lose the aircraft and the base is back as it was. A finished base stays empty and broken.

- **Getting in.** Use the gate, or the torn fence panel away from it. Rockets bring a fence panel down too, but everybody hears that. Rockets do nothing to generators under concrete.
- **Staying hidden.** Guards walk rounds and look ahead, not behind. An arc on the screen points at each one who has noticed something. It fills from white to amber to red. At amber the guard stops and stares, then walks over. A full arc raises the alarm. Crates, sandbags, walls, darkness and standing still all help.
- **Noise.** Guards hear running, engines, rifle shots and blasts. A body on the ground worries them too.
- **From behind.** Walk up behind a guard and press KNOCK OUT. Nobody hears it.
- **The alarm.** The job goes on, but you lose the bonus. A siren sounds and three more soldiers come down the road, twice at most. CUT POWER on the small generator stops that and turns the floodlights off.

### Radio and music

Four voices share the radio, and everything they say also appears on the left of the screen. Headquarters and your co-pilot are green, Radio Pelican is amber and the enemy is red.

- **What matters comes first.** Missiles, a low tank and a broken hull cut in at once. Orders wait for a gap. Remarks come once every quarter minute at most, and never while somebody is talking.
- **Your say.** Settings has the volume of the voices, the size of the text, how much people talk, and a switch for the enemy radio.
- **Music follows the danger.** Most of the time there is none, apart from a few quiet notes now and then. A low pulse fades in near the enemy. Hand drums and guitar join when they see you. Reinforcements, heavy machines or an alarm inside a base bring in the rest. Freeing a site, stopping a convoy or finishing a job ends with a short victory tune.
- **Radio Pelican.** Press **MUSIC** (B on a keyboard, D-pad right on a controller) in any vehicle to hear the island's pirate station: three songs, with the host in between. It plays instead of the other music until you switch it off.

### World map

One map covers the whole 88 km² island. Zoom in for the southern sites, camps, supply caches, city streets and scan roofs. Zoomed out, the ten southern sites share one **Kestrel Sound** symbol. Tap it to fly in.

Each site controls a zone. Red zones are held by enemies, green zones are freed and grey zones have not been found. Solid lines part territories and dashed lines part the sites inside them. The bar at the top counts the freed sites, and **Symbols** explains every mark.

Tap a place to open its card. The card shows distance, direction and the fuel the flight should use, with a red warning when the tank is too low. Held sites also list the reward, the boss and the enemy types to expect. Fly near a grey site to learn who holds it.

The island ends at a dashed line on the map. Past it the blockade gives you ten seconds to turn back, and then fires one homing missile after another. Flares and hard turns shake them off, and they give up once you are back inside.

**Next goal** moves the map to the current mission target, or to the lowest-ranked site still held. **Places** has one page for the sites, one for the missions of each region and one for the towns, each with its status. LB and RB turn the pages.

With the whole island in view, four buttons at the left show how far each region is and who rules it. Tap one to fly there. The regions carry their names on the map, in teal once their commander is caught. Zoom in for the 16 towns, 13 villages, roadside stalls, landmarks and the garage or boathouse of a getaway. The bar at the top counts freed sites and finished missions and shows the clock and the weather.

Tap a site or any spot on the map, then tap **Set waypoint** to mark it. A purple diamond shows the pin on the map, radar and flight view while the gold marker continues to guide the active mission. Tap **Clear waypoint**, press controller **B**, or press **Backspace** to remove it. The pin stays saved when you leave or retry.

| Map action | Touch | Controller | Keyboard |
| --- | --- | --- | --- |
| Select a point | Tap the map | Left stick | |
| Select a site | Tap its symbol, or **Places** | D-pad | Arrow keys, or P for the list |
| Next goal | Next goal | Y | Tab |
| Set or clear a waypoint | Set waypoint / Clear waypoint | X | W |
| Pan | Drag | Move the cursor to the edge | |
| Zoom | Pinch, or + / − | RB / LB | + / − |
| Center on the helicopter | Arrow button | Right stick click | Home |
| Next marked cache, crate or recorder | Places | Left stick click | L |
| Filter the symbols | The row under the top bar | LT / RT | F |
| Heron Run | Places, or its symbol | Left stick | T |
| Symbol key | Symbols | Start | K |

### Hangar

Open **HQ hangar** from the title or pause screen. Hover slowly over Tidehawk Atoll to buy or change parts. Credits come from rescues, targets, contracts and freed sites. Blueprints come from supply caches and commanders.

The **Aircraft** page holds five helicopters. Select one to see it live, with bars that compare it to the one you fly. A white mark shows yours. Every part and paint job you own fits all five, and swapping is free. Two buttons under the picture of the Little Bird (Y on a controller, T on a keyboard) choose between its guns and its soldiers, also before you buy it.

| Helicopter | Price | What it does |
| --- | --- | --- |
| Light scout | Yours from the start | Quick, turns fast and is a small target |
| Little Bird | 2,500 CR | The smallest, quickest and sharpest to turn. Guards notice it 12% later, but it takes 30% more damage. Fly it with twin miniguns and 7 small rockets, or with four soldiers on the side benches, a light gun and no rockets |
| Heavy gunship | 4,000 CR | Takes 40% less damage, hits harder and carries 6 more rockets. Slower, turns less sharply and is easier to hit |
| Transport helicopter | 3,000 CR | Two window gunners fire at alerted enemies on their own side, and cover you on foot. Takes the dirt bike or the scout 4x4 along. Takes 28% less damage, burns 30% less fuel, and carries 2 fewer rockets |
| Stealth helicopter | 5,000 CR and a blueprint | Gets 40% closer before guards see it. Everyone aims worse, and radar weapons reach less far. Carries 2 fewer rockets |

The strip at the bottom shows your loadout: one kind of ammo, two extras, one armor part and one defense. Fitting a part you own is free, and a full slot gives up the part fitted first. Each part has three levels. The first is cheap and the later ones cost more.

| Part | Use |
| --- | --- |
| Armor piercing | Tanks, bunkers, gun trucks, boats and flak guns |
| Incendiary | Troops, trucks, towers and fuel. They keep burning, and flames jump to targets close by |
| EMP rounds | Aircraft, radar, radio masts and missile launchers. A few hits stall any machine for a moment |
| Fast cooling | The cannon fires faster |
| High Ground | More cannon damage from 8 m above the target. Win Heron Run to unlock it |
| Splash extender | Rockets damage a wider circle |
| Rocket racks | Carry up to 6 more rockets |
| Composite armor | Every hit does less damage |
| Reactive armor | Each plate stops one missile, shell or blast completely. Pads and camps rebuild the plates |
| Flares | Missiles chase the flares, and the glare makes gunners shoot wide for three seconds |
| Smoke screen | Nobody can aim at you while you stay inside the cloud |
| Radar jammer | Stops anti-air guns, missile launchers, aircraft and radio calls within 60 m |

Paint shows on the aircraft as soon as you select it, and stays once you fit it. Buy a color or earn it with a feat.

| Paint | Earn it | Effect |
| --- | --- | --- |
| Desert tan | Free all four Western Agricultural sites | Get 15% closer to guards there before they spot you |
| Jungle digital | Free all three Central Wetlands sites | The same in the wetlands and highlands |
| City gray | Free Port Sovereign and Citadel Core | The same at both |
| Shark mouth | Finish Heron Run in under 14 seconds | Looks only |
| Rescue orange | Recover all 15 flight recorders | Looks only |

The first level of any armor or defense also needs a blueprint. A fitted defense adds a third button beside **GUN** and **RKT**. Its ring fills as it gets ready again, and a pad or camp reloads it at once.

The card on the world map names the best rounds for a held site once you have scouted it. Commanders take only half of any cannon bonus.

| Hangar action | Touch | Controller | Keyboard |
| --- | --- | --- | --- |
| Open from the title or pause screen | HQ hangar | RB | H |
| Change page | Tap a tab | LB / RB | Left / Right |
| Select a part | Tap it | D-pad | Up / Down |
| Fit or remove | Fit / Remove | A | Enter |
| Buy, then confirm | Buy | A for a new part, X for a level | Enter, or U for a level |
| Cancel or close | Cancel / Back | B | Esc |

A gold sight marks the closest gun within 18 metres. When there is no lock, the white sight shows where a shot will land. Hold the cannon for continuous fire or tap the rocket button for one open-water shot. Against locked targets, hold the rocket button to keep firing while targets remain.

The cannon has unlimited ammunition. One rocket or six cannon hits destroy a starter island gun. Damage applies on impact. The targeting system accounts for ammunition already in flight.

Look for Beacon Cay’s lighthouse, Saltmarsh Point’s stilt boathouse and jetty, and Breaker Ridge’s raised radar station. These landmarks mark the existing rescue areas.

After returning the starter crews to HQ, follow the gold survey marker west. Slow to a hover over each beacon for 1.65 seconds to log it. Fly through Cane Valley, Red Barn Flats, Limestone Bluff and Dustbowl Strip in order. The four stops lie along a road on one continuous mainland with wooded ridges and coastal inlets. The world map shows the terrain outline, and the helicopter follows rising ground to maintain clearance. Survey progress autosaves and resumes after a retry. At Dustbowl Strip, a nearby wreck automatically takes priority on the HUD. Hover over it for two seconds to winch up the flight recorder. The survey resumes as soon as the recorder is aboard. After the four western beacons, continue north to Heron Delta’s jetty, Silt Basin’s observation station and the old lock at Sunken Lock. The wetlands have sheltered tidal water and connect to the western road at Heron Delta. Continue through Mistfall Gorge, Ironclad Pass and Cloudspire Peak, then survey Port Sovereign and Citadel Core. At Mistfall, hold a low hover over the river platform for two seconds to winch the rangers aboard, then hover over the relay pad to deliver them. Delivering the crew logs Mistfall if it is the active survey. The rescue also opens for pilots revisiting Mistfall after the wetlands. At Ironclad Pass, pick up the staging crate southeast of the pass pad and sling it uphill. Hover over the delivery pad until the load steadies. Delivery logs Ironclad if it is the active survey and stays complete after a retry. At Cloudspire Peak, fly through the three gold relay gates in order, then hover over the summit pad to activate the network. Linked relays are saved immediately. After the starter rescue, push the stick away from surveyed sites to cruise across the larger world. Clear a mainland site of its garrison to open its service pad and HQ fast travel.

At Port Sovereign, follow the gold marker to the harbor launch. Stay low and close while it passes three channel buoys. The launch waits when you leave formation. Completed legs autosave, and the map card shows your progress.

The blue area around Port Sovereign on the world map marks a moving coastal squall. Visibility drops inside the rain, and rain impacts and wind disturb the harbor surface.

At Citadel Core, follow the gold marker to the South Annex, Civic Tower and North Observatory. Hold a steady hover over each marked roof for 1.65 seconds. Return to the civic helipad to submit the survey. Pad services open when the garrison falls. Each stop autosaves. Selecting Citadel Core on the map moves the waypoint cursor to the next stop.

After logging all 12 mainland sites, return to Tidehawk Atoll and hold a steady hover over the HQ pad to deliver the survey. The debrief autosaves. You can complete the handover with an earlier save that has all 12 sites logged.

Zoom in on Citadel Core to see its streets, buildings and numbered scan roofs. Tap a roof to select it, then set a waypoint there.

Connect USB or pair Bluetooth through Android first. Mappings depend on the Android driver. Press A to activate a connected pad.

## Rendering

The game targets Godot's Mobile Vulkan renderer.

- **Buildings.** `walls/mason.gd` builds houses, shops, flats, offices and halls in code, with balconies, shutters, awnings, coolers, water tanks and stairs to the roof. `landmarks.gd` holds one-off places such as the barn, the lookout and the cranes, `forts.gd` the enemy bases, and `raiders.gd` enemy aircraft, ships and wrecks. `walls/trim.gd` has the shared pieces. Each building lists the boxes it is made of, so you can land on any roof and fly under an overhang. From far away thin parts are left out, and masts get a simpler frame.
- **Walls and wear.** `walls/structure.gdshader` covers surfaces with eleven scans packed by `tools/walls/surfaces.py`. `walls/age.webp` says where paint peels, rust runs, cracks open and grime gathers. `tools/walls/age.py` layers it in SubCraft. `weathering.gdshaderinc` reads it: plaster falls off to brick, concrete to gravel, iron to rust and planks to grey wood. Every building, base and vehicle has its own age and its own part of the sheet.
- **Jobs inside bases.** `sidework.gd` lists the nine bases and `missions.gd` runs them: three layouts, guards with rounds, eyes and ears, a walking grid for each base that is measured while you approach, the jobs and the prisoners. `outposts.gd` models the fences, sheds and machines. `radio.gd` shows the messages. The ground shader wears the grass down around the two closest bases.
- **Campaign.** `story.gd` lists the regions, commanders and missions. `operations.gd` runs them, and each kind has its own file in `ops/` on top of `ops/op.gd`. `camps.gd`, `sites.gd` and `offshore.gd` model what stands there, `allies.gd` moves friendly soldiers and `signals.gd` fires the flares. `tools/cast/portraits.gd` photographs the commanders, and `tools/cast/sheet.py` crops them into `leaders.webp`.
- **Small places and graffiti.** `hamlets.gd` lays out the places from the models in `roadside.gd`. `tools/hamlets/find.gd` picks level, free ground for them, and the trees have to be planted again afterwards. `tools/graffiti/paint.py` paints 16 pictures, `tools/graffiti/find.gd` looks for blank walls and picks a picture that suits each one, and `graffiti.gdshader` lets it peel and fade with the climate there.
- **Vehicle damage.** `dents.gd` keeps three sets of numbers for each vehicle: broken parts, bent ends and bullet holes. `machine.gdshader` draws them, so all vehicles still share one model and one material.
- **Radio.** `chatter.gd` holds every line with its speaker and weight, and `radio.gd` decides who may speak. Most lines come from comparing the game with a moment ago, so other code rarely calls the radio. `tools/radio/speak.py` records the lines with a free voice model and adds the radio effect. Each file is named after its words, so the radio check fails until a changed line is recorded.
- **Music.** `music.gd` plays four loops of equal length together and fades each one with the danger. `tools/music/band.py` makes the instruments out of plain arithmetic, such as plucked strings, drum skins and brass, and `tools/music/compose.py` writes the pieces.
- **Mistfall Gorge.** `gorge.gd` cuts the canyon, the lake and the streams into the island on a finer grid, baked by `tools/land/gorge.gd`. Each fall is a set of strands that follow the stream bed and then drop at the speed of gravity. Foam spreads on the lake where they land, and nothing about the water is solid. `monuments.gd` builds the dam, the power house, the switchyard, the cathedral and the poster boards.
- **Posters and the dam.** `sway.gd` puts each poster on the nearest clear ground beside its road and keeps trees out of its view. It also runs the job at the dam. `tools/models/posters.py` draws the sheets, and `poster.gdshader` tears and burns them.
- **Damage.** `demolition.gd` finds what a round meets, keeps up to twelve wounds for each building and brings small ones down. `walls/wounds.gdshaderinc` draws the holes, soot, broken glass and bullet pits from those wounds, so only damaged buildings cost more to draw. `blaze.gd` runs the fires and `flora/island_forest.gd` the falling trees.
- **Windows.** `walls/facade.gdshader` sets each window back into the wall and finds where your line of sight lands in a room behind the glass, so the room shifts as you move. This adds no geometry. The 16 rooms in `materials/rooms.png` are built from plain shapes by `tools/rooms/render.gd`; run it again after changing a room. Glass reflects the sky, and about half the rooms are lit at night.
- **Sky.** `heavens.gd` holds the clock, the light for each hour and the weather, and writes them to the shared values in `sky.gdshaderinc`. One shadowed light serves as the sun and then the moon, and swaps while it is dark. `lamps.gd` moves five shared lamps and three searchlights to the closest posts.
- **Trees and plants.** `tools/flora/plant.gd` plants 409,032 trees and boulders once and saves them in `flora/grove.dat`, ten bytes each. `flora/ecology.gd` says what grows in each landscape. `flora/island_forest.gd` loads them in 40 m squares, one small job per frame. Near trees are real models made from scans. Their leaf cards fold together one by one with distance while the others grow, so no model is ever swapped. Between 64 and 94 m the tree fades into a picture of itself, taken from 16 sides and 3 heights and lit by the same sun. Forests beyond the last tree are part of the ground. Water reflects the pictures only. See [how the plants are made](tools/flora/README.md).
- **Ground.** `land/land.gdshader` blends the grass, soil and rock of each landscape from eleven scans in one texture array, set in `land/soil.gd` and laid out by the map in `regions.u8`. Fields, furrows and crops share their numbers with the grass that grows on them. `land/distant.scn` holds the whole island at low detail, so mountains stay in sight up to 5.8 km away, and each far tile folds away when the full ground loads over it.
- **Grass.** `flora/meadow.gd` fills 15 m cells around the aircraft, 49 at a time. Each region has its own clump, colors, height and mix of flowers, ferns, reeds or seed stalks. Blades drop from three triangles to one with distance, and the outer ring draws fewer, wider clumps. A blast sends a wave through the grass and leaves a burnt patch.
- **World map.** `gazetteer.gd` holds the names and facts of towns, villages, landmarks and missions, and draws the pages under Places. One canvas shader draws relief, water, contours and zones from the two height maps, so borders stay sharp at every zoom. Each point belongs to the nearest site after a small warp, and `atlas.gd` repeats that rule to name a tapped spot. Roads are one mesh. The 3D view stops drawing while the map is open.
- **Beaches.** `beaches.gd` holds a list of sandy bays: the middle of the waterline, the way out to sea, half the length and a scale. On the mainland a 5 m patch of ground replaces the 20 m squares under a bay. Green below red in the vertex color marks sand for `land.gdshader`, and `tide.gdshader` rolls surf over any shallow shelf.
- **Models.** `forge.gd` shapes vehicles and small items in code: soft-edged boxes, tubes, and skins stretched over curved sections. `motor_pool.gd` and `stores.gd` describe them, `hostile_kit.gd` names them. `tools/models/bake.gd` shapes every model, with lighter versions for distance, and writes them to `models/`. `foundry.gd` loads them from there. One mesh holds the whole vehicle. A second texture coordinate marks the wheels, tracks and tank barrels, so `machine.gdshader` can move them without a skeleton. `parking.gd` chooses the level places where vehicles stand.
- **People.** `tools/cast` starts from the MakeHuman body, gives everyone a face, a build, clothes and gear, and poses them in Blender. It writes the bodies, two shared pictures and one table of bone positions for every movement to `cast/`. `person.gdshader` reads that table, so a person needs no skeleton and costs one draw call, or two with visible hair. `cast.gd` hands out the next face of a kind and plays the movements.
- **Faces up close.** `closeup.gd` gives the nearest two to four people a second, finer head and hides the light one, also when a scope brings them close. Each head is a file of its own in `cast/near/heads`, read in the background. `tools/cast/heads.py` smooths the MakeHuman head, adds eyeballs with a clear bulge, a wet line along the lower lid, lashes and locks of beard, and works out the shade in every fold. `tools/cast/complexion.py` paints skin, wrinkles, pores, stubble and brows in millimetres. In `cast/near/face.gdshader` light softens as it passes through skin, red the furthest. Faces do not blink or speak.
- **Helicopters.** `tools/aero` shapes the five helicopters and the enemy's two in Blender: a smooth or faceted hull with the windows, doors and panel lines cut into it, frames, seats, instruments, rotor heads and weapons. `coat.py` unfolds each one onto a sheet and paints joints, rivets, soot and wear, with layers from SubCraft. `airframe.gd` loads them from `craft/`, seats the crew and moves the parts. In `craft.gdshader` the paint jobs cover only the painted parts. `cockpit_glass.gdshader` is the glass: it tints what is behind it, mirrors the sky more at low angles and shows the glint of the sun. Slow rotors show whole blades and fast ones a blur.
- **Found vehicles.** `rides.gd` keeps every vehicle that stands in the world: parked cars, moored boats, whatever the player leaves and whatever an enemy crew abandons. Its table holds the handling of each kind. `rover.gd` drives them with the same code as the bought ones, using the models that were already there.
- **Roads.** `tools/roads/plan.py` turns the baked paths into `network.json`. `road_junctions.gd` finds where roads meet, stops each road short and fills the middle with one level piece with rounded corners. Each vertex holds its place across the lane, the distance to the next mouth and how that mouth is painted, so `road.gdshader` draws edge lines, stop lines and zebra crossings without decals.
- **Road surfaces.** `road_wear.gd` decides what each stretch is made of and how worn it is: setts, stones, red earth or asphalt, with holes, dips, patches and sunken edges. The mesh really dips there, so wheels feel it. `tools/roads/surfaces.py` packs the scans for `road.gdshader`.
- **Surface depth.** `depth.gdshaderinc` follows the line of sight down into the height map of a surface, so stones, bricks and rock hide what is behind them and cast small shadows. Road stones stand about 3.5 cm high. Roads, stony ground, cliffs, brick and stone walls share it. It fades out between 9 and 24 m from the eye, and the Surface depth setting chooses how many steps it takes.
- **Car windows and tyres.** The glass of a vehicle is the second surface of its model, drawn by `pane.gdshader`, and `cabins.gd` builds the seats, dashboard and wheel behind it. `tools/tyres/print.py` makes the lettering for the sidewalls.
- **Weapons.** Cannon tracers, alternating rocket pods, motor light and exhaust follow the projectile path. Impact debris, dust, spray and muzzle flashes share a batch capped at 512 particles. Rocket exhaust expands and drifts as it cools. Water impacts lift a translucent sheet that breaks into spray. The tracers and rockets use arcade trajectories. Free fire samples the terrain and sea, while automatic targeting follows the chosen emplacement. Rounds without a target stop at the first wall, trunk, crown or rock in their way.
- **Water.** A 96 × 96 moving height field solves a damped wave equation at 24 Hz. Impact impulses and the rotor disturb the same field. Land blocks waves and the outer cells damp them. Five directional swells and two layers of wind ripples add motion offshore. Their height, the surf and the white caps follow the weather, and two long rollers build up in strong wind. `swell.gd` holds the same waves for everything that floats: your boat, the harbor launch, enemy boats and ships, buoys and swimmers. Waves too short for the distant mesh fade out. Two incoming swell trains reach the shallows from different directions and at different intervals. Their height varies by wave group and by the orientation of the shore. Foam follows the stronger crests, while sheltered shores get lighter swash. Screen-space refraction displaces the seabed image. Wavelength-dependent attenuation changes the visible colour with depth. Refraction samples opaque surfaces in the current frame.
- **Shadows.** One shadowed light, the sun or the moon, casts four blended shadow cascades with soft edges. `radiance.gd` fits them to the height of the camera, so they reach 150 m from the ground and further from the air. Trees cast their shadow from a card that always faces the sun, so a whole block costs one draw. Further out the painted shade under each tree takes over. An overhead texture built from the bases of rocks, helipads and structures adds contact shade on the ground.
- **Soft corner shade.** The Mobile renderer has no ambient occlusion, so `occlusion.gdshader` adds it. It reads the depth around each pixel and darkens corners and the places where things meet the ground.
- **Sunbeams and haze.** `shafts.gdshader` bends a flat sheet into a wheel around the sun. Each of its corners samples the depth on the way to the sun, which costs far less than sampling for every pixel. Things outside the picture cannot block the beams. `treerays.gdshader` stands rays between the trees of the jungle, always in the same gaps. `mist.gdshader` adds haze that thins out with height, set for each landscape in `radiance.gd`. It also takes eight samples along each camera ray for the drifting low mist.
- **Lamps, flare and picture.** `radiance.gd` draws the glow of up to 64 lamps, headlights, fires and blasts in one batch, and light on the ground below street lamps and in front of cars. It also sets exposure, contrast, color and bloom by the hour, the weather and the shade you are in. The Ivy Beach Afternoon HDR panorama lights shaded areas and provides reflections. A cool fill, a shadowed aircraft searchlight and short-lived explosion lights illuminate the scene, and drifting clouds dim the light below them.
- **Speed.** `rush.gd` opens the view by up to eight degrees near top speed. `rush.gdshader` streaks the rim of the picture away from the point you move toward. The middle stays sharp, and the display is drawn on top.
- **Arms and guns.** `hands.gd` holds the pilot's arms and the four guns in front of the camera. Each wrist sits where the gun wants it, and the forearm, elbow and shoulder follow within the limits of a real arm. `holds.gd` stores every finger, solved against the gun by `tools/gear/holds.py`. `firearms.gd` is the table of what each gun does. `gear.gdshader` gives them a field of view of their own and squeezes their depth to the front, so walls never cut into them. Cloth and leather soak up rain. In the water `strokes.gd` moves both arms through breaststroke, front crawl or treading, at their real depth so the sea covers them, and `droplets.gd` runs water over the view. The flash of a shot lights the world with a light and the gun with a term in its own shader.
- **Scope and focus.** `optics.gdshader` reads the finished picture, before the display is drawn. Through the telescope it bends the view toward the rim, splits it into colours there, adds drops in rain and lets the sun glare on the glass. Over plain sights it softens the part of the gun close to the eye and the edges of the view. Each sample stands for one colour of light, so the fringe costs no extra reads.
- **Wheel tracks.** `ruts.gd` lays up to 720 short pieces in one batch. `ruts.gdshader` shapes the groove, the crumbled lips and the tread with light alone, and fills the groove with water as the ground gets wet. How deep a track goes depends on the landscape, the sand, the sea and the rain.
- **Rotor wash.** A projected footprint drives water displacement, foam, spray, dust, and gusts in the palms. The main footprint follows the aircraft immediately with a bounded, smoothed airflow offset. Up to eight wake packets preserve their emitted position, radius, and strength, then spread and fade in world space as the aircraft brakes or climbs. Turbulence divides the foam and spray into clumps. The flow uses the aircraft transform independently of its visual mesh.
- **Rotor blur.** The main and tail rotor shaders integrate blade coverage over a fixed simulated shutter. The blades and painted tips spread along the same angular sweep in the main camera and in water reflections. Each rotor uses a single transparent disk for the moving blades. The hub and blade roots remain opaque, and the fast-moving blade sections do not cast individual shadows.
- **Dust, spray and smoke.** The renderer integrates density inside local boxes with up to fourteen samples per pixel. The terrain height map switches the downdraft from dust to spray along shorelines. Destroyed guns emit heated smoke that drifts, expands and fades over fourteen seconds. Nearby rotor outflow bends the plume and spreads it lower to the ground. It relaxes as the aircraft leaves. These are shader approximations of fluid motion.
- **Heat haze.** Two exhaust streams and up to two nearby fires produce local screen-space shimmer. A bounded copy samples the composited scene before the HUD draws, including water and smoke. Screen-space haze approximates depth ordering near overlapping scene objects.
- **Materials.** The fuselage material adds panel seams, worn rivets, paint bands and exhaust stains. Cargo containers show faded roof paint, drainage rust, salt deposits, and polished scuffs at handling height. The helipad has broken paint, dirt, and skid residue. Leaf transmission approximates subsurface scattering. The final image uses HDR environment lighting, glow, and ACES tone mapping. Color grading uses contrast and saturation only, without a lookup table.
- **Exposed rock.** Steep island slopes blend into bedrock using terrain normals and coastal noise. The shader projects rock scans from the sides to keep the grain consistent, and layers of stone follow the height of the cliff.

## Build and test

For each release, add the newest entry to `release_notes.json` and match its version and build in the Android export preset. Run the APK verifier before distributing the build.

Install Godot 4.7.2 and matching export templates. Configure the Android SDK and JDK in Godot editor settings. The preset exports unsigned for separate signing. Keep signing keys outside this repository.

```sh
godot --headless --import
godot --headless -s test.gd
godot --headless -s test_controls.gd
godot --headless --fixed-fps 60 -s tools/settings/check.gd
godot --headless --fixed-fps 60 -s tools/beaches/check.gd
godot --headless --fixed-fps 60 -s tools/models/check.gd
godot --headless --fixed-fps 60 -s tools/life/check.gd
godot --headless -s tools/walls/check.gd
godot --headless -s tools/flora/check.gd
godot --headless --fixed-fps 60 -s tools/mayday/check.gd
godot --headless --fixed-fps 60 -s tools/demolition/check.gd
godot --headless --fixed-fps 60 -s tools/rides/check.gd
godot --headless --fixed-fps 60 -s tools/missions/check.gd
godot --headless --fixed-fps 60 -s tools/radio/check.gd
godot --headless --fixed-fps 60 -s tools/carriers/check.gd
godot --headless --fixed-fps 60 -s tools/sway/check.gd
godot --headless --fixed-fps 60 -s tools/light/check.gd
godot --headless --fixed-fps 60 -s tools/gear/check.gd
godot --headless -s tools/cast/check.gd
godot --headless --fixed-fps 60 -s tools/aero/check.gd
godot --headless --fixed-fps 60 -s tools/hamlets/check.gd
godot --headless --fixed-fps 60 -s tools/operations/check.gd
godot --headless --fixed-fps 60 -s tools/benchmark/check.gd
godot --headless -s tools/check_biomes.gd
godot --headless --export-release Android ../unsigned.apk
python normalize.py ../unsigned.apk ../normalized.apk
zipalign -P 16 -f 4 ../normalized.apk ../aligned.apk
apksigner sign --ks /path/to/keystore --out ../Tidehawk.apk ../aligned.apk
apksigner verify ../Tidehawk.apk
python verify_release.py ../Tidehawk.apk --aapt /path/to/android-sdk/build-tools/aapt
apksigner verify --verbose ../Tidehawk.apk
```

For a visual check, run `godot --audio-driver Dummy -- --capture` from the project root on a Vulkan display. The game saves eight PNGs to the parent directory covering launch, rotor wash, rocket flight, splash, ripples, gunfire, detonation and smoke. Simulation steps are fixed for these captures. Shader animation uses the render clock, so results can vary between runs.

Run `python generate.py` with NumPy and Pillow to regenerate the source maps and original effects. Run `python weapon_audio.py` with NumPy to regenerate the cannon, launch, metal impact and splash audio. Run `python tools/life/voices.py` with NumPy to regenerate the nature sounds in `sounds/`. The steps at the top of `tools/gear/make.py` build the arms, the guns and their textures in `gear/` again, `python tools/gear/rack.py gear` draws the gun pictures, and `python tools/gear/sounds.py` makes the gun sounds. Run `python tools/music/compose.py music` with NumPy, SciPy and ffmpeg to regenerate the music. After changing a line in `chatter.gd`, follow the steps at the top of `tools/radio/speak.py`. After changing a script that shapes buildings, bases, soldiers, vehicles, small items, animals or villagers, run `godot --headless --path . -s tools/models/bake.gd` to write the models in `models/` again. The model check fails until you do. After a change to the shape of the starting islands, run `tools/land/shelf.gd`, and after any change to the heights, `tools/land/distant.gd`. Run `python sea_maps.py` with NumPy and Pillow to rebuild swell.png. The red and green channels contain directional surface slopes and blue stores light concentration from a refracted ray lattice. The generated assets are checked in. For rendering changes, compare the same camera and lighting with one effect changed at a time. Target 60 fps on a mid-range Android device and record frame times during a full sortie, including shoreline hover and rocket impacts. Check touch layout, USB and Bluetooth controller reconnects, and app resume on Android hardware.

## Store release

`PRIVACY.md` is the public privacy policy. `about.gd` shows the same text in the game, with the credits and every license, and the settings check fails if the two differ. The Play Store takes an `.aab` file, made with Godot's Gradle build: the engine and the code go in the base module, and the game files in an asset pack that is installed with the app. The upload key is not in this repository and must never be added to it.

## Material credits

The weathering uses the CC0 scans below, procedural maps generated by `generate.py`, and masks authored in Godot shaders. The red cargo containers use 1K PBR maps authored in Subcraft 0.8.4 from the project’s container mesh. The blue and yellow containers use the Godot weathering shader. The wear sheet `walls/age.webp` was layered with [SubCraft](https://github.com/sparx1981/subcraft), © Aalzard and the SubCraft contributors, MIT or Apache-2.0.

The pilot's arms, and everyone in the world with their faces, hair and clothes, start from MakeHuman assets. The base mesh ships with [MPFB2](https://github.com/makehumancommunity/mpfb2), released under CC0. The finger poses start from [Handcraft](https://github.com/kevintngo/handcraft), © 2026 Kevin Ngo, MIT. The gloves, the flight suit, the watch and the four guns are modelled by the scripts in `tools/gear`, and their cloth, leather, steel, polymer and wood were layered with SubCraft. The guns are original designs and carry no maker's marks. `gear/NOTICE.txt` holds the full notices and ships with the app.

The radio voices were recorded with [Kokoro 82M](https://huggingface.co/hexgrad/Kokoro-82M), an open voice model by hexgrad under the Apache 2.0 license, run through [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx). No real person speaks. The music uses no recordings.

Poly Haven distributes the following [CC0 assets](https://polyhaven.com/license). The scans directory contains a 1K HDR panorama alongside diffuse, OpenGL normal and packed ambient occlusion, roughness and metallic maps. The runtime uses the diffuse and normal maps and the first two packed channels. The plants were reduced to a few thousand triangles each by `tools/flora/nursery.py`. The ground scans are packed by `tools/land/soils.py` and the wall and roof scans by `tools/walls/surfaces.py`. The airframe has separately tuned metallic response.

| Asset | Artist | Use |
| --- | --- | --- |
| [Ivy Beach Afternoon](https://polyhaven.com/a/ivy_beach_afternoon) | Dimitrios Savva and Jarod Guest | HDR environment lighting and reflections |
| [Coast Sand 02](https://polyhaven.com/a/coast_sand_02), [Red Dirt Mud 01](https://polyhaven.com/a/red_dirt_mud_01), [Brown Mud Leaves 01](https://polyhaven.com/a/brown_mud_leaves_01), [Dry Ground Rocks](https://polyhaven.com/a/dry_ground_rocks), [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) | Rob Tuytel | Sand and soil |
| [Aerial Grass Rock](https://polyhaven.com/a/aerial_grass_rock) | Rob Tuytel | Meadows and road shoulders |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass), [Withered Grass](https://polyhaven.com/a/withered_grass) | Charlotte Baglioni | Lawns and dry grass |
| [Mud Forest](https://polyhaven.com/a/mud_forest) | eye-candy.xyz | Delta mud |
| [Road Damaged](https://polyhaven.com/a/road_damaged) | Dimitrios Savva | Cracks and holes in the roads |
| [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08), [Patterned Cobblestone](https://polyhaven.com/a/patterned_cobblestone) | Rob Tuytel | Cobbled streets |
| [Rocky Trail](https://polyhaven.com/a/rocky_trail) | Amal Kumar | Stony tracks |
| [Cracked Concrete 02](https://polyhaven.com/a/cracked_concrete_02) | Charlotte Baglioni | Concrete slabs |
| [Coast Land Rocks 01](https://polyhaven.com/a/coast_land_rocks_01) | Rob Tuytel and Rico Cilliers | Rock |
| [Cliff Side](https://polyhaven.com/a/cliff_side) | James Ray Cock, Jenelle van Heerden and Dario Barresi | Cliffs |
| [Island Tree 01](https://polyhaven.com/a/island_tree_01), [Island Tree 02](https://polyhaven.com/a/island_tree_02), [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree), [Pine Sapling Small](https://polyhaven.com/a/pine_sapling_small), [Pachira Aquatica 01](https://polyhaven.com/a/pachira_aquatica_01), [Fern 02](https://polyhaven.com/a/fern_02), [Calathea Orbifolia 01](https://polyhaven.com/a/calathea_orbifolia_01), [Anthurium Botany 01](https://polyhaven.com/a/anthurium_botany_01), [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel and Rico Cilliers | Trees, undergrowth and grass |
| [Tree Small 02](https://polyhaven.com/a/tree_small_02), [Shrub 02](https://polyhaven.com/a/shrub_02) | Rico Cilliers | Savanna trees and scrub |
| [Searsia Lucida](https://polyhaven.com/a/searsia_lucida), [Searsia Burchellii](https://polyhaven.com/a/searsia_burchellii), [Wild Rooibos Bush](https://polyhaven.com/a/wild_rooibos_bush) | James Ray Cock and Jenelle van Heerden | Bushes |
| [Periwinkle Plant](https://polyhaven.com/a/periwinkle_plant) | Amal Kumar | Flowers |
| [Namaqualand Boulder 02](https://polyhaven.com/a/namaqualand_boulder_02) | Greg Zaal and Rico Cilliers | Boulders |
| [Namaqualand Boulder 03](https://polyhaven.com/a/namaqualand_boulder_03), [04](https://polyhaven.com/a/namaqualand_boulder_04) | Jenelle van Heerden and Dario Barresi | Boulders |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | Boulders |
| [Concrete Wall 003](https://polyhaven.com/a/concrete_wall_003) | Dimitrios Savva and Rico Cilliers | Plaster |
| [Concrete Wall 008](https://polyhaven.com/a/concrete_wall_008), [Gravel Concrete 02](https://polyhaven.com/a/gravel_concrete_02) | Dario Barresi and Charlotte Baglioni | Concrete and flat roofs |
| [Corrugated Iron 02](https://polyhaven.com/a/corrugated_iron_02) | Jenelle van Heerden and Sergej Majboroda | Iron roofs and sheds |
| [Painted Metal Shutter](https://polyhaven.com/a/painted_metal_shutter) | Dario Barresi, Rico Cilliers and Charlotte Baglioni | Shop shutters and cabins |
| [Red Brick 03](https://polyhaven.com/a/red_brick_03), [Rusty Metal 02](https://polyhaven.com/a/rusty_metal_02), [Wood Planks Grey](https://polyhaven.com/a/wood_planks_grey) | Rob Tuytel | Brick, steel plate and boards |
| [Thatch Roof Angled](https://polyhaven.com/a/thatch_roof_angled) | Rob Tuytel and Dimitrios Savva | Thatch |
| [Clay Roof Tiles 02](https://polyhaven.com/a/clay_roof_tiles_02), [Stone Block Wall](https://polyhaven.com/a/stone_block_wall) | Amal Kumar | Tiled roofs and stone walls |
| [Hangar Concrete Floor](https://polyhaven.com/a/hangar_concrete_floor) | Dimitrios Savva | Helipads |
| [Green Metal Rust](https://polyhaven.com/a/green_metal_rust) | Rob Tuytel | Aircraft paint |

For visual regression checks, run Godot from the project directory with `godot -- --capture`. The editor executable saves launch05.png, coast05.png, rocket05.png, splash05.png, ripples05.png, cannon05.png and detonation05.png in the parent directory. The Android build skips this diagnostic path.
