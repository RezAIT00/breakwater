shader_type canvas_item;
uniform sampler2D image:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D spray:filter_linear,repeat_enable;
uniform float clock;
uniform float damage;
uniform float amount=1.;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv-.5;
	float r=dot(p,p);
	vec3 wet=texture(spray,uv*vec2(1.46,.84)+vec2(.349,-.012*clock)).rgb;
	vec2 d=(wet.rg-.5)*.054*wet.b*smoothstep(.05,.31,r)*amount;
	vec2 st=uv+d;
	vec2 ca=p*.0036*r*amount;
	vec3 frame=vec3(texture(image,st+ca).r,texture(image,st).g,texture(image,st-ca).b);
	float luma=dot(frame,vec3(.26,.65,.09));
	vec3 grade=mix(vec3(luma),frame, .90);
	grade*=mix(vec3(.95,1.03,1.045),vec3(1.045,1.01,.98),smoothstep(.28,.91,luma));
	grade=(grade-.18)*1.055+.179;
	grade*=1.-smoothstep(.05,.58,r)*.38*amount;
	grade+=.046*wet.b*smoothstep(.05,.4,r)*amount;
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy+floor(clock*30.)*4.532,vec2(.06711056,.00583715))))-.5;
	grade+=grain*.032*(1.22-luma)*amount;
	grade=mix(grade,vec3(.87,.108,.034),clamp(damage,0.,1.)*smoothstep(.028,.48,r)*.79);
	COLOR=vec4(grade,1.);
}