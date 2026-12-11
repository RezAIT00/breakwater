extends Node3D
var WEB=OS.has_feature("web")

func V(x,y,z):return Vector3(x,y,z)
const O = Vector3.ZERO
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const tau = TAU
const PI2 = PI / 2
const HEAD = preload("res://assets/BarlowCondensed-Bold.ttf")
const MONO = preload("res://assets/IBMPlexMono-Medium.ttf")
var mats={}
var meshes={}
var bins={}
var space:Node3D
var world:Node3D
var xfm=Transform3D()
var cam:Camera3D
var env:Environment
var sun:DirectionalLight3D
var beacon_lights=[]
var slab_body=StaticBody3D.new()
var blockers=[]
var scenery_time=0.0
var sea_material:ShaderMaterial
var deck_material:ShaderMaterial
var sky_mat:ShaderMaterial
var position_rng=RandomNumberGenerator.new()
var cast_shadow=true

func material(k,tex,col,s=1.0,metal=0.0,rough=.68,bump=1.0,local=false):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.metallic=metal
	m.roughness=rough
	if tex!="":
		var base="res://assets/"+tex
		m.albedo_texture=load(base+".jpg")
		m.normal_texture=load(base+"_n.jpg")
		m.normal_enabled=true
		m.normal_scale=bump
		m.roughness_texture=load(base+"_arm.jpg")
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.ao_enabled=true
		m.ao_texture=m.roughness_texture
		m.ao_light_affect=.6
		m.uv1_triplanar=true
		m.uv1_world_triplanar=not local
		m.uv1_scale=Vector3.ONE/s
		m.uv1_triplanar_sharpness=8
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[k]=m
	return m

func luminous(k,clr,e):
	var mat=material(k,"",clr)
	mat.emission_enabled=true
	mat.emission=Color(clr)
	mat.emission_energy_multiplier=e
	return mat

func with_shader(k,src,params={}):
	var m=ShaderMaterial.new()
	m.shader=load("res://"+src+".gdshader")
	for p in params:m.set_shader_parameter(p,params[p])
	mats[k]=m
	return m

func init_workshop():
	position_rng.seed=932
	world=Node3D.new()
	add_child(world)
	space=world
	add_child(slab_body)
	material("cast","wall","afb5bc",5.8,0,.68,1.1)
	material("cement","slab","cbd2dc",10,0,.63,1.15)
	material("zinc","iron","c4d0d8",4.75,.38,.67)
	material("deep","iron","546774",3,.34,.67)
	material("oxide","paint","ffeccd",3,.27,.63)
	material("panel","dark","ffffff",3,.41,.64)
	material("rivet","rust","4a5159",1.7,.65,.65,.62)
	material("mint","rust","8da6ac",2.65,.52,.77,.85)
	material("ivory","wall","e0e5e1",3.8,.28,.66,.52)
	material("gold","rust","ffa223",1.3,.31,.72,.41)
	material("rescue","rust","ff4d0e",1.1,.32,.72,.62)
	material("rubber","wall","252b30",1,.11,.8,.32)
	material("silver","wall","e7edf0",1.1,.75,.47,.31)
	material("rock","cliff","646e7b",15,.02,.60,1.5)
	material("riprap","sea","898d92",5,.05,.68,1.6)
	material("grip","alloy","c4d3de",1.33,.62,.61,.84)
	material("glass","","162b37",1,.71,.11)
	material("cable","","10151a",1,.17,.47)
	material("steel","wall","77818d",.61,.65,.62,.28,true)
	material("graphite","wall","393f45",.54,.42,.71,.23,true)
	material("shell","wall","d6d6cd",.9,.22,.59,.28,true)
	material("saffron","wall","ff7922",.85,.25,.56,.24,true)
	material("poly","wall","181c24",.42,.18,.66,.34,true)
	material("gauntlet","leather","545d68",.34,.15,.86,.7,true)
	material("optic","","061d22",1,.76,.065)
	luminous("amber","ff8b32",9)
	luminous("bulb","ffb965",7)
	luminous("window","ffac57",1.28)
	luminous("red","ff1905",4.9)
	luminous("ice","51ddff",3.7)
	luminous("laser","b9f9ff",14)
	luminous("arc","ffb552",11)
	luminous("beacon","ff2205",12)
	luminous("pale","c5e4f2",3.25)
	deck_material=with_shader("wet","deck",{
		"diff":load("res://assets/deck.jpg"),"norm":load("res://assets/deck_n.jpg"),
		"arm":load("res://assets/deck_arm.jpg"),"noise_map":load("res://assets/noise.png")})
	sea_material=with_shader("ocean","ocean",{"noise_map":load("res://assets/noise.png")})
	var cube=BoxMesh.new()
	meshes["box"]=cube
	meshes["chamfer"]=rounded_cube(.11)
	meshes["soft"]=rounded_cube(.36)
	meshes["plate"]=rounded_cube(.036)
	for n in [6,10,20,40,72]:
		var tube=CylinderMesh.new()
		tube.top_radius=.5
		tube.bottom_radius=.5
		tube.height=1
		tube.radial_segments=n
		tube.rings=0
		meshes["t"+str(n)]=tube
	var ball=SphereMesh.new()
	ball.radial_segments=28
	ball.rings=14
	meshes["sphere"]=ball
	for k in [0.16,0.06,0.32]:
		var torus=TorusMesh.new()
		torus.inner_radius=.5-k
		torus.outer_radius=.5
		torus.ring_segments=12
		torus.rings=48
		meshes["ring"+str(k)]=torus

func rounded_cube(rad):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b=.5-rad
	var samples=[-.5,-b-rad*.56,-b,b,b+rad*.56,.5]
	for n in [X,-X,Z,-Z,U,-U]:
		var a=U if abs(n.y)<.5 else X
		var c=a.cross(n)
		for i in 5:
			for j in 5:
				for off in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
					var u=samples[i+off.x]
					var v=samples[j+off.y]
					var p=n*.5+a*u+c*v
					var q=p.clampf(-b,b)
					var norm=(p-q).normalized()
					st.set_normal(norm)
					st.set_uv(Vector2(u,v)+Vector2(.5,.5))
					st.add_vertex(q+norm*rad)
	st.index()
	st.generate_tangents()
	return st.commit()

func part(k,p,sz,m,rot=Basis.IDENTITY):
	var xf=xfm*Transform3D(rot.scaled_local(sz),p)
	var key=k+"|"+m+("|s" if cast_shadow else "|n")
	if not bins.has(key):bins[key]=[]
	bins[key].append(xf)

func box(p,s,m,r=Basis.IDENTITY):part("box",p,s,m,r)
func bevel(p,s,m,r=Basis.IDENTITY):part("chamfer",p,s,m,r)
func soft(p,s,m,r=Basis.IDENTITY):part("soft",p,s,m,r)
func ball(p,s,m):part("sphere",p,s,m)
func ring(p,size,m,r=Basis.IDENTITY,w=.16):part("ring"+str(w),p,Vector3.ONE*size,m,r)
func tube(a,b,r,m,n=10):
	var dv=b-a
	if dv.length_squared()<.00000001:return
	var til=Basis(Quaternion(U,dv.normalized()))
	part("t"+str(n),(a+b)*.5,V(r*2,dv.length(),r*2),m,til)
func strut(a,b,w,m,h=-1.):
	var d=b-a
	if d.length_squared()<.00000001:return
	var rot=Basis.looking_at(d, U if abs(d.normalized().y)<.999 else X)
	box((a+b)*.5,V(w,w if h<0 else h,d.length()),m,rot)

func flush():
	for key in bins:
		var fields=key.split("|")
		var node=MultiMeshInstance3D.new()
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=meshes[fields[0]]
		batch.instance_count=bins[key].size()
		for i in batch.instance_count:batch.set_instance_transform(i,bins[key][i])
		node.multimesh=batch
		node.material_override=mats[fields[1]]
		if fields[2]=="n":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		space.add_child(node)
	bins.clear()

func solid(p,s,m="",rot=Basis.IDENTITY):
	if m!="":box(p,s,m,rot)
	var sh=BoxShape3D.new()
	sh.size=s
	var col=CollisionShape3D.new()
	col.shape=sh
	col.transform=xfm*Transform3D(rot,p)
	slab_body.add_child(col)
	if s.y>.6 and col.position.y+s.y*.5>.1:
		blockers.append(AABB(col.position-s*.5,s))

func geo(parent,mesh,m,p=O):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mats[m]
	node.position=p
	parent.add_child(node)
	return node

func cable(a,b,sag,r=.025,m="cable",n=16):
	var p=a
	for i in range(1,n+1):
		var t=float(i)/n
		var q=a.lerp(b,t)-U*sag*4*t*(1-t)
		tube(p,q,r,m,6)
		p=q

func label_at(p,msg,ht,clr="e0e8eb",rot=Basis.IDENTITY,mono=false):
	var l=Label3D.new()
	l.text=msg
	l.font=MONO if mono else HEAD
	l.font_size=144
	l.pixel_size=ht/104.0
	l.outline_size=0
	l.modulate=Color(clr)
	l.shaded=true
	l.double_sided=false
	l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	l.transform=xfm*Transform3D(rot,p)
	space.add_child(l)
	return l

func light_at(p,col,e,reach,shadows=false,parent=null):
	var l=OmniLight3D.new()
	l.light_color=Color(col)
	l.light_energy=e
	l.light_volumetric_fog_energy=.18
	l.omni_range=reach
	l.omni_attenuation=1.44
	l.shadow_enabled=shadows and not WEB
	l.light_size=.18 if shadows else .0
	l.position=xfm*p
	(space if parent==null else parent).add_child(l)
	return l

func beam(p,d,col,e,reach,angle,shadows=true):
	var l=SpotLight3D.new()
	l.light_color=Color(col)
	l.light_energy=e
	l.light_volumetric_fog_energy=.72
	l.spot_range=reach
	l.spot_angle=angle
	l.spot_angle_attenuation=1.6
	l.spot_attenuation=1.14
	l.shadow_enabled=shadows and not WEB
	l.light_size=.26
	l.transform=xfm*Transform3D(Basis.looking_at(d,U if abs(d.normalized().y)<.99 else Z),p)
	space.add_child(l)
	return l
