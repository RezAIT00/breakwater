shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled,shadows_disabled;
uniform float clock;
varying float opacity;
void vertex(){
	vec3 k=INSTANCE_CUSTOM.xyz;
	vec3 base=vec3(36.,19.,36.);
	vec3 v=vec3(5.4,-23.,2.);
	vec3 r=mod(k*base+v*clock*(.83+INSTANCE_CUSTOM.w*.45)-CAMERA_POSITION_WORLD,base)-base*.5;
	float l=length(r);
	vec3 right=normalize(cross(r,v));
	VERTEX=CAMERA_POSITION_WORLD+r+right*VERTEX.x*(.0042+.00106*l)+v*VERTEX.y*(.007+INSTANCE_CUSTOM.w*.009);
	opacity=(1.-smoothstep(10.,17.,l))*smoothstep(.5,2.,l)*(.23+.47*INSTANCE_CUSTOM.w);
}
void fragment(){
	ALBEDO=vec3(.47,.66,.89);
	ALPHA=opacity*(1.-abs(UV.x*2.-1.))*(1.-abs(UV.y*2.-1.));
}
