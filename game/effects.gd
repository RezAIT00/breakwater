extends "res://actors.gd"
var fx=[]
var fx_rng=RandomNumberGenerator.new()
var sounds={}
var soundtrack:AudioStreamPlayer
var muted=false
var audio_pool=[]
var audio_idx=0
var damage=0.
var hitmark=0.
var killmark=0.
var boost=0.
var kick=0.
var fx_time=0.
var state="start"
var hud
var art:CanvasLayer
var soundoff=false
func init_fx():
	fx_rng.seed=5490
	with_shader("vapor","puff",{"plume":preload("res://assets/plume.png")})
	with_shader("streaks","streak")
	with_shader("flare","halo")
	meshes.quad=QuadMesh.new()
	art=CanvasLayer.new()
	add_child(art)
	var screen=ColorRect.new()
	art.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens=with_shader("lens","lens",{"spray":preload("res://assets/spray.png")})
	screen.material=lens
	for k in ["pulse","blast","alarm","hurt","impact","step","tick","tone","weather","hostile"]:
		sounds[k]=load("res://assets/"+k+".wav")
	for i in 25:
		var a=AudioStreamPlayer.new()
		add_child(a)
		audio_pool.append(a)
	soundtrack=AudioStreamPlayer.new()
	soundtrack.stream=sounds.weather
	soundtrack.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	soundtrack.stream.loop_end=soundtrack.stream.get_length()*soundtrack.stream.mix_rate
	soundtrack.volume_db=-14.
	add_child(soundtrack)
	if not muted:soundtrack.play()

func play_fx(id,vol=0.,pitch=1.,variation=.058):
	if muted or soundoff:return
	var a=audio_pool[audio_idx%audio_pool.size()]
	audio_idx+=1
	a.stream=sounds[id]
	a.pitch_scale=pitch+fx_rng.randf_range(-variation,variation)
	a.volume_db=vol
	a.play()

func root_fx(p):
	var node=Node3D.new()
	add_child(node)
	node.position=p
	return node

func cloud(root,kind,count,power,cold,ttl):
	var mat=mats[kind].duplicate()
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=meshes.quad
	m.instance_count=count
	for i in count:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(fx_rng.randf(),fx_rng.randf(),fx_rng.randf(),fx_rng.randf()))
	var inst=MultiMeshInstance3D.new()
	inst.multimesh=m
	inst.material_override=mat
	inst.custom_aabb=AABB(V(-33,-33,-33),V(66,66,66))
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)
	mat.set_shader_parameter("power",power)
	if kind=="streaks":
		mat.set_shader_parameter("cold",float(cold))
		mat.set_shader_parameter("duration",ttl)
	else:mat.set_shader_parameter("ember",1.)
	return mat

func glow(root,span,tint,stretch,strength):
	var mat=mats.flare.duplicate()
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("strength",strength)
	mat.set_shader_parameter("span",span)
	mat.set_shader_parameter("stretch",stretch)
	var plane=geo(root,meshes.quad,"flare")
	plane.material_override=mat
	plane.custom_aabb=AABB(V(-22,-22,-22),V(44,44,44))
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat

func explode(p,power=1.,initial=0.):
	var node=root_fx(p)
	var light=light_at(O,"ff892b",64.*power,15.*power,false,node)
	light.light_volumetric_fog_energy=.55
	var smoke=cloud(node,"vapor",21,power,false,2.44)
	var trail=cloud(node,"streaks",238,power,false,1.63)
	var halo=glow(node,power*10.,V(1.58,.42,.07),1.,1.)
	var flare=glow(node,power*1.3,V(3.8,.83,.17),19.,1.)
	var debris=[]
	for i in 31:
		var obj=geo(node,meshes[["box","chamfer","t6"][i%3]],["steel","poly","graphite","saffron"][i%4])
		obj.scale=V(fx_rng.randf_range(.055,.21),fx_rng.randf_range(.035,.22),fx_rng.randf_range(.095,.43))*power
		var v=V(fx_rng.randf_range(-9.,9.),fx_rng.randf_range(-4.,10.),fx_rng.randf_range(-9.,9.))
		debris.append([obj,v])
	fx.append({"node":node,"kind":"blast","t":initial,"end":2.44,"light":light,"smoke":smoke,"trail":trail,"halo":halo,"flare":flare,"debris":debris,"power":power})
	if initial==0.:
		boost=maxf(boost,.17*power)
		play_fx("blast",-1.,1./pow(power,.35))

func spark(p,power=1.,cold=false):
	var node=root_fx(p)
	var light=light_at(O,"65cfff" if cold else "ff6421",6.*power,4.31,false,node)
	var trail=cloud(node,"streaks",62,power,cold,.61)
	var halo=glow(node,3.6*power,V(1.5,5.,8.) if cold else V(8.,1.61,.16),1.,.94)
	fx.append({"node":node,"kind":"spark","t":0.,"end":.64,"light":light,"trail":trail,"halo":halo,"power":power})

func arc_segment(root,a,b,r,m):
	var len_m=a.distance_to(b)
	if len_m<.0002:return
	var mesh=geo(root,meshes.t6,m,(a+b)*.5)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.basis=Basis(Quaternion(U,(b-a).normalized())).scaled_local(V(r,len_m,r))
	return mesh

func stream(a,b,cold=true,power=1.):
	var node=root_fx(a)
	var d=b-a
	var prev=O
	var color=V(.38,3.,6.) if cold else V(7.,1.26,.21)
	var arc=[]
	var total=clampi(int(d.length()/.48),6,36)
	for j in total:
		var f=(j+1.)/total
		var q=d*f+V(fx_rng.randf()-.5,fx_rng.randf()-.5,0)*sin(f*PI)*(.092 if cold else .038)
		var obj=arc_segment(node,prev,q,power*(.041 if cold else .064),"laser" if cold else "arc")
		if obj:arc.append(obj)
		prev=q
	var h=glow(node,.53*power,color,1.,1.)
	var streak=glow(node,.119*power,color,9.4,1.)
	fx.append({"node":node,"kind":"beam","t":0.,"end":.092 if cold else .15,"halo":h,"flare":streak,"arc":arc})
	if not cold:play_fx("hostile",-5.)

func update_fx(dt):
	for i in range(fx.size()-1,-1,-1):
		var o=fx[i]
		var t=o.t
		if t>o.end:
			o.node.queue_free()
			fx.remove_at(i)
			continue
		match o.kind:
			"blast":
				o.trail.set_shader_parameter("age",t)
				o.smoke.set_shader_parameter("age",t)
				o.light.light_energy=(46.*exp(-t*8.)+14.*exp(-t*3.7))*o.power
				o.halo.set_shader_parameter("strength",exp(-t*19.)*.83)
				o.flare.set_shader_parameter("strength",exp(-t*27.)*.95)
				for item in o.debris:
					var obj=item[0]
					var v=item[1]
					obj.position=v*t*o.power-U*9.81*t*t
					obj.rotation=v*t*1.73
					if obj.global_position.y<.08:obj.visible=false
			"spark":
				o.trail.set_shader_parameter("age",t)
				o.light.light_energy=7.*exp(-t*24.)*o.power
				o.halo.set_shader_parameter("strength",exp(-t*24.))
			"beam":
				o.halo.set_shader_parameter("strength",exp(-t*35.))
				o.flare.set_shader_parameter("strength",exp(-t*44.))
				for mesh in o.arc:
					var s=mesh.scale
					mesh.scale=V(s.x*exp(-dt*22.),s.y,s.z*exp(-dt*22.))
		o.t+=dt

func clear_effects():
	for o in fx:o.node.queue_free()
	fx.clear()
	kick=0.
	damage=0.
	hitmark=0.
	killmark=0.
	boost=0.

func decay(dt):
	kick*=exp(-dt*17.)
	hitmark=maxf(0.,hitmark-dt*6.)
	killmark=maxf(0.,killmark-dt*3.)
	damage=maxf(0.,damage-dt*1.73)
	boost*=exp(-dt*5.)

func finish_frame(t,dt,flash):
	tick_weather(t,flash)
	update_fx(dt)
	lens.set_shader_parameter("clock",t)
	lens.set_shader_parameter("damage",damage)
	if hud:hud.queue_redraw()
