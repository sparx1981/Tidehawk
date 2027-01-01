extends RefCounted
# What the villagers and their fishing boats look like. townsfolk.gd moves them.
const Forge=preload("res://forge.gd")
const Figures=preload("res://people.gd")
const BoatKit=preload("res://boat_kit.gd")
const LOOKS=[
 {"top":"d9cdb2","legs":"5b6470","hat":"straw","cap":"c9a45c","face":"plain","gloves":"","pads":false,"skin":"7d5537","boots":"4a3524","hold":"none","bare":true},
 {"top":"b5483a","legs":"3f4a5a","hat":"long","cap":"221a15","face":"plain","gloves":"","pads":false,"skin":"9a6b47","boots":"3a2c22","hold":"basket","bare":true},
 {"top":"3f7f86","legs":"c9b891","hat":"hair","cap":"1f1915","face":"beard","gloves":"","pads":false,"skin":"8a5d3d","boots":"2f2620","hold":"none","bare":true},
 {"top":"e0b03e","legs":"6a4a63","hat":"long","cap":"3a2417","face":"plain","gloves":"","pads":false,"skin":"b98a63","boots":"5b3b2a","hold":"none","bare":true},
 {"top":"7f9a5a","legs":"6b5a42","hat":"straw","cap":"b8924c","face":"beard","gloves":"","pads":false,"skin":"70492f","boots":"3a2c22","hold":"hoe","bare":true},
 {"top":"e6e2d6","legs":"37506b","hat":"cap","cap":"2f6f8c","face":"plain","gloves":"","pads":false,"skin":"8a5d3d","boots":"d8d2c2","hold":"rod","bare":true}]
const HULLS=["2f8f95","c8553a","d9a63a"]

static func catalogue() -> Dictionary:
 var keys=[]
 for i in LOOKS.size(): keys.append_array([[i,false],[i,true]])
 for paint in HULLS: keys.append(["boat",paint])
 return {"name":"townsfolk","keys":keys,"shape":shape,"sources":["res://forge.gd","res://people.gd","res://boat_kit.gd","res://villagers.gd"]}

static func shape(key:Array) -> RefCounted:
 var f=Forge.new()
 if key[0] is String: BoatKit.fishing(f,key[1])
 else:
  var look:Dictionary=LOOKS[key[0]].duplicate()
  if key[1]: look.hold="wave"
  Figures.build(f,look)
 return f
