shader_type spatial;
render_mode cull_disabled;
uniform float speed;
void vertex(){
 float t=UV.y;
 VERTEX.x+=t*(.105*sin(TIME*4.-t*4.)+.026*sin(TIME*9.-t*8.));
 VERTEX.z-=t*.49*speed;
 VERTEX.y+=t*(.08*sin(TIME*5.-t*6.)+.29*speed);
}
void fragment(){
 ALBEDO=mix(vec3(.72,.084,.018),vec3(1.,.55,.075),1.-smoothstep(.02,.07,min(UV.x,1.-UV.x)));
 ROUGHNESS=.76;
}
