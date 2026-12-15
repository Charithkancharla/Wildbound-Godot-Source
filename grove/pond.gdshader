shader_type spatial;
void vertex(){
 VERTEX.y+=.055*sin(VERTEX.x*2.+TIME*1.6)*cos(VERTEX.z*3.+TIME);
}
void fragment(){
 float a=sin(UV.x*140.+TIME*1.5+sin(UV.y*36.0+TIME)*4.)*cos(UV.y*104.+TIME*1.3);
 ALBEDO=mix(vec3(.016,.31,.38),vec3(.53,.94,.93),smoothstep(.68,1.,a));
 METALLIC=.13;
 ROUGHNESS=.21;
}
