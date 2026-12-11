shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float clock;
varying vec3 pos;
float surf(vec2 p){
	vec2 uv=p*vec2(.018,.033);
	float a=textureLod(noise_map,uv+clock*vec2(.013,.006),0.).r;
	float b=textureLod(noise_map,uv.yx*1.43-clock*vec2(.014,.023),0.).g;
	return (a-.5)*2.7+(b-.5)*.87+sin(p.y*.92+p.x*.52+clock*2.)*.14;
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float level=surf(pos.xz);
	VERTEX.y+=level;
	pos.y=level;
}
void fragment(){
	vec2 p=pos.xz;
	vec3 a=texture(noise_map,p*vec2(.046,.093)+clock*vec2(.014,.028)).rgb;
	vec3 b=texture(noise_map,p.yx*vec2(.16,.093)-clock*vec2(.02,.018)).rgb;
	float white=smoothstep(.66,1.1,pos.y+a.g*.57+b.b*.26-.4);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 n=normalize(cross(dx,dy));
	NORMAL=dot(n,VIEW)>0.?n:-n;
	NORMAL_MAP=vec3(.5+(a.rg+b.gb-1.)*.32,1.);
	ALBEDO=mix(vec3(.009,.031,.038),vec3(.39,.48,.5),white);
	ROUGHNESS=.16+white*.43;
	SPECULAR=.67;
}