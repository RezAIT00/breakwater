shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform float clock = 0.0;
uniform float impact = 0.0;

void fragment(){
    float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.6);
    float latitude=abs(UV.y-.5);
    float bands=1.0-smoothstep(.06,.13,abs(fract(latitude*21.0-clock*.65)-.5));
    float scan=exp(-abs(fract(latitude*2.5-clock*.43)-.55)*29.);
    ALBEDO=vec3(1.65,.47,.058)+vec3(1.2,.8,.4)*impact;
    ALPHA=(.025+rim*.72+bands*.12+scan*.2)*(1.+impact*.85);
}
