extends "res://workshop.gd"

var rain_mat:ShaderMaterial
var relay
var relay_glow
var dish_pivot
var lens
var downpour
var klaxon
var flashlevel=0.
var quality=true
var sun_strength=1.
var raining=true
func set_quality(high):
	quality=high
	if WEB:
		sun.shadow_enabled=high
		downpour.visible=high and raining
		env.glow_enabled=high
		return
	env.ssr_enabled=high
	env.ssil_enabled=high
	env.volumetric_fog_enabled=high
	get_viewport().scaling_3d_scale=1. if high else .73
	get_viewport().use_taa=true

func atmosphere():
	cam=Camera3D.new()
	cam.near=.035
	cam.far=650
	cam.fov=68.
	cam.current=true
	cam.attributes=CameraAttributesPractical.new()
	add_child(cam)
	var air=WorldEnvironment.new()
	env=Environment.new()
	air.environment=env
	add_child(air)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_mat=with_shader("overcast","sky",{"clouds":load("res://assets/storm.hdr")})
	if WEB:
		sky_mat.set_shader_parameter("browser",true)
		sky_mat.set_shader_parameter("vapor",load("res://assets/noise.png"))
	env.sky.sky_material=sky_mat
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64 if WEB else Sky.RADIANCE_SIZE_256
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=1.24
	env.ambient_light_color=Color("9bc3df")
	env.ambient_light_sky_contribution=.74
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.04
	env.tonemap_white=5
	env.ssao_enabled=not WEB
	env.ssao_radius=1.62
	env.ssao_intensity=3.4
	env.ssao_power=1.73
	env.ssao_detail=.88
	env.ssao_sharpness=.92
	env.ssao_light_affect=.71
	env.ssil_enabled=not WEB
	env.ssil_radius=4.
	env.ssil_intensity=.74
	env.ssr_enabled=not WEB
	env.ssr_max_steps=180
	env.ssr_fade_in=.055
	env.ssr_fade_out=1.45
	env.ssr_depth_tolerance=.34
	env.glow_enabled=true
	env.glow_intensity=.36
	env.glow_strength=1.12
	env.glow_bloom=.007
	env.glow_hdr_threshold=1.1
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:env.set_glow_level(i,[.0,.32,.58,.54,.24,.18,.0][i])
	env.fog_enabled=true
	env.fog_density=.013 if WEB else .0041
	env.fog_light_color=Color("7f9ab8")
	env.fog_light_energy=.62
	env.fog_sky_affect=.15
	env.fog_aerial_perspective=.55
	env.volumetric_fog_enabled=not WEB
	env.volumetric_fog_length=102.
	env.volumetric_fog_density=.0105
	env.volumetric_fog_albedo=Color("c2d6e8")
	env.volumetric_fog_emission=Color("6586a7")
	env.volumetric_fog_emission_energy=.19
	env.volumetric_fog_ambient_inject=.41
	env.volumetric_fog_anisotropy=.33
	env.volumetric_fog_sky_affect=.42
	env.volumetric_fog_temporal_reprojection_enabled=true
	sun=DirectionalLight3D.new()
	sun.light_color=Color("d3e5ff")
	sun.light_energy=.72
	sun.light_angular_distance=2.3
	sun.shadow_enabled=true
	sun.shadow_bias=.025
	sun.shadow_normal_bias=.95
	sun.directional_shadow_max_distance=115.
	sun.light_volumetric_fog_energy=.29
	add_child(sun)
	sun.look_at(V(.55,-.74,1))
	var sea=PlaneMesh.new()
	sea.size=Vector2(320,320)
	sea.subdivide_width=100 if WEB else 640
	sea.subdivide_depth=100 if WEB else 640
	var o=geo(world,sea,"ocean",V(0,-5.5,0))
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad=QuadMesh.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=3300 if WEB else 10300
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(position_rng.randf(),position_rng.randf(),position_rng.randf(),position_rng.randf()))
	downpour=MultiMeshInstance3D.new()
	downpour.multimesh=mm
	downpour.custom_aabb=AABB(V(-200,-200,-200),V(400,400,400))
	rain_mat=with_shader("rain","rain")
	downpour.material_override=rain_mat
	downpour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(downpour)

func tick_weather(t,f=0.):
	scenery_time=t
	rain_mat.set_shader_parameter("clock",t)
	sea_material.set_shader_parameter("clock",t)
	deck_material.set_shader_parameter("clock",t)
	var e=maxf(0.,sin(t*3.7))**12.
	mats.beacon.emission_energy_multiplier=.58+15*e
	for l in beacon_lights:l.light_energy=1.4+e*12.
	sun.light_energy=(.48 if WEB else .72)*sun_strength+f*3.5
	if abs(flashlevel-f)>.0001:
		flashlevel=f
		sky_mat.set_shader_parameter("flash",f)
	if dish_pivot:dish_pivot.rotation.y=-.41+sin(t*.095)*.24

func railing(a,b,spacing=1.85,ht=1.16,m="gold"):
	var count=ceili(a.distance_to(b)/spacing)
	for i in count+1:
		var p=a.lerp(b,float(i)/count)
		tube(p,p+U*ht,.044,m)
		box(p+U*.068,V(.165,.136,.165),"rivet")
	for h in [.49,1.]:tube(a+U*ht*h,b+U*ht*h,.037,m)
	strut(a+U*.089,b+U*.089,.063,"rivet",.18)

func ladder(p,h):
	for side in [-1,1]:
		var q=p+X*.32*side
		tube(q,q+U*(h+.85),.033,"gold")
		for j in ceili(h/2):strut(q+U*j*2,q+U*j*2-Z*.42,.04,"rivet")
	for j in ceili(h/.29):tube(p+U*(j*.29)-X*.32,p+U*(j*.29)+X*.32,.026,"silver")
	for j in range(2,int(h)+1):
		for n in 9:
			var a=PI*n/9
			var b=PI*(n+1)/9
			tube(p+U*j+V(cos(a),0,sin(a))*.43,p+U*j+V(cos(b),0,sin(b))*.43,.021,"gold",6)
	for n in [1,3,5,7,9]:
		var q=p+V(cos(n*PI/9),0,sin(n*PI/9))*.43
		if h>2:tube(q+2*U,q+h*U,.014,"gold",6)

func mast(p,h,w=1.5):
	var steps=ceili(h/2.34)
	for i in 4:
		var t=i*PI2+PI*.25
		var t2=t+PI2
		var d=V(cos(t),0,sin(t))*w*.707
		var e=V(cos(t2),0,sin(t2))*w*.707
		for j in steps:
			var base=p+U*(h*j/steps)
			var top=base+U*h/steps
			var mat="ivory" if int(j/3)%2 else "oxide"
			tube(base+d,top+d,w*.055,mat)
			tube(base+d,base+e,w*.035,mat,6)
			tube(base+d,top+e,w*.025,mat,6)
			tube(base+e,top+d,w*.025,mat,6)
	var head=p+U*h
	box(head,V(w*1.3,.24,w*1.3),"rivet")
	tube(head,head+U*2.8,.074,"silver")
	ball(head+U*2.8,V(.28,.4,.28),"beacon")
	beacon_lights.append(light_at(head+U*2.74,"ff2810",4,4.8))
	for f in [-1,1]:
		box(head+V(f*w*.64,-1.4,0),V(.42,2.38,.31),"ivory")
		tube(head+X*f*.57,head+X*f*.57+U*1.1,.045,"ivory")

func dish(p,r,heading,tilt,hero=false):
	flush()
	var pivot=Node3D.new()
	world.add_child(pivot)
	pivot.position=p
	pivot.rotation.y=heading
	if hero:dish_pivot=pivot
	space=pivot
	xfm=Transform3D(Basis(X,-tilt),O)
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=8
	var sides=64
	for k in sides:
		var t=tau*k/sides
		var t2=tau*(k+1)/sides
		var d=V(cos(t),sin(t),0)
		var e=V(cos(t2),sin(t2),0)
		for j in rows:
			var u=lerpf(.053,1.,float(j)/rows)
			var v=lerpf(.053,1.,float(j+1)/rows)
			var a=(d*u+Z*u*u*.32)*r
			var b=(e*u+Z*u*u*.32)*r
			var c=(d*v+Z*v*v*.32)*r
			var f=(e*v+Z*v*v*.32)*r
			for q in [a,b,c,c,b,f]:
				s.set_normal((Z-.64*V(q.x/r,q.y/r,0)).normalized())
				s.set_uv(Vector2(q.x,q.y)/r)
				s.add_vertex(q)
			if k%2==0:tube(a,c,.0036*r,"mint",6)
			if j in [1,3,5,7]:
				tube(c,f,(.017 if j==7 else .004)*r,"silver" if j==7 else "mint",6)
		if k%2==0:
			var hub=(d*.135-Z*.29)*r
			var edge=(d+Z*.32)*r
			var knee=(d*.65-Z*.08)*r
			strut(hub,knee,r*.025,"rivet")
			strut(knee,edge,r*.023,"rivet")
			strut(knee,d*.43*r+Z*.042*r,r*.013,"mint")
			strut(knee,d*.84*r+Z*.22*r,r*.013,"mint")
		if k%16==6:
			strut((d*.81+Z*.203)*r,Z*r*.785,r*.017,"rivet")
			strut((d*.64+Z*.128)*r,Z*r*.785,r*.007,"mint")
		if k%8==0:
			ball((d+Z*.32)*r,Vector3.ONE*.025*r,"beacon")
	s.index()
	s.generate_tangents()
	var bowl=geo(pivot,s.commit(),"ivory")
	bowl.transform=xfm
	mats.ivory.cull_mode=BaseMaterial3D.CULL_DISABLED
	tube(-Z*.31*r,Z*.08*r,.149*r,"rivet",40)
	tube(Z*.78*r,Z*.935*r,.07*r,"panel",20)
	tube(Z*.74*r,Z*.812*r,.106*r,"mint",20)
	ball(Z*.95*r,Vector3.ONE*.045*r,"red")
	xfm=Transform3D.IDENTITY
	tube(-Z*.21*r-U*.7*r,-Z*.21*r,.16*r,"ivory",40)
	for f in [-1,1]:
		strut(-Z*.21*r-U*.65*r+X*f*.21*r,-Z*.17*r+X*f*.21*r,.123*r,"mint")
		tube(X*f*.13*r-Z*.18*r,X*f*.31*r-Z*.18*r,.14*r,"rivet",40)
	tube(-Z*.21*r-U*.72*r,-Z*.21*r-U*.57*r,.35*r,"rivet",40)
	flush()
	space=world

func hood(p,d,white=false,strength=1.,shadow=false):
	var a=d.normalized()
	var r=Basis.looking_at(d,U if abs(a.y)<.99 else Z)
	bevel(p,V(1.24,.47,.26),"rivet",r)
	for i in [-1,0,1]:
		box(p+a*.15+r*X*i*.39,V(.35,.34,.048),"pale" if white else "bulb",r)
	var color="b3dcff" if white else "ff812b"
	beam(p+a*.26,d,color,11.5*strength,19.,49.,shadow)
	light_at(p+a*.29,color,1.6*strength,4.5)

func lamp(p,h,s):
	tube(p,p+U*h,.083,"mint")
	tube(p,p+U*1.1,.13,"gold")
	strut(p+U*h,p+U*h+X*s*1.18,.11,"rivet")
	strut(p+U*(h-.78),p+U*h+X*s*.85,.072,"rivet")
	hood(p+U*(h-.14)+X*s*1.19,V(s*.83,-1,-.16),false,2.35,true)
	ball(p+U*(h+.15),V(.15,.22,.15),"beacon")

func building(p,dim,mat,face=""):
	var w=dim.x
	var h=dim.y
	var d=dim.z
	solid(p+U*h*.5,dim,mat)
	box(p+U*.52,V(w+.16,1.05,d+.16),"cast")
	box(p+U*(h-.34),V(w+.19,.53,d+.19),"rivet")
	box(p+U*h,V(w+.52,.19,d+.52),"mint")
	for end in [-1,1]:
		for i in ceili(w/3)+1:
			box(p+V(-w*.5+i*w/ceili(w/3),h*.5,d*.5*end),V(.16,h,.19),"rivet")
		for i in ceili(d/3)+1:
			box(p+V(w*.5*end,h*.5,-d*.5+i*d/ceili(d/3)),V(.18,h,.16),"rivet")
		for j in range(1,int(d-1),2):
			var q=p+V((w*.5+.049)*end,h-1.7,-d*.5+j)
			box(q,V(.115,1.3,1.95),"rubber")
			for k in [-1,1]:
				box(q+V(.067*end,0,k*.44),V(.04,.96,.804),"window" if position_rng.randf()<.35 else "glass")
				box(q+V(.09*end,.101,0),V(.11,.041,1.94),"rivet")
			box(q+V(.09*end,.53,0),V(.21,.071,1.97),"rivet")
		var base=p+V(0,h,d*.5*end)
		railing(base-X*w*.5,base+X*w*.5,2.5)
		railing(p+V(w*.5*end,h,-d*.5),p+V(w*.5*end,h,d*.5),2.5)
	if face!="":
		var q=p+Z*(d*.5+.135)
		box(q+V(0,h-.96,0),V(w*.86,1.38,.15),"panel")
		label_at(q+V(0,h-.96,.081),face,.76)
		box(q+U*1.96,V(minf(w-.86,5.),3.92,.1),"rubber")
		for j in 17:
			box(q+V(0,.14+j*.216,.08),V(minf(w-1.1,4.8),.194,.084),"mint")
		for i in [-1,1]:
			box(q+V(i*2.62,1.95,.09),V(.16,3.9,.27),"gold")
			box(q+V(i*2.61,3.71,.246),V(.076,.31,.053),"amber")
		box(q+V(0,4.21,.39),V(5.7,.14,1.05),"rivet")
		hood(q+V(0,4.05,.79),V(0,-1,.43),false,1.4,true)
	for i in range(1,int(w/3)):
		var unit=p+V(-w/2+i*3,h+.68,.27)
		bevel(unit,V(2.15,1.27,2.5),"mint")
		for j in 8:box(unit+V(0,j*.11-.38,1.255),V(1.84,.065,.05),"cable")
		tube(unit+U*.57,unit+U*.74,.78,"rivet",20)
		ring(unit+U*.77,1.38,"silver",Basis.IDENTITY,.06)

func rack(p,w,d,h,m,serial):
	solid(p+U*h/2,V(w,h,d))
	part("plate",p+U*h*.5,V(w,h,d),m)
	for side in [-1,1]:
		for y in [.09,h-.09]:
			box(p+V(0,y,side*d*.5),V(w,.143,.115),"rivet")
			box(p+V(side*w*.5,y,0),V(.115,.143,d),"rivet")
		for z in [-1,1]:
			box(p+V(side*w*.49,h*.5,z*d*.497),V(.145,h,.15),"rivet")
			for y in [.12,h-.12]:bevel(p+V(side*w*.48,y,z*d*.484),V(.22,.23,.22),"mint")
		for z in ceili(d/.32)-1:
			box(p+V(side*w*.5,h*.5,-d*.5+.32*(z+1)),V(.062,h-.22,.05),"rivet")
		for x in [-1,1]:
			tube(p+V(x*w*.32,.1,side*(d*.5+.092)),p+V(x*w*.32,h-.1,side*(d*.5+.092)),.043,"silver")
		var q=p+V(0,h*.62,side*(d*.5+.022))
		box(q,V(w*.54,h*.48,.045),"rivet")
		if h>1.3:
			label_at(q+V(.02,-.18*h,.034*side),"N O R D    /    03.625",.066,"adb0a0",Basis(U,0. if side>0 else PI),true)
			for i in [-1,1]:
				for j in [.32,.45,1.61,1.73]:
					box(p+V(i*w*.323,j,side*(d*.5+.098)),V(.24,.054,.086),"mint")
		label_at(q+Z*.03*side,serial,h*.245,"deded6",Basis(U,0. if side>0 else PI))
		for i in 3:box(p+V(i*.152-.16,h*.232,side*(d*.5+.052)),V(.093,.134,.035),"gold",Basis(Z,-.4))

func pipe_run(p,dir,len_m,rad,m):
	tube(p,p+dir*len_m,rad,m,20)
	var cnt=ceili(len_m/2.86)
	for j in cnt+1:
		var q=p+dir*len_m*j/cnt
		tube(q-dir*.074,q+dir*.074,rad*1.22,"rivet",20)
		tube(q-dir*.046,q+dir*.046,rad*1.27,"mint",20)

func portal(z,height,halfwidth):
	for side in [-1,1]:
		var q=V(side*halfwidth,0,z)
		solid(q+U*height*.5,V(.63,height,1.2),"rivet")
		for s in [-1,1]:
			box(q+V(0,height*.5,s*.54),V(.84,height,.18),"mint")
			strut(q+U*(height-2.5)+Z*s*.43,q+V(-side*2.63,height,s*.43),.25,"rivet")
		box(q+U*.63,V(1.03,1.26,1.43),"gold")
		box(q+U*1.6+Z*.64,V(.11,.37,.1),"amber")
		for i in 6:box(q+V(0,.12+i*.19,.727),V(.51,.078,.04),"rubber",Basis(Z,.3))
	var base=V(0,height,z)
	box(base,V(halfwidth*2+1.5,.27,1.64),"rivet")
	for s in [-1,1]:
		var a=base+V(-halfwidth,0,s*.66)
		var b=base+V(halfwidth,0,s*.66)
		strut(a+U*1.21,b+U*1.21,.17,"rivet")
		for j in 14:strut(a.lerp(b,j/14.)+U*1.2*(j%2),a.lerp(b,(j+1)/14.)+U*1.2*((j+1)%2),.13,"mint")
		railing(a+U*1.26,b+U*1.26)
		pipe_run(base+V(-halfwidth,.79,s*.275),X,halfwidth*2,.21,"oxide")
		hood(base+V(s*4,-.32,.32),V(-s*.4,-1,.39),s<0,1.52,true)
	box(base+V(0,.63,.84),V(6.1,1.51,.16),"deep")
	label_at(base+V(0,.65,.931),"RELAY   /   07",.87)


func crags():
	var noise=FastNoiseLite.new()
	noise.frequency=.15
	for k in 5:
		noise.seed=379+k
		var sphere=SphereMesh.new()
		sphere.radial_segments=36
		sphere.rings=22
		var arrays=sphere.get_mesh_arrays()
		var verts=arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			var p=verts[i]*2.
			p.x+=.4*p.y
			var dent=noise.get_noise_3dv(p*9.)
			p*=1.+.56*dent
			p.y+=noise.get_noise_3dv(p*38.)*.085
			verts[i]=p*.5
		arrays[Mesh.ARRAY_VERTEX]=verts
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var st=SurfaceTool.new()
		st.create_from(mesh,0)
		st.generate_normals()
		st.generate_tangents()
		meshes["crag"+str(k)]=st.commit()
	for i in 155:
		var t=position_rng.randf_range(0,TAU)
		var rad=position_rng.randf_range(56.,132.)
		var h=position_rng.randf_range(16.,67.)
		var size=position_rng.randf_range(19.,43.)
		if sin(t)>.04:h*=.32
		if sin(t)<-.78:h*=.38
		if cos(t)>.6:h*=.42
		part("crag"+str(i%5),V(cos(t)*rad,-8.,sin(t)*rad),V(size,h,size*1.55),"rock",Basis(U,t))
	for i in 113:
		var p=V(position_rng.randf_range(11,17)*(-1 if i%2 else 1),-6.8,position_rng.randf_range(-36.,27.))
		var w=position_rng.randf_range(3.2,8.3)
		part("crag"+str(i%5),p,V(w*1.45,w,w),"riprap",Basis(U,i))

func tank(p,r,h):
	tube(p,p+U*h,r,"ivory",40)
	for j in [0.,.1,.79,.95,1.]:
		tube(p+U*(h*j-.09),p+U*(h*j+.09),r+.075,"oxide",40)
	tube(p+U*h,p+U*(h+.82),r*.24,"rivet",20)
	for i in 20:
		var a=V(cos(tau*i/20.),0,sin(tau*i/20.))*r+p+U*h
		var b=V(cos(tau*(i+1)/20.),0,sin(tau*(i+1)/20.))*r+p+U*h
		tube(a,a+U*1.17,.038,"gold",6)
		for j in [.59,1.17]:tube(a+U*j,b+U*j,.035,"gold",6)
	ladder(p+Z*(r+.27),h)

func crane(p,t):
	xfm=Transform3D(Basis(U,t),p)
	for s in [-1,1]:
		for a in [-1,1]:
			strut(V(s*2,0,a*2),V(s*.87,8,a*.87),.57,"gold")
			strut(V(s*.87,8,a*.87),V(s*.87,23,a*.87),.37,"gold")
			for j in 7:
				strut(V(s*.87,8+j*2.,a*.87),V(s*.87,10+j*2.,-a*.87),.17,"gold")
				strut(V(s*.87,8+j*2.,a*.87),V(-s*.87,10+j*2.,a*.87),.17,"gold")
		var a=V(-7.2,17,s*.94)
		strut(a,a+X*28.,.26,"gold")
		strut(a+U*1.46,a+X*28.+U*1.46,.21,"gold")
		for j in 22:strut(a+V(j*1.27,1.46*(j%2),0),a+V((j+1)*1.27,1.46*((j+1)%2),0),.15,"gold")
		for j in [-6.,9.,20.]:cable(V(j,18.37,s*.95),V(0,23,s*.88),.13,.061)
		tube(V(17.5,17,.42*s),V(17.5,10,.17*s),.058,"cable")
	box(V(-5.8,17.46,0),V(3.3,3.,2.4),"cast")
	box(V(2.26,16,0),V(2.43,1.98,2.57),"gold")
	box(V(2.27,16.26,0),V(2.45,.84,2.65),"window")
	box(V(17.5,9.85,0),V(.77,.96,.77),"gold")
	for q in [V(0,23.4,0),V(20.8,18.65,0),V(-7,19.1,0)]:ball(q,V(.28,.41,.28),"beacon")
	xfm=Transform3D.IDENTITY

func make_site():
	init_workshop()
	atmosphere()
	crags()
	solid(V(0,-.58,-2),V(24,1.16,56),"cast")
	var deck=PlaneMesh.new()
	deck.size=Vector2(24,56)
	geo(world,deck,"wet",V(0,.008,-2))
	for side in [-1,1]:
		var start=V(11.79*side,0,-29)
		railing(start,start+Z*55.)
		solid(V(12.*side,.91,-2),V(.35,1.82,56))
		for j in 13:
			var q=V(side*11.17,.21,-28.3+j*4.39)
			bevel(q,V(.72,.47,4.16),"cast")
			box(q+U*.248,V(.52,.032,3.54),"gold")
			box(q+U*.31,V(.26,.12,.39),"rivet")
			box(q+U*.374,V(.19,.036,.24),"amber")
			box(q+V(-.375*side,.074,0),V(.043,.081,.23),"amber")
			if j%2:light_at(q-X*.65*side+U*.26,"ff771e",1.6,2.61)
			box(V(side*11.64,-3.5,q.z),V(1.32,6.6,1.43),"cast")
			strut(V(side*11.63,-1.08,q.z),V(side*11.63,-4.,q.z+4.4),.58,"rivet")
		for y in [-1.26,-2.14]:pipe_run(V(12.62*side,y,-28.),Z,54.,.29,"oxide" if y>-2 else "mint")
		for i in 4:
			var z=-21.+i*14.+(3 if side>0 else 0)
			lamp(V(10.58*side,0,z),5.91, -side)
			if i>0:cable(V(10.58*side,5.64,z),V(10.58*side,5.64,z-14.),.87,.028)
	for q in [-27.6,25.65]:
		railing(V(-11.91,0,q),V(11.91,0,q))
		solid(V(0,.85,q),V(24,1.7,.29))
	for z in [-17.77,-6.3,6.43,18.34]:
		for k in [-1,1]:
			var p=V(6.*k,.01,z)
			box(p,V(11.96,.013,.22),"grip")
			for s in [-1,1]:box(p+Z*s*.144,V(11.96,.017,.031),"rubber")
	portal(16.6,5.58,7.4)
	building(V(-9.12,0,-3.7),V(5.76,6.24,13.),"deep","C  /  3")
	building(V(9.09,0,10.41),V(5.82,6.51,8.68),"oxide","E  /  2")
	building(V(8.97,0,-17.75),V(6.06,5.94,7.81),"zinc","N  /  8")
	for q in [V(-6.01,0,-10.),V(6.02,0,6.15),V(5.83,0,-21.45)]:
		var n=-signf(q.x)
		var length=12.4 if n>0. else 7.39
		for j in 3:pipe_run(q+U*(.62+j*.48),Z,length,.19,["gold","mint","oxide"][j])
		for j in 3:
			var pos=q+V(n*.32,3.34,length*(j+.5)/3.)
			box(pos-X*n*.18,V(.36,.61,1.58),"rivet")
			box(pos+X*n*.03,V(.07,.158,1.31),"bulb" if j==1 else "pale")
			light_at(pos+X*n*.43,"ff862d" if j==1 else "a5dfff",1.68,5.1,true)
			box(pos+V(.091*n,.17,0),V(.29,.071,1.69),"mint")
			for a in 7:box(pos+V(.091*n,0,a*.21-.63),V(.092,.34,.027),"rivet")
			tube(pos-U*.31-X*n*.19,pos-U*1.49-X*n*.19,.038,"rivet")
		solid(q+V(n*.13,.85,length*.5),V(.64,1.7,length))
	ladder(V(-11.51,0,3.21),6.25)
	mast(V(-8.94,6.32,-7.34),12.75,1.22)
	mast(V(9.51,6.52,7.76),8.9,1.19)
	for j in 3:
		cable(V(-8.81+j*.32,10.61,-7.35),V(9.46+j*.32,11.4,7.74),2.5+j*.3,.034)
		cable(V(-8.81,13.1+j*.41,-7.35),V(-13.9,17+j*.32,-25.8),3.4,.04)
		cable(V(9.,10.95+j*.47,7.74),V(10.,13.41+j*.41,-29.97),4.25,.047)
	for entry in [[-5.7,11.2,2.55,4.05,2.61,"oxide","13"],[4.8,1.43,2.26,4.71,2.23,"deep","04"],[-4.44,-12.73,2.86,3.39,2.13,"zinc","51"],[7.24,-6.3,2.41,4.31,2.68,"oxide","16"],[-8.38,19.52,2.6,3.91,2.51,"deep","23"],[-8.84,-20.28,2.43,5.44,2.49,"deep","11"]]:
		rack(V(entry[0],0,entry[1]),entry[2],entry[3],entry[4],entry[5],entry[6])
	for q in [V(-3.93,0,12.72),V(3.36,0,3.1),V(-2.23,0,-11.7),V(-6.2,0,7.51),V(6.1,0,-3.22),V(8.5,0,19.31),V(-5.39,0,-22.07)]:
		rack(q,1.43,1.36,1.15,"grip","X")
	for side in [-1,1]:
		for j in 3:
			var q=V(side*(4.1+j*.61),0,-19.6)
			tube(q,q+U*.82,.088,"gold")
			tube(q+U*.55,q+U*.71,.094,"rubber")
			tube(q+U*.81,q+U*.89,.09,"pale")
	building(V(.16,0,-29.),V(12.,7.68,10.),"cement","07    /    ARRAY")
	building(V(-9.96,-.2,-28.47),V(7.96,9.72,7.15),"oxide")
	tank(V(10.44,-1.,-29.52),3.59,12.53)
	tank(V(-17.41,-3.,-30.03),3.14,13.74)
	mast(V(-12.25,9.6,-27.),18.8,1.7)
	mast(V(10.05,11.56,-30.24),15.8,1.29)
	tube(V(2.,7.52,-30.),V(2.,13.46,-30.),4.23,"cement",72)
	for h in [8.52,12.04,12.74,13.46]:tube(V(2.,h,-30.),V(2.,h+.28,-30.),4.38,"rivet",72)
	for i in 18:
		var a=tau*i/18.
		var q=V(2.,11.48,-30.)+V(cos(a),0,sin(a))*4.19
		box(q,V(1.31,.79,.16),"window" if i%5<3 else "glass",Basis(U,PI2-a))
		if i%4==0:hood(q-U*2.4,V(cos(a),.86,sin(a)),false,2.1)
		if i in [3,6]:beam(q+U*1.6+Z*1.04,V(-.44,.9,.03),"ff994e",18.,17.,48.,false)
	dish(V(2.,19.55,-28.9),9.5,-.54,.46,true)
	dish(V(-10.,13.47,-28.1),4.21,.67,.36)
	for i in [-1,1]:
		var q=V(25.*i,-1.,-39.)
		box(q-U*5.,V(16.,10.,18.),"cast")
		building(q,V(10.,8.,10.),"deep")
		dish(q+U*12,5.7,.31*i,.25)
		mast(q+V(6.*i,0.,2.),21.,1.96)
		for j in 3:cable(q+V(6.*i,16.+j,2.),V(i*11.,13.+j,-28.4),4.99,.061)
	for q in [V(25.,-1.,-4.),V(-30.,-1.,-18.)]:
		box(q-U*6,V(14,12,16),"cast")
		crane(q,1.9 if q.x>0 else -.72)
		for i in [-1,1]:
			tank(q+V(i*4,0,-4.3),2.4,5.6)
			hood(q+V(i*4,4.7,2.1),V(-signf(q.x),-.49,.4),false,1.8)
	# Local power console
	relay=V(0,0,-21.86)
	solid(relay+U*.73,V(1.39,1.46,.94))
	bevel(relay+U*.71,V(1.52,1.41,1.02),"gold")
	bevel(relay+U*1.5,V(1.51,.58,.91),"graphite",Basis(X,-.28))
	box(relay+V(0,1.56,.465),V(1.23,.32,.05),"optic",Basis(X,-.28))
	label_at(relay+V(0,1.56,.508),"UPLINK",.234,"90eaff",Basis(X,-.28))
	box(relay+V(0,1.15,.524),V(1.18,.073,.033),"ice")
	relay_glow=light_at(relay+V(0,1.96,.51),"63e7ff",1.95,3.9)
	for i in [-1,1]:
		cable(relay+V(.44*i,.31,0),relay+V(i*2.1,.091,-1.88),.13,.061)
	flush()
