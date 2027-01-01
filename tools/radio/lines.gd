extends SceneTree
# Writes every line with its file name for speak.py.
# Run: godot --headless --path . -s tools/radio/lines.gd -- OUT.json
const Chatter=preload("res://chatter.gd")
func _initialize():
 var list=Chatter.all().map(func(line): return {"channel":line[0],"text":line[1],"file":Chatter.voice(line[0],line[1]).get_file()})
 for line in list: if line.text.split(" ",false).size()>11: print("TOO LONG ",line.text)
 var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 file.store_string(JSON.stringify(list," "))
 print(list.size()," lines")
 quit()
