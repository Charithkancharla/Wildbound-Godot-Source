shader_type spatial;
render_mode cull_disabled;
uniform float speed;
varying vec2 st;
void vertex(){
 st=vec2(VERTEX.x,-VERTEX.y);
 VERTEX.y*=.85;
 float amount=smoothstep(.04,1.06,st.y);
 VERTEX.z-=amount*(.05+.22*speed+0.052*sin(st.x*23.+.64*sin(TIME*4.))+(.027+.078*speed)*sin(st.y*5.-TIME*5.5+st.x*3.));
 VERTEX.x+=amount*.073*sin(TIME*4.+st.y*3.);
}
void fragment(){
 vec2 p=vec2(abs(st.x),st.y);
 float f=sin(st.x*56.+.8*sin(st.y*4.+TIME*3.));
 float trim=abs(p.y-1.019+.16*p.x);
 vec3 cloth=mix(vec3(.009,.026,.05),vec3(.012,.176,.149),smoothstep(1.05,.04,p.y))*(.86+.12*f+.05*sin(st.x*180.));
 float band=1.-smoothstep(.008,.012,trim);
 band+=1.-smoothstep(.002,.006,abs(trim-.039));
 float crest=abs(length(vec2(p.x,p.y-.477))-.162);
 float kite=abs(p.x+.48*abs(p.y-.473)-.112);
 float gold=max(max(band,1.-smoothstep(.005,.009,kite)),1.-smoothstep(.003,.007,crest));
 gold=max(gold,1.-smoothstep(.002,.009,p.x+abs(p.y-.47)*.5-.037));
 if(p.y<.2 || p.y>.77)gold=max(band,0.);
 ALBEDO=mix(cloth,vec3(.89,.47,.097),gold);
 EMISSION=gold*vec3(.32,.12,.03);
 ROUGHNESS=.7;
}
