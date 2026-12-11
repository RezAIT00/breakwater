shader_type spatial;
render_mode world_vertex_coords,unshaded,cull_disabled,depth_draw_never,blend_add,shadows_disabled,fog_disabled;
uniform vec3 tint;
uniform float strength;
uniform float span;
uniform float stretch;
void vertex(){
	VERTEX=vec3(UV.x-.5,.5-UV.y,0.);
	vec3 p=MODEL_MATRIX[3].xyz;
	VERTEX=p+(INV_VIEW_MATRIX*vec4(VERTEX.xy*vec2(stretch,1.)*span,0.,0.)).xyz;
}
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=tint;
	ALPHA=strength*pow(max(0.,1.-r),4.);
}
