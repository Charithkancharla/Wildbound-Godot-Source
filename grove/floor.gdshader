shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D path_tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz;
 vec3 soil=texture(dirt,uv*.48).rgb;
 vec3 rock=texture(moss,uv*.17).rgb;
 vec3 road=texture(path_tex,uv*.31).rgb;
 float root=sin(uv.x*1.7+sin(uv.y*1.6))*sin(uv.y*.72+sin(uv.x*3.));
 float edge=smoothstep(.05,.78,COLOR.r+.17*root+.24*(rock.r-.3));
 float stain=.86+.18*root+.09*sin(uv.x+uv.y*2.);
 vec3 bed=mix(soil*vec3(.66,.84,.61),rock*vec3(.39,.60,.26),.63+.25*root);
 ALBEDO=stain*mix(bed, mix(soil,road,.47)*vec3(1.13,.94,.74),edge);
 NORMAL_MAP=texture(relief,uv*.48).rgb;NORMAL_MAP_DEPTH=.65;
 ROUGHNESS=.95;

 vec3 loc=p;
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
