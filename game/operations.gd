extends "res://reel.gd"

enum Mode { RELAY, BLACKOUT, LEVIATHAN, SURVIVAL }
const NAMES=["UPLINK","BLACKOUT","LEVIATHAN","SURVIVAL"]
const BRIEF=[
	"Clear three waves and restore the station uplink.",
	"Restart both power nodes and the uplink before time runs out.",
	"Break the carrier's shield by destroying its escorts.",
	"Hold the deck. A shielded carrier arrives every fifth wave."
]
const CLEARED=["LINK RESTORED","POWER ONLINE","CARRIER DOWN"]
const NIGHT_LIMIT=60.
const BONUS=15.
const NODE_POSITIONS=[Vector3(-3.15,0,5.3),Vector3(3.2,0,-8.7)]
const BOSS_HP=36
const BOSS_HP_PART=BOSS_HP/3
const SAVE_PATH="user://breakwater.cfg"
var operation=Mode.RELAY
var phase=0
var intermission=-1.
var game_time=0.
var node_index=0
var remaining=0.
var bonus_time=0.
var boss_stage=0
var finale=-1.
var pylons=[]
var field_material:ShaderMaterial
var records=ConfigFile.new()
var new_record=false
var save_runs=false

func setup_operations(save_enabled):
	save_runs=save_enabled
	if save_runs and FileAccess.file_exists(SAVE_PATH):records.load(SAVE_PATH)
	field_material=with_shader("field","field")
	# Keep the two states distinct on WebGL's low dynamic range framebuffer.
	if WEB:
		for color in ["amber","ice","red","bulb"]:
			mats[color].albedo_color=Color.BLACK
			mats[color].emission_energy_multiplier=1.16
	for i in NODE_POSITIONS.size():build_pylon(i)
	for d in bots:
		d.kind="scout"
		d.max_hp=4
		d.fins=attach_fins(d.node)
		if d.index==2:
			d.crown=attach_carrier(d.node)
			d.bubble=geo(d.node,meshes.sphere,"field")
			d.bubble.scale=V(5.37,3.92,3.73)
			d.bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mode_preview(Mode.RELAY)

func build_pylon(i):
	var p=NODE_POSITIONS[i]
	var root=Node3D.new()
	world.add_child(root)
	root.position=p
	space=root
	var body=StaticBody3D.new()
	root.add_child(body)
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=V(1.14,1.96,1.14)
	col.position=U*.98
	body.add_child(col)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var foot=V(s*.47,0,t*.47)
			tube(foot,foot+U*1.86,.061,"graphite")
			tube(foot+U*.25,foot+U*.48,.084,"gold")
			tube(foot+U*1.46,foot+U*1.7,.084,"gold")
		bevel(V(.51*s,1.,0),V(.15,1.21,.51),"saffron")
		for j in 5:box(V(.596*s,.71+j*.13,0),V(.024,.039,.44),"rubber")
	bevel(U*.14,V(1.35,.28,1.35),"rivet")
	bevel(U*.94,V(.99,1.58,.92),"steel")
	bevel(U*1.16+Z*.47,V(.91,.81,.17),"poly")
	bevel(U*1.81,V(1.23,.22,1.23),"gold")
	tube(U*1.89,U*2.09,.42,"steel",20)
	tube(U*2.09,U*2.59,.22,"glass",20)
	for h in [2.1,2.59]:ring(U*h,.63,"steel",Basis.IDENTITY,.16)
	for j in 4:
		var dir=Basis(U,j*PI2)
		label_at(dir*V(0,1.23,.583),"A" if i==0 else "B",.43,"fce6ca",dir)
	flush()
	space=world
	var lamp=light_at(U*2.43,"ffa132",6.,5.7,false,root)
	var signal_band=geo(root,meshes["t20"],"amber",U*2.34)
	signal_band.scale=V(.49,.41,.49)
	var marker=geo(root,meshes["ring0.06"],"amber",U*.047)
	marker.scale=V(4.67,.25,4.67)
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pylons.append({"root":root,"body":body,"lamp":lamp,"band":signal_band,"marker":marker})

func attach_fins(parent):
	var fins=Node3D.new()
	parent.add_child(fins)
	space=fins
	for s in [-1.,1.]:
		var start=V(s*.89,.15,.19)
		var tip=V(s*1.56,1.04,-.59)
		strut(start,tip,.14,"saffron",.39)
		strut(start+Z*.21,tip+Z*.21,.06,"amber",.055)
		strut(tip,tip-Z*.49,.16,"graphite",.19)
		bevel(V(s*.48,-.17,.59),V(.19,.39,.21),"saffron",Basis(Z,-s*.45))
	flush()
	space=world
	return fins

func attach_carrier(parent):
	var hull=Node3D.new()
	parent.add_child(hull)
	space=hull
	# Segmented turbine surrounds, a suspended sensor array and armored spine.
	for s in [-1.,1.]:
		var hub=V(s*1.46,.36,-.29)
		strut(V(s*.38,.14,0),hub,.46,"graphite",.52)
		strut(V(s*.19,.85,-.18),hub,.17,"steel",.28)
		for j in 12:
			var rot=Basis(Z,j*TAU/12.)
			var arm=rot*U
			bevel(hub+arm*.74,V(.37,.22,.52),"saffron" if j%3==0 else "steel",rot)
			box(hub+arm*.75+Z*.275,V(.25,.064,.031),"amber",rot)
			box(hub+arm*.36,V(.067,.64,.21),"poly",rot*Basis(U,.39))
		ring(hub+Z*.16,1.23,"red",Basis(X,PI2),.06)
		ring(hub+Z*.12,1.41,"graphite",Basis(X,PI2),.16)
		tube(hub-Z*.19,hub+Z*.34,.26,"steel",20)
		tube(hub+Z*.34,hub+Z*.378,.13,"bulb",20)
		strut(V(s*.4,-.11,-.16),V(s*.94,-.86,.11),.23,"steel",.29)
		bevel(V(s*.94,-.81,.2),V(.47,.34,.78),"graphite")
		for j in 3:box(V(s*.94,-.9+j*.09,.61),V(.31,.043,.06),"red")
		cable(hub-U*.25,V(s*.62,-.18,.39),.44,.056,"cable")
	bevel(U*.71-Z*.13,V(1.62,.58,1.08),"graphite")
	bevel(U*.99-Z*.13,V(1.33,.18,1.16),"saffron")
	for j in range(-4,5):
		box(V(.145*j,.73,.42),V(.095,.27,.054),"red" if abs(j)<2 else "steel")
	ring(Z*.75,.95,"steel",Basis(X,PI2),.16)
	ring(Z*.8,.79,"amber",Basis(X,PI2),.06)
	label_at(V(0,-.54,.54),"L E V I A T H A N",.078)
	flush()
	space=world
	return hull

func mode_preview(which):
	operation=which
	var night=which==Mode.BLACKOUT
	var dawn=which==Mode.LEVIATHAN
	sun_strength=(.41 if WEB else .17) if night else (1.12 if dawn else 1.)
	sun.light_color=Color("6d99ef" if night else ("ffcf92" if dawn else "d3e5ff"))
	env.ambient_light_energy=(1.36 if WEB else .75) if night else 1.24
	env.ambient_light_sky_contribution=.56 if WEB and night else .74
	env.fog_light_color=Color("233758" if night else ("be9984" if dawn else "7f9ab8"))
	env.fog_density=(.013 if WEB else .0041)*(1.27 if night else 1.)
	env.volumetric_fog_emission=Color("1b3049" if night else ("956452" if dawn else "6586a7"))
	sky_mat.set_shader_parameter("shift",-1. if night else (1. if dawn else 0.))
	lens.set_shader_parameter("amount",.42 if dawn else 1.)
	raining=not dawn
	downpour.visible=(not WEB or quality) and raining
	node_index=0
	for beacon in pylons:
		beacon.root.visible=night
		beacon.body.collision_layer=1 if night else 0
	update_pylons()
	for d in bots:
		d.active=false
		d.node.visible=false
		style_unit(d,"scout")

func style_unit(d,role):
	d.kind=role
	d.fins.visible=role=="dart"
	if d.index==2:
		d.crown.visible=role=="carrier"
		d.bubble.visible=false

func update_pylons():
	for i in pylons.size():
		var p=pylons[i]
		var done=i<node_index
		p.band.material_override=mats.ice if done else mats.amber
		p.marker.material_override=p.band.material_override
		p.marker.visible=i<=node_index
		p.lamp.light_color=Color("62e8ff" if done else "ff9b32")
		p.lamp.light_energy=2. if i!=node_index else 4.8

func link_available():
	return operation==Mode.BLACKOUT or (operation==Mode.RELAY and kills>=quota)

func link_target():
	return NODE_POSITIONS[node_index] if node_index<NODE_POSITIONS.size() and operation==Mode.BLACKOUT else relay

func link_label():
	if operation==Mode.BLACKOUT and node_index<2:return "NODE A" if node_index==0 else "NODE B"
	return "UPLINK"

func carrier_live():
	return bots[2].active and bots[2].kind=="carrier"

func shielded():
	return carrier_live() and (bots[0].active or bots[1].active)

func ticks_label(seconds):
	var t=ceili(maxf(0.,seconds))
	return "%02d:%02d"%[t/60,t%60]

func best_result(index):
	var score=records.get_value("records",NAMES[index],0)
	if not score:return ""
	if index==Mode.SURVIVAL:return "%d DOWN"%score
	return "%.1f S"%score

func store_result(win):
	var endless=operation==Mode.SURVIVAL
	if not save_runs or (not win and not endless):return
	var score=kills if endless else game_time
	var key=NAMES[operation]
	var best=records.get_value("records",key,0)
	new_record=score>0 and (best==0 or (score>best if endless else score<best))
	if new_record:
		records.set_value("records",key,score)
		records.save(SAVE_PATH)
