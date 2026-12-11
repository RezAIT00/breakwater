shader_type spatial;
render_mode world_vertex_coords,unshaded,depth_draw_never,cull_disabled,shadows_disabled;
uniform sampler2D plume:filter_linear_mipmap,repeat_disable;
uniform float age;
uniform float power;
uniform float ember;
varying vec4 seed;
varying float fire;
void vertex(){
	VERTEX=vec3(UV.x-.5,.5-UV.y,0.);
	seed=INSTANCE_CUSTOM;
	float life=max(0.,age-.105*seed.z);
	float t=pow(life,.51);
	float a=seed.y*6.28318+seed.w+life*(seed.x-.5);
	float c=cos(a),s=sin(a);
	vec2 loc=mat2(vec2(c,s),vec2(-s,c))*VERTEX.xy;
	vec3 offset=vec3(seed.x-.5,seed.y-.416,seed.z-.5)*4.15*(1.-exp(-life*4.2));
	offset+=vec3(life*life*.52,life*(.37+1.53*seed.w),0.);
	vec3 center=MODEL_MATRIX[3].xyz+offset*power;
	float span=(.31+1.9*seed.w+1.42*t)*(1.-exp(-(life+.027)*13.));
	VERTEX=(INV_VIEW_MATRIX*vec4(loc*power*span,0.,0.)).xyz+center;
	fire=1.-smoothstep(.03,.92,life*(.85+.94*seed.z));
}
void fragment(){
	vec4 a=texture(plume,UV);
	float str=fire*.75+a.r*.63+a.b*.18-.382;
	float flame=smoothstep(.478,.722,str);
	float core=smoothstep(.72,1.18,str);
	vec3 smoke=mix(vec3(.026,.032,.04),vec3(.107,.124,.143),a.r*a.g*1.5);
	vec3 temp=mix(vec3(.27,.033,.007),vec3(1.69,.174,.012),flame);
	temp=mix(temp,vec3(4.34,1.13,.138),core);
	ALBEDO=mix(smoke,temp,smoothstep(.485,.67,str)*smoothstep(.06,.43,fire)*ember);
	
	ALPHA=a.a*(1.-smoothstep(.43+seed.w*.64,2.01,age))*smoothstep(-.02,.065,age-.077*seed.z);
}
