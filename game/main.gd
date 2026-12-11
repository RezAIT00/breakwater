extends "res://operations.gd"

const HUD=preload("res://interface.gd")
var yard_time=0.
var idle_time=0.
var yaw=0.
var pitch=0.
var shake=Vector2.ZERO
var sway=Vector2.ZERO
var footsteps=0.
var stride=0.
var step_clock=0.
var lower=0.
var last_hurt=0.
var next_attack=0.
var recharge_wait=0.
var jump_pending=false
var keyfire=false
var first_press=false
var keyzoom=false
var sensitivity=.00215
var args=[]
var ai_rng=RandomNumberGenerator.new()
var selftest=false
var test_phase=0
var test_clock=0
var review_stills=false
var soundcheck=false
var exiting=false
var victory_time=0.
var drone_voices=[]
var wall_scale=1.
var movement=Vector2.ZERO
var tracking_held=false
var web_pause_callback
var touch_mode=false
var fingers={}
var stick_base=Vector2(267,790)
var touch_targets={
	"PAUSE":Vector2(1790,113),
	"PULSE":Vector2(1684,787),
	"FOCUS":Vector2(1463,844),
	"JUMP":Vector2(1795,565),
	"LINK":Vector2(1458,609)
}

func _ready():
	args=OS.get_cmdline_user_args()
	touch_mode=WEB and "--touch" in args
	soundcheck="--soundcheck" in args
	get_tree().auto_accept_quit=false
	capture_mode="--capture" in args
	benchmark="--review" in args
	selftest="--test" in args
	review_stills="--stills" in args
	muted=capture_mode or benchmark or selftest or review_stills or "--cover" in args
	Input.use_accumulated_input=false
	make_site()
	init_fx()
	view_model()
	scout_model=machine()
	hud=HUD.new()
	hud.game=self
	art.add_child(hud)
	setup_reel()
	if capture_mode or benchmark:
		begin_reel()
		return
	player=CharacterBody3D.new()
	player.collision_layer=2
	player.collision_mask=1
	player.floor_snap_length=.14
	player.floor_stop_on_slope=true
	var hit=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.35
	capsule.height=1.79
	hit.shape=capsule
	hit.position=U*.91
	player.add_child(hit)
	add_child(player)
	player.position=V(0,.05,20.)
	player.safe_margin=.003
	for i in 3:
		var enemy=replay_units[i]
		bots.append({"node":enemy,"active":false,"index":i,"hp":4,"windup":0.,"target":O,"cool":0.,"flash":0.,"time":0.,"speed":3.4,"size":1.,"aim":0.,"home":0.,"swing":0.,"lean":0.,"lock":false})
	for i in [3,4]:replay_units[i].visible=false
	init_hum()
	setup_operations(not muted and not soundcheck)
	if "--lite" in args or touch_mode:set_quality(false)
	state="start"
	menu_pose()
	if "--cover" in args:
		hud.hide()
	if WEB:
		web_pause_callback=JavaScriptBridge.create_callback(_browser_pause)
		JavaScriptBridge.get_interface("window").breakwaterPause=web_pause_callback
		_notify_ready()
	if selftest:print("TEST BOOT ",get_viewport().size)
	if "--deploy" in args:deploy()

func _notify_ready():
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.dispatchEvent(new Event('game-ready'))",true)

func _browser_pause(_args):
	if state=="play":pause_game()

func init_hum():
	if muted:return
	var loop=load("res://assets/hover.wav")
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	for i in 3:
		var speaker=AudioStreamPlayer3D.new()
		speaker.stream=loop
		speaker.volume_db=-18.
		speaker.unit_size=4.8
		speaker.max_distance=35.
		speaker.max_db=-13.
		speaker.attenuation_filter_cutoff_hz=4700.
		replay_units[i].add_child(speaker)
		speaker.play(i*.713)
		drone_voices.append(speaker)

func update_hum():
	for i in drone_voices.size():
		var speaker=drone_voices[i]
		var silent=soundoff or not replay_units[i].visible or state=="pause"
		if speaker.stream_paused!=silent:speaker.stream_paused=silent
		speaker.volume_db=-22. if state=="start" else -15.4
		speaker.pitch_scale=.87+.069*i+.071*sin(yard_time*2.73+i*1.9)

func stop_audio():
	for voice in drone_voices+audio_pool+[soundtrack]:
		if is_instance_valid(voice):
			voice.stream_paused=false
			voice.stop()
			voice.stream=null
	sounds.clear()

func orderly_exit():
	if exiting:return
	if WEB:
		set_capture(false)
		JavaScriptBridge.eval("window.location.reload()",true)
		return
	exiting=true
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_capture(false)
	stop_audio()
	# Let the audio mixer retire playback handles before destroying the tree.
	await get_tree().create_timer(.15,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	stop_audio()
	if is_instance_valid(scout_model):scout_model.free()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():orderly_exit()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="play" and not muted and not soundcheck:
		pause_game()

func menu_pose():
	var t=idle_time
	var p=V(-14.4+sin(.15*t)*2.71,7.7+.67*cos(.17*t),25.+cos(.15*t)*1.33)
	point(p,V(-6.7+sin(.15*t)*.96,9.42,-15.),41.8,.002*cos(t*.26))
	var pos=cam.global_transform*V(3.21+.13*cos(t*.43),.21+.26*sin(t*.85),-10.1+.48*sin(t*.57))
	var hero=2 if operation==Mode.LEVIATHAN else 0
	style_unit(bots[hero],"carrier" if hero==2 else ("dart" if operation==Mode.BLACKOUT else "scout"))
	place_unit(hero,pos,p+X*(-4.+1.73*sin(t*.43)),.11+.16*sin(t*.69),1.29)
	place_unit(1,V(2.11*sin(t*.52),4.32,-5.+2.5*sin(t*.29)),p,-.14)
	dof(11.,.028)
	projector.visible=false

func set_capture(on):
	if touch_mode:
		fingers.clear()
		movement=Vector2.ZERO
		tracking_held=false
		stick_base=Vector2(267,790)
	elif not muted and not soundcheck:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	keyfire=false
	keyzoom=false
	first_press=false
	jump_pending=false

func pause_game():
	if state!="play":return
	state="pause"
	soundtrack.volume_db=-22.
	set_capture(false)
	play_fx("tick",-10.,.71)

func resume():
	state="play"
	set_capture(true)
	soundtrack.volume_db=-14.
	play_fx("tick",-10.)

func operations_menu(which):
	state="start"
	set_capture(false)
	clear_effects()
	mode_preview(which)
	relay_glow.light_energy=1.95
	menu_pose()
	soundtrack.volume_db=-14.
	play_fx("tick",-12.,.8+.12*operation)

func primary_action():
	if state=="pause":return "RESUME"
	if state=="won" and operation<Mode.LEVIATHAN:return "NEXT MISSION"
	return "DEPLOY" if state=="start" else "REDEPLOY"

func activate(option):
	if option is int:
		operations_menu(option)
		return
	match option:
		"DEPLOY","RESTART","REDEPLOY":deploy()
		"RESUME":resume()
		"NEXT MISSION":
			operation+=1
			deploy()
		"OPERATIONS":operations_menu(operation)
		"EXIT":orderly_exit()

func touch_input(event):
	var p=event.position
	var id=event.index
	if event is InputEventScreenTouch:
		if not event.pressed:
			fingers.erase(id)
			keyfire=fingers.values().has("PULSE")
			keyzoom=fingers.values().has("FOCUS")
			tracking_held=fingers.values().has("LINK")
			if not fingers.values().has("move"):
				movement=Vector2.ZERO
				stick_base=Vector2(267,790)
			return
		if state!="play":
			for button in hud.buttons:
				if button[0].has_point(p):
					activate(button[1])
					break
			return
		for key in touch_targets:
			if key=="LINK" and not link_available():continue
			if p.distance_to(touch_targets[key])>(123. if key=="PULSE" else 96.):continue
			fingers[id]=key
			match key:
				"PAUSE":pause_game()
				"PULSE":
					keyfire=true
					first_press=true
				"JUMP":jump_pending=true
				"FOCUS":keyzoom=true
				"LINK":tracking_held=true
			return
		if p.x<830 and not fingers.values().has("move"):
			fingers[id]="move"
			stick_base=p
		else:fingers[id]="look"
	elif event is InputEventScreenDrag and state=="play":
		match fingers.get(id,""):
			"move":movement=((p-stick_base)/124.).limit_length(1.)
			"look","PULSE":
				var change=event.relative*.0026*(1.-.44*focus)
				yaw=wrapf(yaw-change.x,-PI,PI)
				pitch=clampf(pitch-change.y,-1.405,1.4)
				sway=(sway+change*.46).limit_length(.23)

func _input(event):
	if state=="reel" or selftest or review_stills:return
	if touch_mode:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			touch_input(event)
			return
		if event is InputEventMouse:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if state=="play":pause_game()
				elif state=="pause":resume()
				elif state=="start":orderly_exit()
				else:operations_menu(operation)
			KEY_ENTER,KEY_KP_ENTER:
				if state!="play":activate(primary_action())
			KEY_1,KEY_2,KEY_3,KEY_4:
				if state!="play":operations_menu(event.keycode-KEY_1)
			KEY_LEFT,KEY_RIGHT:
				if state=="start":operations_menu(posmod(operation+(1 if event.keycode==KEY_RIGHT else -1),NAMES.size()))
			KEY_F,KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_F3:
				set_quality(not quality)
			KEY_M:
				soundoff=not soundoff
				soundtrack.stream_paused=soundoff
				if soundoff:
					for a in audio_pool:a.stop()
			KEY_R:
				if state in ["pause","won","lost"]:deploy()
			KEY_SPACE:
				if state=="play":jump_pending=true
			KEY_EQUAL,KEY_KP_ADD:sensitivity=minf(.006,sensitivity*1.12)
			KEY_MINUS,KEY_KP_SUBTRACT:sensitivity=maxf(.00044,sensitivity/1.12)
	if event is InputEventMouseButton:
		if state!="play":
			if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				for button in hud.buttons:
					if button[0].has_point(hud.get_local_mouse_position()):
						activate(button[1])
						break
			return
		if event.button_index==MOUSE_BUTTON_LEFT:
			keyfire=event.pressed
			if event.pressed:first_press=true
		elif event.button_index==MOUSE_BUTTON_RIGHT:keyzoom=event.pressed
	if event is InputEventMouseMotion and state=="play":
		var move=event.screen_relative*sensitivity*(1.-.37*focus)
		yaw=wrapf(yaw-move.x,-PI,PI)
		pitch=clampf(pitch-move.y,-1.405,1.4)
		sway=(sway+move*.46).limit_length(.23)
		if is_instance_valid(cam):player_pose(0.)

func deploy():
	clear_effects()
	mode_preview(operation)
	dof(1.)
	relay_glow.light_energy=1.95
	ai_rng.seed=942710
	state="play"
	phase=0
	remaining=NIGHT_LIMIT
	bonus_time=0.
	boss_stage=0
	finale=-1.
	new_record=false
	shield=100.
	charge=100.
	drained=false
	intermission=-1.
	kills=0
	link_progress=0.
	last_hurt=0.
	next_attack=0.
	recharge_wait=0.
	game_time=0.
	yaw=.0
	pitch=.075
	footsteps=0.
	stride=0.
	step_clock=0.
	lower=.89
	focus=0.
	sway=Vector2.ZERO
	movement=Vector2.ZERO
	damage=0.
	tracking_held=false
	player.position=V(0.,.046,20.3)
	player.velocity=O
	wall_scale=1.
	projector.visible=true
	soundtrack.volume_db=-14.
	set_capture(true)
	player_pose(0.)
	spawn_wave()
	play_fx("tick",-6.)

func spawn_unit(i,role,at,hp):
	var d=bots[i]
	var node=d.node
	style_unit(d,role)
	d.active=true
	d.hp=hp
	d.max_hp=hp
	d.size={"scout":.93,"guard":1.32,"dart":.72,"carrier":1.74}[role]
	d.windup=0.
	d.cool=1.28+i*1.07
	d.time=i*2.72
	d.flash=0.
	d.home=[-2.54,2.54,.0][i]
	d.speed=3.9+.54*mini(phase,5)+i*.28
	if role=="dart":d.speed+=2.4
	if role=="carrier":d.speed=3.7
	d.aim=0.
	d.lean=0.
	d.swing=ai_rng.randf_range(.15,.81)
	d.lock=false
	node.position=at
	node.visible=true
	node.look_at(cam.position+Z*.015,U,true)
	node.scale=Vector3.ONE*d.size
	node.get_node("Eye").light_energy=.38
	node.get_node("Scanner").light_energy=5.1

func spawn_wave():
	intermission=-1.
	phase+=1
	if operation==Mode.LEVIATHAN:
		spawn_unit(2,"carrier",V(0.,6.3,-5.),BOSS_HP)
		bots[2].cool=2.2
		play_fx("alarm",-7.,.47)
	else:
		var carrier_wave=operation==Mode.SURVIVAL and phase%5==0
		var level=mini(phase,6)
		for i in 3:
			var role="scout"
			var hp=3+level
			if operation==Mode.RELAY:
				if i==2 and phase==3:
					role="guard"
					hp=10
			elif operation==Mode.BLACKOUT:
				role="dart" if (phase+i)%2 else "scout"
				hp=3 if role=="dart" else 4
			elif carrier_wave and i==2:
				role="carrier"
				hp=18+level
			elif (phase+i)%3==0 or carrier_wave:
				role="dart"
				hp=2+ceili(level*.5)
			elif i==2 and phase>=3:
				role="guard"
				hp=6+level
			var z=[-2.,-12.7,-19.8][mini(phase-1,2)]-i*2.6
			if operation==Mode.RELAY:
				if player.position.z-5.<z:z=-22.+i*.67
			elif phase>1:
				# Keep reinforcements on the far half of the deck.
				z=(-20.+i*2.4) if player.position.z>0. else (19.-i*2.4)
			spawn_unit(i,role,V([-2.54,2.54,0.][i],4.3+i*.43+level*.58,z),hp)
		play_fx("alarm",-11.,.64+.13*level)
	if carrier_live():bots[2].bubble.visible=shielded()
	update_objective()

func start_escort_stage():
	boss_stage+=1
	var pos=bots[2].node.position
	var side=1. if player.position.z>pos.z else -1.
	for i in 2:
		spawn_unit(i,"dart",V(-3.48 if i==0 else 3.48,4.1+i*.7,clampf(pos.z+side*3.,-21.,21.)),2+boss_stage)
	bots[2].bubble.visible=true
	play_fx("alarm",-6.,.63)
	update_objective()

func unit_down(d):
	d.node.visible=false
	d.active=false
	d.windup=0.
	kills+=1
	killmark=1.
	explode(d.node.position,d.size*1.17)
	if carrier_live() and not shielded() and bots[2].bubble.visible:
		bots[2].bubble.visible=false
		play_fx("tick",-4.,1.4)
		spark(bots[2].node.position,1.3,true)
	if operation==Mode.LEVIATHAN:
		if d.kind=="carrier":
			finale=1.75
			boost=.16
			play_fx("tone",-5.)
	elif kills%3==0:
		if operation==Mode.RELAY and kills==quota:play_fx("tone",-6.)
		else:
			intermission=1.9 if operation==Mode.RELAY else 3.8
			if operation==Mode.SURVIVAL:
				shield=minf(100.,shield+25.)
				charge=100.
				drained=false
	update_objective()

func update_objective():
	match operation:
		Mode.BLACKOUT:
			current_task=["Restart node A","Restart node B","Restore the uplink"][node_index]
		Mode.LEVIATHAN:
			current_task="Destroy the escorts" if shielded() else ("Carrier destroyed" if finale>=0. else "Disable the carrier")
		Mode.SURVIVAL:
			current_task="Wave %02d   /   %02d down"%[phase,kills]
			if intermission>0.:current_task="Wave %02d clear   /   +25 shield"%phase
			if shielded():current_task="Wave %02d   /   Destroy the escorts"%phase
		_:
			if kills>=quota:current_task="Restore the uplink"
			elif intermission>0.:current_task="New contacts inbound"
			else:current_task="Wave %d   /   %02d of 09 down"%[phase,kills]

func update_link(dt):
	var using_console=tracking_held if selftest or touch_mode else Input.is_physical_key_pressed(KEY_E)
	if not using_console or player.position.distance_to(link_target())>=2.95:
		link_progress=maxf(0.,link_progress-dt*1.9)
		return
	link_progress=minf(1.,link_progress+dt*.735)
	if link_progress<1.:return
	if operation==Mode.BLACKOUT and node_index<2:
		node_index+=1
		remaining+=BONUS
		bonus_time=2.25
		shield=100.
		charge=100.
		drained=false
		link_progress=0.
		update_pylons()
		update_objective()
		play_fx("tone",-7.,1.1)
	else:finish(true)

func finish(win):
	if state!="play":return
	state="won" if win else "lost"
	victory_time=game_time
	store_result(win)
	set_capture(false)
	keyfire=false
	projector.visible=false
	damage=0.
	play_fx("tone" if win else "hurt",-3.,1. if win else .68)
	if win and operation!=Mode.LEVIATHAN:
		relay_glow.light_energy=6.2
		point(V(-.86,1.63,-18.98),V(0,6.3,-23.),58.)
	elif not win:cam.rotate_object_local(Z,-.124)

func static_trace(a,b):
	var query=PhysicsRayQueryParameters3D.create(a,b,1)
	query.collide_with_areas=false
	return get_world_3d().direct_space_state.intersect_ray(query)

func hit_distance(d,ray_p,ray_d):
	var n=d.node
	var rel=n.to_local(ray_p)
	var v=n.global_basis.inverse()*ray_d
	var best=999.
	for center in [O,X*1.31,-X*1.31]:
		var dims=V(.86,.611,.82) if center==O else V(.677,.29,.66)
		if d.kind=="carrier":
			dims=V(1.28,1.12,1.) if center==O else V(1.,1.14,.84)
		elif d.kind=="dart" and center!=O:
			dims=V(.72,.61,.7)
		var local_dir=v/dims
		var local_o=(rel-center)/dims
		var a=local_dir.length_squared()
		var b=local_o.dot(local_dir)
		var disc=b*b-a*(local_o.length_squared()-1.)
		if disc>=0.:
			var distance=(-b-sqrt(disc))/a
			if distance>.01:best=minf(best,distance)
	return best

func fire_pulse():
	var origin=cam.global_position
	var dir=-cam.global_basis.z
	var hit=static_trace(origin,origin+dir*95.)
	var dist=95. if hit.is_empty() else hit.position.distance_to(origin)
	var unit=null
	for d in bots:
		if not d.active:continue
		var at=hit_distance(d,origin,dir)
		if at<dist:
			dist=at
			unit=d
	var p=origin+dir*dist
	var start=emitter.global_position
	if start.distance_to(origin)>dist:start=origin+dir*maxf(.05,dist*.5)-cam.basis.y*.1
	stream(start,p,true,.78)
	play_fx("pulse",-5.6)
	kick=1.
	next_attack=.133
	charge=maxf(0.,charge-5.75)
	recharge_wait=.45
	if charge<5.75:
		drained=true
		charge=0.
		play_fx("alarm",-7.,.58)
	if unit!=null:
		if unit.kind=="carrier" and shielded():
			unit.flash=.11
			spark(p,.54,true)
			play_fx("tick",-10.,.56)
			return
		hitmark=1.
		unit.hp-=1
		unit.flash=.11
		play_fx("impact",-11.)
		spark(p,.39,unit.hp%2==1)
		if unit.hp<=0:unit_down(unit)
		elif operation==Mode.LEVIATHAN and unit.kind=="carrier" and unit.hp%BOSS_HP_PART==0:
			start_escort_stage()
	elif not hit.is_empty():spark(p,.28,false)

func enemy_hit(origin,target,amount):
	if state!="play":return
	var hit=static_trace(origin,target)
	var dest=hit.position if not hit.is_empty() else target
	stream(origin,dest,false,1.)
	if not hit.is_empty():
		spark(dest,.31)
		return
	var center=player.position+U*1.34
	if center.distance_to(target)>.97:
		spark(target,.36)
		return
	shield=maxf(0.,shield-amount)
	damage=minf(1.,damage+.87)
	boost=.071
	last_hurt=game_time
	var v=cam.to_local(origin)
	bearing=atan2(v.z,v.x)
	play_fx("hurt",-4.,.94)
	if shield<=0.:finish(false)

func think(d,dt):
	if not d.active:return
	d.time+=dt
	d.cool-=dt
	d.flash=maxf(d.flash-dt,0.)
	var n=d.node
	var t=d.time
	var player_center=player.position+1.34*U
	var away=-1. if player.position.z>n.position.z else 1.
	var desired_distance=8.81+2.32*d.index+1.9*sin(.78*t+d.index)
	var goal=V(clampf(d.home+sin(t*1.19)*1.39+player.position.x*.24,-3.91,3.91),3.16+.52*d.index+.73*sin(t*1.87+d.swing),clampf(player.position.z+away*desired_distance,-22.,22.))
	if d.kind=="dart":
		goal.x=clampf(d.home*.95+sin(t*2.2)*2.21,-4.1,4.1)
		goal.y=4.38+1.15*sin(2.95*t)
		goal.z=clampf(player.position.z+away*(7.7+sin(t*1.85)*2.2),-22.,22.)
	elif d.kind=="carrier":
		goal.x=1.38*sin(t*.83)
		goal.y=5.86+.57*sin(t*1.37)
		goal.z=clampf(player.position.z+away*(13.8+2.3*sin(t*.47)),-20.,20.)
	goal.y+=maxf(0.,absf(goal.x)-2.6)*.64
	if goal.z>14.7:goal.y=minf(goal.y,3.62 if d.kind=="carrier" else 4.34)
	if absf(n.position.z-player.position.z)<4.:
		goal.y+=.7
		goal.x=-2.94 if player.position.x>0. else 2.94
	for other in bots:
		if other.index==d.index or not other.active:continue
		var diff=n.position-other.node.position
		if diff.length()<3.91:goal+=diff.normalized()*(3.91-diff.length())*.82
	var velocity=(goal-n.position).limit_length(d.speed)
	if d.windup>0.:velocity*=.48
	var next=n.position+velocity*dt
	next.x=clampf(next.x,-3.97,3.97)
	if absf(next.x)>2.46:next.y=maxf(next.y,3.46)
	if absf(next.z-16.6)<2.:next.y=minf(next.y,4.29)
	n.position=next
	n.look_at(player_center,U,true)
	d.lean=lerpf(d.lean,velocity.x*.049+sin(t*2.03)*.117,1.-exp(-dt*6.))
	n.rotate_object_local(Z,d.lean+d.flash*1.16)
	n.scale=Vector3.ONE*d.size
	var origin=n.global_transform*V(0,0,.83)
	if d.cool<=0. and d.windup<=0. and origin.distance_to(player_center)<25.:
		if static_trace(origin,player_center).is_empty():
			d.windup=.82-.062*mini(phase,5)
			if d.kind=="carrier":d.windup=.98
			if d.kind=="dart":d.windup=.52
			d.target=player_center
			d.lock=true
			play_fx("alarm",-11.,1.02+mini(phase,6)*.045)
		else:d.cool=.25
	var power=0.
	if d.windup>0.:
		d.windup-=dt
		power=clampf(1.-d.windup/.73,0.,1.)
		if d.windup>.24:d.target=player_center
		if d.windup<=0.:
			var harm=12.+mini(phase,5)*2.
			if d.kind=="dart":harm=10.
			if d.kind=="carrier":harm=24.
			enemy_hit(origin,d.target,harm)
			d.cool=ai_rng.randf_range(2.47,3.52)-mini(phase,5)*.143
			if d.kind=="carrier":d.cool=2.4 if shielded() else 1.86-.25*boss_stage
			d.windup=0.
			d.lock=false
			power=0.
	n.get_node("Eye").light_energy=.34+power*power*5.4+d.flash*26.
	n.get_node("Scanner").light_energy=5.+power*22.
	n.get_node("Eye").light_color=Color("80ddff" if d.flash>.01 else "ff2509")

func player_pose(dt):
	var bob=sin(stride*2.)*.032*footsteps
	var roll=sin(stride)*.012*footsteps-player.velocity.x*.00137-sway.x*.062
	var wobble=V(sin(game_time*72.),cos(game_time*62.),sin(game_time*89.))*boost
	cam.position=player.position+U*(1.645+bob)+wobble*.061
	cam.rotation=V(pitch+kick*.007+wobble.x*.021,yaw+wobble.y*.012,roll+wobble.z*.024)
	cam.fov=68.-focus*21.+lower*4.72+kick*.71
	pose_projector(game_time,focus,kick,stride,footsteps,lower,sway)
	projector.position*=wall_scale
	projector.scale=Vector3.ONE*wall_scale
	power_meter.text="%03d"%ceili(charge)

func move_player(dt):
	var move=movement if selftest or review_stills or touch_mode else Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var sprint=(not selftest and (Input.is_physical_key_pressed(KEY_SHIFT) or (touch_mode and move.y<-.91)) and not keyzoom and not keyfire and move.y<0.)
	var max_speed=7.85 if sprint else lerpf(4.86,3.19,focus)
	var vel=Basis(U,yaw)*V(move.x,0.,move.y).limit_length(1.)*max_speed
	var body=player
	var horizontal=V(body.velocity.x,0.,body.velocity.z).move_toward(vel,dt*(37. if body.is_on_floor() else 15.))
	body.velocity.x=horizontal.x
	body.velocity.z=horizontal.z
	if not body.is_on_floor():body.velocity.y-=22.5*dt
	elif jump_pending:
		body.velocity.y=6.2
		play_fx("step",-11.,.74)
	jump_pending=false
	body.move_and_slide()
	body.position.x=clampf(body.position.x,-10.18,10.18)
	body.position.z=clampf(body.position.z,-26.9,25.01)
	var pace=horizontal.length()/5.
	if not body.is_on_floor():pace=0.
	stride+=dt*8.55*pace
	footsteps=lerpf(footsteps,clampf(pace,0.,1.17),1.-exp(-dt*11.))
	step_clock-=dt*pace
	if pace>.06 and step_clock<=0.:
		play_fx("step",-9.,.96,.18)
		step_clock=.36
	lower=lerpf(lower,1. if sprint else 0.,1.-exp(-dt*12.))
	focus=lerpf(focus,1. if keyzoom else 0.,1.-exp(-dt*15.))
	sway*=exp(-dt*12.)

func update_action(dt):
	if finale>=0.:
		finale-=dt
		decay(dt)
		if finale<=0.:finish(true)
		return
	game_time+=dt
	if operation==Mode.BLACKOUT:
		remaining=maxf(0.,remaining-dt)
		bonus_time=maxf(0.,bonus_time-dt)
		if remaining<=0.:
			finish(false)
			return
	decay(dt)
	move_player(dt)
	var eye=player.position+U*1.65
	var fwd=Basis.from_euler(V(pitch,yaw,0.))
	var obstruction=static_trace(eye,eye+fwd*V(.18,-.18,-1.73))
	var desired_scale=1. if obstruction.is_empty() else clampf(eye.distance_to(obstruction.position)*.64,.232,1.)
	wall_scale=minf(wall_scale+dt*2.5,desired_scale)
	player_pose(dt)
	if intermission>0.:
		intermission-=dt
		if intermission<=0.:spawn_wave()
	for d in bots:
		if state=="play":think(d,dt)
	if state!="play":return
	if carrier_live():
		field_material.set_shader_parameter("clock",game_time)
		field_material.set_shader_parameter("impact",bots[2].flash*8.)
	next_attack-=dt
	recharge_wait-=dt
	if recharge_wait<=0.:
		charge=minf(100.,charge+dt*(41. if drained else 31.))
		if drained and charge>=65.:
			drained=false
			play_fx("tick",-7.,1.24)
	if game_time-last_hurt>3.6 and shield<100.:
		shield=minf(100.,shield+dt*14.)
	if (keyfire or first_press) and next_attack<=0. and not drained:
		fire_pulse()
		first_press=false
		player_pose(0.)
	if link_available():update_link(dt)

func _physics_process(dt):
	if state=="reel":return
	if selftest:run_checks()
	if state=="play":update_action(dt)

func _process(dt):
	if "--cover" in args:
		test_clock+=1
		if test_clock==38:
			get_viewport().get_texture().get_image().save_jpg("res://../docs/relay.jpg",.96)
			get_tree().quit()
			return
	if state=="reel":
		replay_step()
		return
	update_hum()
	if state=="pause":
		if review_stills:review_frames()
		hud.queue_redraw()
		return
	yard_time+=dt
	if state=="start":
		idle_time+=dt
		menu_pose()
	if state=="play":player_pose(dt)
	var lightning=0.
	var period=fmod(yard_time,21.4)
	if raining and period>11.6 and period<12.:
		lightning=.34*exp(-absf(period-11.72)*27.)+.27*exp(-absf(period-11.86)*44.)
	finish_frame(yard_time,dt,lightning)
	if review_stills:review_frames()
	if soundcheck:
		test_clock+=1
		if test_clock==31:
			deploy()
			keyfire=true
		if test_clock==130:
			print("AUDIO SMOKE COMPLETE")
			orderly_exit()

func review_frames():
	test_clock+=1
	if test_clock in [25,59,104,149,188,221]:
		get_viewport().get_texture().get_image().save_jpg("res://buildtools/play%d.jpg"%test_clock,.97)
	if test_clock==26:deploy()
	if test_clock==60:movement=Vector2(0.,-1.)
	if test_clock==106:keyzoom=true
	if test_clock==152:pause_game()
	if test_clock==190:resume()
	if test_clock==230:get_tree().quit()

func test_track(d):
	var to=(d.node.position-cam.position).normalized()
	pitch=asin(to.y)
	yaw=atan2(-to.x,-to.z)
	keyfire=true

func run_checks():
	test_clock+=1
	if test_clock>9000:
		push_error("TEST TIMEOUT %d at %s / %s / %s"%[test_phase,player.position,current_task,state])
		get_tree().quit(1)
		return
	match test_phase:
		0:
			deploy()
			movement=Vector2(0.,-1.)
			test_phase=1
		1:
			if test_clock==34:jump_pending=true
			if test_clock==48:
				assert(player.position.z<18. and player.position.y>.25)
				print("TEST MOVE AND JUMP OK")
				movement=Vector2.ZERO
			if test_clock==76:
				pause_game()
				assert(state=="pause")
				print("TEST PAUSE OK")
				test_phase=2
		2:
			resume()
			assert(state=="play")
			test_phase=3
		3:
			if state=="lost":
				print("TEST LOSS AT ",game_time)
				deploy()
				assert(shield==100. and kills==0 and state=="play")
				test_phase=4
		4:
			if kills>=quota:
				keyfire=false
				test_phase=5
				print("TEST CLEARED ALL WAVES ",game_time)
				return
			keyfire=false
			for d in bots:
				if d.active:
					test_track(d)
					break
		5:
			yaw=0.
			pitch=0.
			movement=Vector2(0.,-1.)
			if player.position.distance_to(relay)<2.54:
				movement=Vector2.ZERO
				tracking_held=true
				test_phase=6
		6:
			if state=="won":
				print("TEST WIN ",game_time," total ticks ",test_clock)
				deploy()
				assert(link_progress==0. and state=="play" and phase==1)
				pause_game()
				activate("OPERATIONS")
				activate(Mode.BLACKOUT)
				activate(primary_action())
				assert(node_index==0 and remaining==NIGHT_LIMIT)
				remaining=.001
				test_phase=7
		7:
			assert(state=="lost" and remaining==0.)
			activate("REDEPLOY")
			pause_game()
			assert(remaining==NIGHT_LIMIT and state=="pause")
			test_phase=8
		8:
			assert(remaining==NIGHT_LIMIT)
			activate("RESUME")
			test_phase=9
		9:
			# Walk between objectives using the same collision and link checks as a player.
			if state=="won":
				assert(node_index==2 and remaining>NIGHT_LIMIT and kills==0)
				print("TEST BLACKOUT TIMEOUT, RETRY, BOTH NODES AND UPLINK OK ",game_time)
				activate(primary_action())
				assert(operation==Mode.LEVIATHAN and carrier_live() and not shielded())
				test_phase=10
				return
			var point_at=link_target()
			var lane_x=clampf(point_at.x,-1.45,1.45)
			var delta=Vector2(lane_x-player.position.x,point_at.z+1.3-player.position.z)
			tracking_held=player.position.distance_to(point_at)<2.68
			movement=Vector2.ZERO if tracking_held else delta.normalized()
		10,11,12:
			if state=="won":
				assert(kills==5 and boss_stage==2 and test_phase==12)
				print("TEST LEVIATHAN BOTH ESCORT STAGES AND FINALE OK ",game_time)
				activate("OPERATIONS")
				activate(Mode.SURVIVAL)
				activate(primary_action())
				test_phase=13
				return
			movement=Vector2(1. if fmod(game_time,2.)<1. else -1.,0.)
			keyfire=false
			if test_phase<10+boss_stage:
				assert(shielded() and bots[2].bubble.visible)
				test_track(bots[2])
				player_pose(0.)
				var hp=bots[2].hp
				bots[2].flash=0.
				fire_pulse()
				assert(bots[2].hp==hp and bots[2].flash>0.)
				test_phase+=1
			for d in bots:
				if d.active:
					test_track(d)
					break
		13:
			if phase==6:
				assert(kills==15 and not carrier_live() and shield==100. and charge==100.)
				finish(false)
				activate("REDEPLOY")
				assert(phase==1 and kills==0 and operation==Mode.SURVIVAL)
				print("TEST SURVIVAL WAVE 6 AND RESTART OK")
				print("TEST COMPLETE")
				get_tree().quit()
				return
			if intermission>0.:return
			assert(shielded()==(phase==5))
			shield=75.
			charge=10.
			for d in bots:unit_down(d)
