shader_type spatial;
render_mode world_vertex_coords,unshaded,cull_disabled,depth_draw_never,blend_add,shadows_disabled,fog_disabled;
uniform float age;
uniform float power;
uniform float cold;
uniform float duration;
varying float fade;
varying float heat;
void vertex(){
	VERTEX=vec3(UV.x-.5,.5-UV.y,0.);
	vec4 seed=INSTANCE_CUSTOM;
	vec3 v=(seed.xyz-vec3(.5,.41,.5))*2.;
	v*=7.+seed.w*19.;
	float t=age;
	float f=1.-exp(-t*3.);
	vec3 center=MODEL_MATRIX[3].xyz+power*v*f*.31;
	center.y-=5.2*t*t;
	vec3 dir=normalize(power*v*exp(-t*3.)-vec3(0.,10.4*t,0.));
	vec3 w=normalize(cross(center-CAMERA_POSITION_WORLD,dir));
	float len=power*(.26+.76*seed.w)*exp(-2.38*t);
	VERTEX=center+dir*VERTEX.y*len+w*VERTEX.x*power*(.013+.036*seed.x);
	fade=(1.-smoothstep(duration*(.08+seed.y*.29),duration*(.52+.57*seed.w),t))*step(.016,center.y);
	heat=seed.z;
}
void fragment(){
	float intensity=pow(1.-abs(UV.x*2.-1.),1.7)*(1.-abs(UV.y*2.-1.));
	vec3 warm=mix(vec3(8.3,.91,.025),vec3(21.,7.,1.21),heat);
	ALBEDO=mix(warm,vec3(4.5,15.,29.),cold);
	ALPHA=fade*intensity;
}
