extends RefCounted
# Every line on the radio. Each event has a speaker, a weight and a few lines to pick from.
# Weight 3 cuts in at once, 2 waits for a gap, 1 is a remark and 0 is small talk.
# Keep each line under twelve words. tools/radio/speak.py gives every one a voice, so run it after a change.
const Sidework=preload("res://sidework.gd")
const LINES={
 # ---- Warnings ----
 "missile":["pilot",3,["Missile. Do something clever.","Incoming. I would like to live, please.","That one has our name on it. Break.","Missile behind us. Now would be good."]],
 "hull":["pilot",3,["We are mostly holes now. Find a pad.","Half the warning lights are on. The rest broke.","Critical damage. Land before gravity decides for us."]],
 "fuel":["pilot",3,["Fuel is low. Gliding is not our strong suit.","We are running on fumes and optimism.","Low fuel. Find a pad, or a soft tree."]],
 "fuel_last":["hq",3,["Do not park it in a swamp. We have no winch.","Your tank is empty. Your file is not."]],
 "locked":["pilot",3,["They are aiming at us. Lower, please.","We are very high and very visible. Go low."]],
 # ---- The co-pilot ----
 "dodged":["pilot",1,["It missed. I never doubted you. Much.","Missile gone. I have aged ten years.","Lovely. Let us never do that again."]],
 "bump":["pilot",1,["That was solid. Most things are.","I felt that. So did the paint.","Please stop hugging the scenery.","We are not a lawnmower."]],
 "overkill":["pilot",1,["Bit excessive. I suppose he is very dead now.","One man, one rocket. Generous.","There was somebody there. Now there is weather."]],
 "empty":["pilot",1,["No rockets left. We could throw the manual.","Racks are empty. Harsh language it is."]],
 "landed":["pilot",1,["Down in one piece. I am as surprised as you.","Nice landing. I only screamed on the inside."]],
 "on_foot":["pilot",1,["Stretch your legs. I will guard the seat.","Take the rifle. And do come back.","I will keep the engine warm. And the door locked."]],
 "aboard":["pilot",1,["Welcome back. You smell of trouble.","Seat belt. Yes, now we care about safety."]],
 "car":["pilot",1,["Four wheels. How humble of us.","So we drive now. My flying licence is weeping."]],
 "boat":["pilot",1,["A boat. At least this one is meant to be wet.","I get seasick. I should have mentioned that."]],
 "tank":["pilot",1,["A tank. Finally, something subtle.","Can we keep it? It hardly eats anything."]],
 "night":["pilot",0,["The sun is gone. So is my view.","Night time. Try to avoid the large dark things."]],
 "storm":["pilot",0,["Storm coming. Perfect weather for a metal box.","Lightning. And we are the tallest thing here."]],
 "quiet":["pilot",0,["Quiet, is it not? I give it two minutes.","Nice view. Shame about the war.","If anyone asks, this is a routine patrol.","I packed sandwiches. We are not stopping, are we?","Left, right, it is all coconuts from here."]],
 # ---- Headquarters ----
 "freed":["hq",2,["Site freed. I will find somebody to run it.","That area is ours. Please leave some of it standing.","Well done. The repair bill is already on my desk.","Another site freed. I have run out of flags."]],
 "all_freed":["hq",2,["Every site is free. I may take a day off."]],
 "convoy":["hq",2,["Convoy stopped. I will file it under road works.","No deliveries for them today. Nice work."]],
 "patrol":["hq",2,["Patrol sunk. The fish have new furniture."]],
 "recorder":["hq",2,["Recorder received. Somebody finally gets an answer.","Flight recorder recovered. Thank you. I mean that."]],
 "crate":["hq",2,["The smugglers lost a crate. I have seen nothing."]],
 "reinforced":["hq",2,["They are sending more people. You are popular.","Reinforcements on the way. Finish up or move along."]],
 "lost":["hq",2,["Aircraft lost. I have a form for that.","That helicopter was nearly paid off.","New aircraft ready. Sign here. And here."]],
 "home":["hq",0,["Welcome home. Do not touch the good coffee.","Back again. The mechanics have started praying."]],
 # Jobs inside the walled bases. The name of the base takes the place of %s.
 "offer/power":["hq",2,["%s runs on two generators. Blow up both."]],
 "offer/plans":["hq",2,["%s has plans we want. Borrow them. Forever."]],
 "offer/prisoners":["hq",2,["%s holds two of ours. Bring them home."]],
 "near/power":["hq",2,["%s is right there. Two generators. Blow up both."]],
 "near/plans":["hq",2,["%s is right there. Plans in the tent. Borrow them."]],
 "near/prisoners":["hq",2,["%s is right there. Two of ours in a cage."]],
 "left":["hq",2,["You left %s half done. We can try again."]],
 "blown":["hq",3,["Lights out at %s. Now leave, please."]],
 "concrete":["hq",3,["That concrete laughs at rockets. Go in on foot."]],
 "seen":["hq",3,["They have seen you. Carry on, only faster."]],
 "one_charge":["hq",3,["One down. There is another generator in there."]],
 "both_charges":["hq",3,["Both charges set. Kindly be somewhere else."]],
 "plans_taken":["hq",3,["You have the plans. Leave as if nothing happened."]],
 "cage_open":["hq",3,["They will follow you. Get them to a seat."]],
 "done_hidden":["hq",3,["Nobody saw a thing. I am almost impressed."]],
 "done_seen":["hq",3,["Loud, but done. I will handle the paperwork."]],
 # The edge of the map.
 "edge":["hq",3,["You are leaving the islands. The blockade shoots at anything.","That way is only water and very angry ships. Turn back."]],
 "edge_fire":["pilot",3,["They meant it. Turn us around, please.","Missile from the sea. I said left. Any left."]],
 "edge_back":["pilot",1,["Back on the map. I have missed the palm trees."]],
 # The dam and the posters.
 "dam_near":["hq",2,["That dam lights Ironclad Pass. Break the three transformers.","Nice waterfall. Ignore it. The transformers are on the left."]],
 "dam_done":["hq",3,["The pass is dark. I hope nobody was in the lift."]],
 "board_near":["hq",2,["That poster is about us. It is not flattering. Remove it."]],
 "board":["hq",2,["Poster down. It was bad art anyway.","One poster less. Somebody in there is losing faith.","Gone. I never liked that shade of red."]],
 "boards_gone":["hq",3,["Every poster is gone. The island looks better already."]],
 # ---- The enemy ----
 "alarm":["enemy",1,["Helicopter! Why is it always my shift?","Contact! Somebody wake the commander. Not me.","Alarm! This is not a drill. Is it a drill?","He is here! Where is the manual?"]],
 "intruder":["enemy",1,["Intruder! Check the fence. No, you check the fence.","Somebody is in here! It is not Miguel!"]],
 "depot":["enemy",1,["Who locked the ammo shed? Never mind. It is in orbit.","The fuel is gone. The truck is gone. I am going."]],
 "mast":["enemy",1,["Our radio mast just fell on my car.","Hello? Hello? I think the antenna is lying down."]],
 "tower":["enemy",1,["The tower is down. I was only at lunch!"]],
 "armor":["enemy",1,["That was our good tank!","We had one tank. One!"]],
 "losing":["enemy",1,["I joined for the dental plan. Not for this.","Hold the line! Where did the line go?","Stop shooting the truck! I still owe money on it!"]],
 "site_lost":["enemy",1,["We lost the base. Who is telling the general?","Everybody out! Leave the coffee machine. No, take it!"]],
 "got_him":["enemy",1,["We got him! Somebody write down that it was me!"]],
 "board_lost":["enemy",1,["They shot the poster! I was in that poster!","Order is no longer above all. Order is on the ground."]],
 "dark":["enemy",1,["Who turned off the lights? Miguel?"]],
 "cage_empty":["enemy",1,["The cage is empty. I only went for a snack."]],
 "plans_gone":["enemy",1,["Has anyone seen the plans? They were right here."]],
 "idle_guard":["enemy",0,["Night shift again. I never see the sun.","Join the army, see the world. This is a fence.","If anyone asks, the truck was always like that.","Did you hear something? No? Good. Me neither."]],
 # ---- Radio Pelican ----
 "hello":["pirate",0,["This is Radio Pelican, live from a place I cannot say.","My lawyer says I am not on the air. Hello, everybody!"]],
 "gossip":["pirate",0,["Today will be hot, with a chance of helicopter.","Silt Basin elected a goat as mayor. Best one yet.","General Moreno says he is winning. He says he is tall.",
  "Lost: one army truck. If found, please keep it!","We found one army boot. It is still warm.","Coconut prices are up. Soldier prices are down.",
  "To the pilot near my antenna: my grandmother says wave back.","Fishing report: many fish, one submarine. Do not eat the submarine.",
  "A crocodile is on the road. It has right of way.","Traffic is light today. Mostly because it is on fire.","Somebody up there is very angry. I like them.",
  "The army denies losing a boat. The boat also denies it.","Free kittens at the harbour. Soon, the whole harbour is free!","I had a sponsor. Then you blew up his warehouse."]],
 "gossip_night":["pirate",0,["Good night, island. Lock your doors. Hide your generators.","It is late. If you hear dogs, those are not dogs."]],
 "gossip_rain":["pirate",0,["It is raining. The roof of this studio is a suggestion."]],
 "gossip_few":["pirate",0,["A few bases have fallen. Somebody is having fun."]],
 "gossip_half":["pirate",0,["Half the island is free. The other half wants a refund."]],
 "gossip_all":["pirate",0,["The island is free! Now what do I complain about?"]],
 "gossip_lost":["pirate",0,["A helicopter fell from the sky. Ten points for style."]],
 "song":["pirate",0,["Here is a song my uncle wrote. He is sorry.","Turn it up! The army hates this one.","This song is for the fuel depot. We miss you."]]
}
const SPEAKERS=["hq","pilot","enemy","pirate"]

# The names that may fill in for %s.
static func names(event:String) -> Array:
 var list=[]
 for job in Sidework.BASES:
  if event=="left" or event.ends_with("/"+job.work) or event=="blown" and job.work=="power": list.append(job.name)
 return list

# Everything anybody can ever say: [channel,text].
static func all() -> Array:
 var list=[]
 for event in LINES:
  for text in LINES[event][2]:
   if "%s" in text: for name in names(event): list.append([LINES[event][0],text%name])
   else: list.append([LINES[event][0],text])
 return list

# The voice of a line is a file named after its words.
static func voice(channel:String,text:String) -> String: return "res://radio/%s.ogg"%(channel+"|"+text).md5_text().left(12)
