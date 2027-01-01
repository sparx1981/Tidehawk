extends RefCounted
# The villagers' fishing boats. townsfolk.gd moves them, and the people are in cast.gd.
const Forge=preload("res://forge.gd")
const BoatKit=preload("res://boat_kit.gd")
const HULLS=["2f8f95","c8553a","d9a63a"]

static func catalogue() -> Dictionary:
 var keys=[]
 for paint in HULLS: keys.append(["boat",paint])
 return {"name":"townsfolk","keys":keys,"shape":shape,"sources":["res://forge.gd","res://boat_kit.gd","res://villagers.gd"]}

static func shape(key:Array) -> RefCounted:
 var f=Forge.new()
 BoatKit.fishing(f,key[1])
 return f
