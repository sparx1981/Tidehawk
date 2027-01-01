extends RefCounted
# Ready-made models. The scripts shape them once on the build machine and models/ holds the result.
# Shaping them at the start of the game took every core, and two cores that run the same line of
# script for the first time can crash Godot 4.7. So nothing here may use a thread.
# After a change to a script that shapes models: godot --headless --path . -s tools/models/bake.gd
const FOLDER="res://models/"

# What the models were made from. A game that is running from source notices when it has changed.
static func stamp(sources:Array) -> String:
 var text=""
 for path in sources:
  if not FileAccess.file_exists(path): return ""
  text+=FileAccess.get_md5(path)
 return text.md5_text()

static func fresh(group:String,sources:Array) -> bool:
 var path=FOLDER+group+".res"
 if not ResourceLoader.exists(path): return false
 var now=stamp(sources) if OS.has_feature("editor") else ""
 return now=="" or load(path).get_meta("stamp")==now

# Every model of a group by key, from its file or, while working on them, shaped on the spot.
static func supply(group:String,sources:Array,keys:Array,shape:Callable) -> Dictionary:
 if fresh(group,sources): return load(FOLDER+group+".res").get_meta("meshes").duplicate()
 var meshes={}
 for key in keys: meshes[key]=shape.call(key).commit()
 return meshes

static func bake(group:String,sources:Array,keys:Array,shape:Callable) -> int:
 var store=Resource.new()
 var meshes={}
 for key in keys: meshes[key]=shape.call(key).commit()
 store.set_meta("stamp",stamp(sources))
 store.set_meta("meshes",meshes)
 return ResourceSaver.save(store,FOLDER+group+".res",ResourceSaver.FLAG_COMPRESS)
