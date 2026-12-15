shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform sampler2D leaf: source_color,filter_linear_mipmap;
uniform sampler2D cut: filter_linear_mipmap;
uniform vec3 hero=vec3(0.0);
uniform vec3 pet=vec3(0.0);
uniform bool canopy=false;
uniform bool needles=false;
varying vec3 world;
void vertex(){
 vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 world=p;
 float t=TIME*1.55;
 float wind=sin(dot(p.xz,vec2(.74,.41))+t)+.4*cos(t*2.3+p.z*2.4);
 vec2 d=p.xz-hero.xz;
 vec2 e=p.xz-pet.xz;
 vec2 brush=d*max(0.,1.-length(d)*1.4)+e*max(0.,1.-length(e)*2.);
 vec3 shift=vec3(.09,0.015,.04)*wind;
 if(!canopy) shift+=vec3(brush.x,-length(brush)*.44,brush.y)*1.45;
 VERTEX+=(inverse(mat3(MODEL_MATRIX))*shift)*(canopy?UV.y:clamp(VERTEX.y*2.8,0.,1.));
}
void fragment(){
 vec2 q=UV;
 if(canopy) q=needles?vec2(.043+.161*q.x,.427-.382*q.y):vec2(.005+.266*q.x,.80-.79*q.y);
 if(texture(cut,q).r < .42) discard;
 vec3 c=texture(leaf,q).rgb;
 ALBEDO=c*(canopy?vec3(.85,1.1,.48):vec3(1.1,1.28,.77))*mix(.48,1.15,UV.y);
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,VIEW_MATRIX[1].xyz,.61));
 EMISSION=c*.044;
 ROUGHNESS=.88;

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
