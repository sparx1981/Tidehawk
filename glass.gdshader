shader_type spatial;
void fragment(){
 vec3 v=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
 float edge=pow(1.-max(dot(VIEW,NORMAL),0.),3.);
 vec3 horizon=mix(vec3(.024,.034,.026),vec3(.31,.61,.79),smoothstep(-.12,.36,v.y));
 float streak=pow(max(dot(v,normalize(vec3(.4,.78,-.53))),0.),55.);
 ALBEDO=vec3(.007,.026,.037);
 EMISSION=horizon*(.14+.63*edge)+streak*vec3(.83,.96,1.);
 METALLIC=.55;
 ROUGHNESS=.092;
}
