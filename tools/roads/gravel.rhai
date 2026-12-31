let set=tool("project_info").texture_sets[0].name;
tool("texture_set_update", #{texture_set:set,resolution:512,add_channels:["ambient_occlusion"]});
tool("bake_mesh_maps", #{size:512,ao_samples:12,maps:["curvature","ambient_occlusion","position","world_normal"]});
let layers=[
 ["Compacted mineral base",#{base_color:"#968674",roughness:0.87,metallic:0.0},"",1.0],
 ["Mottled binder",#{base_color:"#4f4b45",roughness:0.85,height:-0.008},"Paint Old",0.59],
 ["Chipped aggregate",#{base_color:"#cbc4af",roughness:0.85,height:0.012},"Edges Scratched",0.88],
 ["Rut grime",#{base_color:"#322e2a",roughness:0.92,height:-0.019},"Dust Occlusion",0.85],
 ["Sun-bleached dust",#{base_color:"#d2b994",roughness:0.92,height:0.009},"Dust from Above",0.28],
 ["Fine tyre abrasion",#{base_color:"#786e5e",roughness:0.87,height:-0.004},"Edges Scratched",0.26]
];
for row in layers {
 let id=tool("layer_add",#{type:"fill",name:row[0],texture_set:set,fill:row[1]}).added.id;
 if row[2]!="" {
  tool("apply_smart_mask",#{layer:id,texture_set:set,name:row[2]});
  tool("layer_update",#{layer:id,texture_set:set,opacity:row[3]});
 }
}
tool("layer_add",#{type:"fill",name:"Cavities",texture_set:set,fill:#{ambient_occlusion:#{mesh_map:"ambient_occlusion"}}});
print(tool("project_save",#{path:"/tmp/road47/Aggregate.subcraft"}));
print(tool("export_textures",#{template:"Godot 4 (ORM)",dir:"/tmp/road47/maps",normal_format:"OpenGL",padding:4,height_to_normal:0.65}));
