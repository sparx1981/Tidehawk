let set=tool("project_info").texture_sets[0].name;
tool("texture_set_update", #{texture_set:set,resolution:512,add_channels:["ambient_occlusion"]});
tool("bake_mesh_maps", #{size:512,ao_samples:12,maps:["curvature","ambient_occlusion","position","world_normal"]});
let layers=[
 ["Volcanic stone",#{base_color:"#766e63",roughness:0.83,metallic:0.0},"",1.0],
 ["Fissures",#{base_color:"#393830",roughness:0.96,height:-0.024},"Dust Occlusion",0.82],
 ["Mineral veins",#{base_color:"#b3a48f",roughness:0.67,height:0.012},"Edges Scratched",0.55],
 ["Weathering",#{base_color:"#504933",roughness:0.92,height:-0.04},"Paint Old",0.68],
 ["Scree",#{base_color:"#ada080",roughness:0.93,height:0.02},"Dust from Above",0.48]
];
for row in layers {
 let id=tool("layer_add",#{type:"fill",name:row[0],texture_set:set,fill:row[1]}).added.id;
 if row[2]!="" {
  tool("apply_smart_mask",#{layer:id,texture_set:set,name:row[2]});
  tool("layer_update",#{layer:id,texture_set:set,opacity:row[3]});
 }
}
tool("layer_add",#{type:"fill",name:"Cavity",texture_set:set,fill:#{ambient_occlusion:#{mesh_map:"ambient_occlusion"}}});
print(tool("project_save",#{path:"/tmp/rocks/basalt.subcraft"}));
print(tool("export_textures",#{template:"Godot 4 (ORM)",dir:"/tmp/rocks",normal_format:"OpenGL",padding:8}));
