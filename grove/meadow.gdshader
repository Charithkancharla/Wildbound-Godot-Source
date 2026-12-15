shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform vec3 hero;
uniform vec3 pet;
varying vec3 world;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world=p;
 vec2 a=p.xz-hero.xz; vec2 b=p.xz-pet.xz;
 vec2 bend=a*max(0.,1.-length(a)*1.6)+b*max(0.,1.-length(b)*2.25);
 float w=sin(p.x*2.+p.z+TIME*2.)+.32*sin(p.z*4.-TIME*3.6);
 VERTEX+=inverse(mat3(MODEL_MATRIX))*(vec3(bend.x,-length(bend)*.53,bend.y)*1.6+vec3(.054,.004,.023)*w)*UV.y;
}
void fragment(){
 ALBEDO=COLOR.rgb*mix(.31,1.44,UV.y);
 ROUGHNESS=.92;
 NORMAL=VIEW_MATRIX[1].xyz;
 EMISSION=COLOR.rgb*.075*UV.y;

 vec3 loc=world;
 float north=1.-smoothstep(-17.,-7.,loc.z);
 float east=smoothstep(10.,22.,loc.x);
 float west=1.-smoothstep(-22.,-10.,loc.x);
 float l=dot(ALBEDO,vec3(.26,.61,.13));
 vec3 copper=vec3(2.11,.57,.16)*l;
 vec3 stone=vec3(.77,.59,1.19)*l;
 vec3 snow=vec3(.53,.76,1.1)*(.28+1.58*l);
 ALBEDO=mix(ALBEDO,mix(copper,stone,north),west*.91);
 ALBEDO=mix(ALBEDO,mix(ALBEDO*vec3(.42,1.14,1.68),snow,north),east*.92);
}
