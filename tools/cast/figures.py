# Who is on the island. Every entry is one person: sex, age, build, face, clothes, gear and what they hold.
SIZE=.87                                # People are a little smaller here than in life, like everything they use.
LIGHT={"caucasian":.55,"african":.15,"asian":.30};BROWN={"caucasian":.4,"african":.4,"asian":.2};DARK={"african":.9,"caucasian":.1};EAST={"asian":.75,"caucasian":.25}
#        sex, age, muscle, weight, tall, roots, skin, eyes
BUILD={
 "a":(1.,.12,.66,.50,1.78,BROWN,"m1","brown"),"b":(1.,.10,.72,.46,1.83,DARK,"m2","brown"),"c":(1.,.14,.58,.52,1.73,EAST,"m3","brown"),
 "d":(1.,.36,.62,.64,1.80,BROWN,"m4","brownlight"),"e":(1.,.34,.68,.60,1.76,DARK,"m5","brown"),"f":(1.,.66,.42,.50,1.71,BROWN,"m6","brown"),"g":(1.,.38,.55,.68,1.82,LIGHT,"m7","green"),
 "h":(1.,.20,.92,.70,1.88,LIGHT,"m7","brownlight"),"i":(1.,.16,.86,.62,1.86,DARK,"m2","brown"),
 "p":(0.,.12,.58,.48,1.69,BROWN,"f1","brownlight"),"q":(0.,.14,.60,.50,1.71,DARK,"f2","brown"),"r":(0.,.10,.54,.46,1.65,EAST,"f3","brown"),
 "s":(0.,.38,.50,.62,1.67,DARK,"f4","brown"),
 "k":(0.,.44,.58,.52,1.76,LIGHT,"f1","brownlight"),"m":(1.,.58,.56,.66,1.84,BROWN,"m4","brown"),"n":(1.,.62,.50,.74,1.61,BROWN,"m6","brownlight"),"v":(1.,.46,.50,.44,1.86,LIGHT,"m7","green"),
 "t":(0.,.66,.38,.58,1.62,BROWN,"f5","brown"),"u":(0.,.16,.72,.56,1.74,LIGHT,"f1","green"),
}
def who(build,face,wear,**more):
    sex,age,muscle,weight,tall,roots,skin,eyes=BUILD[build];return dict(dict(tan="72695f" if skin in ("m3","m7","f1","f3") else "808080",sex=sex,age=age,muscle=muscle,weight=weight,tall=tall+((face*37)%7-3)*.006,roots=roots,skin=skin,eyes=eyes,face=face,wear=wear),**more)
def fatigues(top,legs,boots="4d443a"): return [("fatigues",{"top":top,"legs":legs},2500),("boots",{"*":boots},420)]
def jacket(top,shirt,legs,boots="4d443a"): return [("jacket",{"top":top,"shirt":shirt,"legs":legs},2400),("boots",{"*":boots},420)]
def combat(top,legs,boots="3c3a36"): return [("polo",{"top":top,"trim":"202020"},900),("cargo",{"*":legs},392),("boots",{"*":boots},420)]
GRIPS=("under","trigger");RUST="7a4230"
BLACK="17120f";BROWN_HAIR="33231a"

def rifleman(b,f,top="6a5a45",legs="594d3c",scarf="a14c33",cover="3a332b",hat=("steel",RUST),**k): return who(b,f,fatigues(top,legs),hands=GRIPS,hold="rifle",gloves="3a3128",gear=[("vest","5c4a33"),("belt",),("balaclava",cover)]+([("scarf",scarf)] if scarf else []),hat=hat,**k)
PEOPLE={
 "rifleman":[rifleman("a",1),rifleman("b",2,"70614a","5a4f3e","8f4430","2f2a25"),rifleman("p",3,"665a44","5f523e","b25a3c"),
  who("d",4,jacket("6f6048","4a4034","594d3c"),hands=GRIPS,hold="rifle",gear=[("vest","5c4a33"),("belt",)],hat=("steel",RUST),gloves="3a3128")],
 "skirmisher":[who("c",5,jacket("9a8862","6a5a42","7d6c4c","6b5a44"),hands=GRIPS,hold="short",gear=[("belt","4c4331"),("bandolier","4c4331"),("goggles",-.02,.020)],hat=("hood","7c6544"),gloves="4a3c2c"),
  who("r",6,fatigues("a4916a","806f50","6b5a44"),hands=GRIPS,hold="short",gear=[("belt","4c4331"),("pouch_row","57492f"),("goggles",-.02,.020)],hat=("hood","8a7350"),gloves="4a3c2c"),
  who("b",7,fatigues("8d7d5b","756546","5f5040"),hands=GRIPS,hold="short",gear=[("belt","4c4331"),("bandolier","3c352a"),("scarf","c2a875"),("goggles",-.02,.018)],hair=("crop",BLACK))],
 "rocketeer":[who("e",8,fatigues("585640","4b4a38"),hands=GRIPS,hold="launcher",gloves="2f2a22",gear=[("vest","6b4a30",None,2),("belt",),("pack","rucksack","57593a")],hat=("steel",RUST)),
  who("h",9,fatigues("5c5a44","4f4d3a"),hands=GRIPS,hold="launcher",gloves="2f2a22",gear=[("vest","5f4630",None,2),("belt",),("pack","rucksack","5d5c3c"),("scarf","6d6a4a")],hat=("steel",RUST)),
  who("u",10,fatigues("54523c","474634"),hands=GRIPS,hold="launcher",gloves="2f2a22",gear=[("vest","6b4a30",None,2),("belt",),("pack","rucksack","57593a")],hat=("steel",RUST),hair=("tail",BROWN_HAIR))],
 "gunner":[who("h",11,fatigues("45433f","3b3a36"),hands=GRIPS,hold="mg",gloves="201e1b",gear=[("vest","55524a","6a655a",0,True,True),("belt","2b2924"),("bandolier",),("balaclava","2a2826")],hat=("steel","3b3934")),
  who("i",12,combat("4a4842","3b3a36"),hands=GRIPS,hold="mg",gloves="201e1b",gear=[("vest","55524a","6a655a",0,True,True),("belt","2b2924"),("bandolier",)],hat=("steel","3b3934"))],
 "incendiary":[who("a",13,fatigues("7a4328","5f3825"),hands=GRIPS,hold="flamer",gloves="26221d",gear=[("vest","3a342c",None,2),("gasmask",),("pack","tanks","c8702a")],hat=("steel","b9782c")),
  who("u",14,fatigues("804829","64391f"),hands=GRIPS,hold="flamer",gloves="26221d",gear=[("vest","3a342c",None,2),("gasmask",),("pack","tanks","c8702a")],hat=("steel","b9782c"))],
 "comms":[who("c",15,fatigues("5f6a52","525a45"),hands=("loose","grip"),hold="radio",gear=[("vest","454b38",None,2),("belt",),("pack","radio","4e5338")],hat=("cap","a3946a"),hair=("crop",BLACK)),
  who("q",16,fatigues("636e55","565e48"),hands=("loose","grip"),hold="radio",gear=[("vest","454b38",None,2),("belt",),("pack","radio","4e5338")],hat=("cap","a3946a"),hair=("wedge",BLACK))],
 "medic":[who("p",17,fatigues("9a9b8a","7f806f"),hands=("loose","fist"),hold="kit",gear=[("vest","c9c7b8","a9a796",2),("belt",),("pack","medic","dedccf")],hat=("steel","d9d7ca",True),hair=("wedge",BROWN_HAIR)),
  who("e",18,fatigues("94958a","7a7b6b"),hands=("loose","fist"),hold="kit",gear=[("vest","c9c7b8","a9a796",2),("belt",),("pack","medic","dedccf")],hat=("steel","d9d7ca",True))],
 "elite":[who("i",19,fatigues("2a2e31","24282a","26272a"),hands=GRIPS,hold="carbine",gloves="17191a",gear=[("vest","1b1e20","33393c",3,True,True),("belt","15171a"),("balaclava","202224"),("pack","light","2b2e2f")],hat=("tactical","1f2325","4a1c12")),
  who("u",20,fatigues("2c3033","24282a","26272a"),hands=GRIPS,hold="carbine",gloves="17191a",gear=[("vest","1b1e20","33393c",3,True,True),("belt","15171a"),("balaclava","202224"),("pack","light","2b2e2f")],hat=("tactical","1f2325","4a1c12")),
  who("g",21,combat("2a2e31","24282a","26272a"),hands=GRIPS,hold="carbine",gloves="17191a",gear=[("vest","1b1e20","33393c",3,True,True),("belt","15171a"),("balaclava","202224"),("pack","light","2b2e2f")],hat=("tactical","1f2325","4a1c12"))],
 "berserker":[who("h",22,[("shirt",{"top":"84301f"},760),("cargo",{"*":"2e2a27"},392),("boots",{"*":"3a2f26"},420)],hands=GRIPS,hold="shotgun",gloves="2b2320",gear=[("bandolier","2c241c"),("belt","241e18"),("pack","axe","3a2c22"),("scarf","2a2624")],hair=("short",BLACK)),
  who("q",23,[("shirt",{"top":"7c2c1e"},760),("cargo",{"*":"34302b"},392),("boots",{"*":"3a2f26"},420)],hands=GRIPS,hold="shotgun",gloves="2b2320",gear=[("bandolier","2c241c"),("belt","241e18"),("pack","axe","3a2c22")],hair=("afro",BLACK))],
 "spotter":[who("g",24,jacket("66703f","4a4c34","565f38"),hands=("grip","grip"),hold="glasses",gear=[("belt",),("pack","rucksack","5b6038")],hat=("cap","4f5630")),
  who("r",25,fatigues("6b7544","5a633b"),hands=("grip","grip"),hold="glasses",gear=[("vest","454c2c",None,2),("belt",),("pack","rucksack","5b6038")],hat=("cap","4f5630"),hair=("tail",BLACK))],
 "crewman":[who("c",28,fatigues("6a5a45","594d3c"),hands=("grip","grip"),gloves="3a3128",gear=[("vest","5c4a33",None,2),("belt",),("goggles",-.02,.020)],hat=("steel",RUST),acts=("gunner",)),
  who("b",29,fatigues("6f6048","5a4f3e"),hands=("grip","grip"),gloves="3a3128",gear=[("vest","5c4a33",None,2),("belt",),("balaclava","2f2a25")],hat=("steel",RUST),acts=("gunner",))],
 "warder":[rifleman("e",26,"5d4f42","51463a",None,"2c2723"),rifleman("g",27,"5d4f42","51463a",None,"342d27")],
}
# Officers talk when they are caught. The commanders of the four regions, and the general.
def officer(b,f,top,legs,hat,**k): return who(b,f,jacket(top,"b9b096",legs,"2b241e"),**dict(dict(hands=GRIPS,hold="short",gloves="2b2520",gear=[("belt","2a211a")],hat=hat,acts=("surrender",)),**k))
LEADERS={
 "officer":[officer("d",71,"6f6446","5a5038",("peaked","6f6446","7a2f22")),officer("q",72,"56604a","474f3c",("beret","7a2f22"),hair=("wedge",BLACK)),
  officer("g",73,"5b5f63","45494d",("peaked","5b5f63","7a2f22")),officer("r",74,"3b3f46","2e3137",("beret","1f2226"),hair=("bob",BLACK))],
 "chief":[who("k",75,jacket("a08a55","e0d3b0","5a4a32","3a2a1e"),hands=GRIPS,hold="shotgun",gloves="5a4029",gear=[("belt","3a2a1e"),("scarf","9a3b26")],hat=("straw","c9a45c"),hair=("tail","4a3018"),acts=("surrender",)),
  who("m",76,jacket("2f3f4f","d8d4c8","39424c","1d1b19"),hands=GRIPS,hold="short",gloves="26221d",gear=[("belt","1f1b17")],hat=("peaked","e6e2d6","1f2c3a"),hair=("short","6b6762"),acts=("surrender",)),
  who("u",77,fatigues("5a5f52","5a5f52","26221e"),hands=GRIPS,hold="carbine",gloves="2b2a26",gear=[("harness","2f3229"),("scarf","c8b48a")],hat=("beret","2a3b52"),hair=("sleek","2b1c12"),acts=("surrender",)),
  who("v",78,jacket("26282c","8a1f1a","24262a","161514"),hands=GRIPS,hold="short",gloves="151515",gear=[("belt","171513")],hair=("sleek","8f8b86"),acts=("surrender",)),
  who("n",79,jacket("7d2a22","efe6cf","e6dcc2","15120f"),hands=GRIPS,hold="short",gloves="ece6d8",gear=[("belt","c69a3d"),("medals",2)],hat=("peaked","7d2a22","c69a3d"),hair=("short","3a2a20"),acts=("surrender",))],
}
GREEN="54603f";OLIVE="4a5538";KIT="454f31"
def soldier(b,f,**k): return who(b,f,fatigues(GREEN,OLIVE),hands=GRIPS,hold="carbine",gloves="33301f",**dict(dict(gear=[("vest",KIT,"3d462b"),("belt","2f301f")],hat=("tactical","3a4530",None),acts=("bench","bench_ready")),**k))
def pilot(b,f,tone="d8d4c6",mark="c8582c",**k): return who(b,f,fatigues("566044","566044"),hands=("grip","grip"),gloves="4a4a36",gear=[("harness","39422a")],hat=("flight",tone,"15120f",mark),acts=("pilot","drive"),**k)
FRIENDS={
 "driver":[who("a",31,fatigues(GREEN,OLIVE),hands=("grip","grip"),gloves="33301f",gear=[("vest","c4602e","a84f28",2,False),("belt","2f301f"),("goggles",-.02,.020)],hat=("tactical","3a4530",None,False),acts=("steer","drive")),
  who("q",32,fatigues(GREEN,OLIVE),hands=("grip","grip"),gloves="33301f",gear=[("vest","c4602e","a84f28",2,False),("belt","2f301f"),("goggles",-.02,.020)],hat=("tactical","3a4530",None,False),acts=("steer","drive"))],
 "rider":[who("c",33,fatigues(GREEN,OLIVE),hands=("grip","grip"),gloves="33301f",gear=[("vest",KIT,"39422a",2,False),("goggles",-.02,.020)],hat=("tactical","3a4530",None,False),acts=("ride:trail","ride:ski"))],
 "mate":[who("b",34,fatigues(GREEN,OLIVE),hands=("grip","grip"),gloves="33301f",gear=[("vest",KIT,"3d462b",2),("belt","2f301f")],hat=("flight","4a5438","15120f",None),acts=("kneel","gunner")),
  who("p",35,fatigues(GREEN,OLIVE),hands=("grip","grip"),gloves="33301f",gear=[("vest",KIT,"3d462b",2),("belt","2f301f")],hat=("flight","4a5438","15120f",None),acts=("kneel","gunner"))],
 "castaway":[who("a",36,[("tee",{"top":"ea7933","legs":"4a5568"},2000),("shoes",{"*":"808080"},360)],hair=("short",BROWN_HAIR),acts=("wave",)),
  who("q",37,[("shirt",{"top":"ea7933"},760),("cargo",{"*":"5b6068"},392),("shoes",{"*":"808080"},360)],hair=("wedge",BLACK),acts=("wave",))],
 "stray":[who("e",38,fatigues("ea7933","d86a2a","4a3c30"),hair=("crop",BLACK),acts=("bench","wave")),who("s",39,fatigues("e6742f","d2662a","4a3c30"),hair=("wedge",BLACK),acts=("bench","wave")),who("g",40,fatigues("ea7933","d86a2a","4a3c30"),hair=("sleek","4a3422"),acts=("bench","wave"))],
 "ranger":[who("d",41,jacket("d87436","c9b891",OLIVE,"5a4634"),hat=("cap","3b4e47"),acts=("wave",)),who("p",42,jacket("d87436","c9b891",OLIVE,"5a4634"),hat=("cap","3b4e47"),hair=("tail",BROWN_HAIR),acts=("wave",))],
 "soldier":[soldier("a",43),soldier("b",44),soldier("u",45,gear=[("vest",KIT,"3d462b"),("belt","2f301f"),("scarf","6a6f4c")]),soldier("c",46)],
 "pilot":[pilot("d",47),pilot("p",48,"3d4634","8a8f6c"),pilot("b",49,"2b2e30","b23a24")],
}
def jeans(top,legs): return ("tee",{"top":top,"legs":legs},2000)
SHOES=("shoes",{"*":"808080"},360);BOOTS=("boots",{"*":"7a6248"},420)
VILLAGERS={
 "walker":[who("f",51,[("overalls",{"top":"566a7c","shirt":"d9cdb2","trim":"8a8d90"},2100),BOOTS],hat=("straw","c9a45c"),hair=("short","8d8a86"),acts=("wave",)),
  who("a",52,[("fatigues",{"top":"d9d2bf","legs":"5b6470"},2500),SHOES],hat=("straw","bf9a58"),acts=("wave",)),who("g",53,[("polo",{"top":"6f8f9a","trim":"ffffff"},900),("cargo",{"*":"6e634e"},392),SHOES],hair=("sleek","3b2a1c"),acts=("wave",))],
 "market":[who("s",54,[("shirt",{"top":"b5483a"},760),("skirt",{"*":"3f6b74"},1900),("flats",{"*":"5b3b2a"},420)],hold="basket",hair=("wedge",BLACK),acts=("wave",)),
  who("p",55,[("dress",{"*":"808080"},2600),("flats",{"*":"9a5a3a"},420)],hold="basket",hair=("tail",BROWN_HAIR),acts=("wave",)),who("t",56,[("blouse",{"top":"8f5a86","legs":"54484a"},1900),("flats",{"*":"4a3a30"},420)],hold="basket",hair=("wedge","a8a39c"),acts=("wave",))],
 "man":[who("e",57,[jeans("3f7f86","566072"),SHOES],hair=("crop",BLACK),acts=("wave",)),who("b",58,[("fatigues",{"top":"c8553a","legs":"4b4f56"},2500),SHOES],hair=("crop",BLACK),acts=("wave",)),
  who("d",59,[("jacket",{"top":"6c6f5a","shirt":"d8cfb8","legs":"4d5a6c"},2400),BOOTS],hat=("cap","3f5a72"),acts=("wave",))],
 "woman":[who("q",60,[("shirt",{"top":"e0b03e"},760),("cargo",{"*":"6a4a63"},392),("flats",{"*":"5b3b2a"},420)],hair=("afro",BLACK),acts=("wave",)),who("r",61,[("blouse",{"top":"7fb0a8","legs":"c9bda0"},1900),("flats",{"*":"6a4a3a"},420)],hair=("bob",BLACK),acts=("wave",)),
  who("u",62,[("shirt",{"top":"d8d8d0"},760),("skirt",{"*":"7d4a3a"},1900),("flats",{"*":"6a4a3a"},420)],hair=("long",BROWN_HAIR),acts=("wave",))],
 "farmhand":[who("d",63,[("overalls",{"top":"6b5a42","shirt":"8f9a6a","trim":"8a8d90"},2100),BOOTS],hold="hoe",hands=("grip","grip"),hat=("straw","b8924c"),acts=("wave","dig")),
  who("s",64,[("fatigues",{"top":"a8614a","legs":"5d5646"},2500),BOOTS],hold="hoe",hands=("grip","grip"),hat=("straw","c9a45c"),hair=("wedge",BLACK),acts=("wave","dig"))],
 "fisher":[who("f",65,[("polo",{"top":"e6e2d6","trim":"37506b"},900),("cargo",{"*":"37506b"},392),BOOTS],hold="rod",hands=("grip","grip"),hat=("cap","2f6f8c"),hair=("short","98948e"),acts=("wave",)),
  who("c",66,[jeans("d0784a","4b5a6a"),SHOES],hold="rod",hands=("grip","grip"),hat=("straw","bfa05e"),acts=("wave",))],
}
def everyone():
    for group in (PEOPLE,FRIENDS,VILLAGERS,LEADERS):
        for name,all_ in group.items():
            for k,spec in enumerate(all_): yield f"{name}:{k}",spec
