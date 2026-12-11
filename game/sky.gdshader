shader_type sky;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float flash;
uniform float shift;
uniform bool browser;
uniform sampler2D vapor:filter_linear_mipmap,repeat_enable;
void sky(){
	vec3 d=EYEDIR;
	vec2 uv=vec2(.562+atan(d.x,-d.z)/6.283185, .5-asin(clamp(d.y,-1.,1.))/3.141592);
	vec3 hdr=texture(clouds,uv).rgb;
	float y=dot(hdr,vec3(.27,.65,.08));
	vec3 tone=vec3(.24,.42,.63)*pow(max(.001,y),1.43);
	tone=mix(tone,hdr*.57,smoothstep(1.6,4.,y)*.82);
	COLOR=(tone*.279)/(1.+tone*.11)+flash*vec3(.65,.8,1.)*max(.15,y);
	if (browser) {
		// A low-contrast storm layer keeps the horizon visible on LDR displays.
		vec2 sc=d.xz/max(.09,d.y+.23)*.126;
		float storm=texture(vapor,sc).r*.65+texture(vapor,sc*2.1).r*.35;
		float daylight=smoothstep(.37,.84,storm+.17*d.y);
		vec3 sky_tint=mix(vec3(.20,.31,.42),vec3(.64,.69,.74),daylight);
		COLOR=mix(sky_tint,clamp(sqrt(max(COLOR,vec3(0.))),0.,1.),.28)+flash*vec3(.65,.8,1.);
	}
	if(shift<-.5){
		COLOR=COLOR*vec3(.085,.125,.23)+vec3(.012,.024,.048)+flash*vec3(.49,.66,1.);
	}else if(shift>.5){
		vec3 source=normalize(vec3(-.49,.17,-1.));
		float halo=pow(max(dot(d,source),0.),22.);
		float sun=smoothstep(.99935,.9996,dot(d,source));
		float horizon=1.-smoothstep(.0,.47,abs(d.y));
		COLOR=mix(COLOR*vec3(.97,.9,.9),vec3(.96,.49,.27),horizon*.62);
		COLOR+=vec3(1.,.61,.27)*(.49*halo+sun*2.6);
	}
}
