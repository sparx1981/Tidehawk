let set=tool("project_info").texture_sets[0].name;
tool("texture_set_update", #{texture_set:set,resolution:512,add_channels:["ambient_occlusion"]});
tool("bake_mesh_maps", #{size:512,ao_samples:12,maps:["curvature","ambient_occlusion","position","world_normal"]});
let layers=[
 ["Fibrous base",#{base_color:"#ad9e7b",roughness:0.77,metallic:0.0},"",1.0],
 ["Chlorophyll variation",#{base_color:"#677442",roughness:0.85,height:-0.008},"Paint Old",0.59],
 ["Cork and raised veins",#{base_color:"#edd695",roughness:0.57,height:0.025},"Edges Scratched",0.88],
 ["Damp seams",#{base_color:"#423c2a",roughness:0.92,height:-0.019},"Dust Occlusion",0.85],
 ["Bleached fibres",#{base_color:"#dacf8e",roughness:0.68,height:0.009},"Dust from Above",0.34]
];
for row in layers {
 let id=tool("layer_add",#{type:"fill",name:row[0],texture_set:set,fill:row[1]}).added.id;
 if row[2]!="" {
  tool("apply_smart_mask",#{layer:id,texture_set:set,name:row[2]});
  tool("layer_update",#{layer:id,texture_set:set,opacity:row[3]});
 }
}
tool("layer_add",#{type:"fill",name:"Cavities",texture_set:set,fill:#{ambient_occlusion:#{mesh_map:"ambient_occlusion"}}});
print(tool("project_save",#{path:"/tmp/patina38/Botany.subcraft"}));
print(tool("export_textures",#{template:"Godot 4 (ORM)",dir:"/tmp/patina38/maps",normal_format:"OpenGL",padding:4,height_to_normal:0.65}));
