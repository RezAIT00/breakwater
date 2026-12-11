shader_type spatial;
uniform sampler2D diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D norm:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float clock;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float thin(float x,float r){return 1.-smoothstep(r,r+max(.004,fwidth(x)*.8),abs(x));}
void fragment(){
	vec2 p=pos.xz;
	vec2 uv=mat2(vec2(.756,.655),vec2(-.655,.756))*p*.156;
	vec3 fb=texture(noise_map,p*.078).rgb;
	vec3 fine=texture(noise_map,p*.372).rgb;
	vec3 pack=texture(arm,uv).rgb;
	float pool=smoothstep(.455,.552,fb.x*.68+fb.y*.26+pack.r*.11+fine.g*.062);
	vec3 concrete=texture(diff,uv).rgb*vec3(1.02,1.26,1.52);
	vec2 normal=texture(norm,uv).xy*2.-1.;
	float lane=thin(abs(p.x)-3.42,.075)+thin(abs(p.x)-3.66,.023);
	lane+=thin(p.x,.045)*step(.52,fract(p.y*.28));
	float border=thin(abs(p.x)-10.42,.27)*step(.47,fract((p.x+p.y)*1.72));
	float caution=thin(p.y+17.,.34)*step(.55,fract((p.x-p.y)*1.25));
	float joint=max(thin(abs(mod(p.x+2.,4.)-2.),.009),thin(abs(mod(p.y,5.)-2.5),.009));
	float ink=clamp(lane+border+caution,0.,1.)*smoothstep(.27,.65,fine.b*.72+fb.g*.28);
	vec3 paint=mix(vec3(.48,.29,.051),vec3(.47,.49,.44),step(.5,caution+border));
	vec3 base=mix(concrete*(.48+fb.g*.65),paint,ink)*(1.-.67*joint);
	float tread=exp(-pow(abs(abs(p.x+.41*sin(p.y*.29))-1.27)*2.,2.))*(.8+.2*cos(p.y*22.));
	base*=1.-tread*smoothstep(.26,.64,fb.g)*.53;
	ALBEDO=base*mix(.84,.27,pool);
	AO=pack.r;
	METALLIC=.06+pool*.16;
	SPECULAR=.59;
	ROUGHNESS=mix(clamp(pack.g*.54,.24,.67),.087+.08*fb.b,pool);
	vec2 ripple=(texture(noise_map,p*.24+vec2(clock*.025,clock*.006)).gb-vec2(.5));
	ripple+=texture(noise_map,p*.43-vec2(clock*.023,clock*.017)).bg-vec2(.5);
	vec2 g=fract(p*2.7)-.5;
	float phase=fract(dot(floor(p*2.7),vec2(5.378,2.742))+clock*1.59);
	float rr=length(g)-phase*.41;
	ripple+=normalize(g+.0001)*sin(rr*80.)*exp(-40.*abs(rr))*(1.-phase);
	normal=normal*mix(1.22,.13,pool)+ripple*.048;
	NORMAL_MAP=vec3(.5+normal*.5,1.);
}
