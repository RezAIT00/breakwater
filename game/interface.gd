extends Control
const B=preload("res://assets/BarlowCondensed-Bold.ttf")
const M=preload("res://assets/IBMPlexMono-Medium.ttf")
const LOGO=preload("res://assets/title.png")
const Ops=preload("res://operations.gd")
const W=Color("edf5f7")
const CY=Color("86deed")
const AM=Color("ffab5e")
const INK=Color("061018")
const G=Color("b5c7ce")
const Y=Vector2.DOWN
const X=Vector2.RIGHT
var game
var buttons=[]
var width
var height
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func txt(p,msg,s=20,c=W,font=M,align=0,drop=true):
	var w=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
	var a=p-X*w*align
	if drop:draw_string_outline(font,a,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s,4,Color(0,.018,.03,.49*c.a))
	draw_string(font,a,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)
func sl(p,q,col,thick=2.):
	draw_line(p,q,col,thick,true)
func rect(p,s,col):draw_rect(Rect2(p,s),col)
func diamond(p,sz,col,stroke=2.):
	for i in 4:sl(p+X.rotated(i*PI*.5)*sz,p+X.rotated((i+1)*PI*.5)*sz,col,stroke)
func bracket(p,sz,col):
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var q=p+Vector2(i,j)*sz
			sl(q,q-X*9*i,col)
			sl(q,q-Y*9*j,col)
func _draw():
	if game==null:return
	width=size.x
	height=size.y
	buttons.clear()
	if game.state=="reel" and not game.in_view:return
	if game.state in ["start","pause","won","lost"]:
		menu()
		return
	if game.soundoff:txt(Vector2(width-68.,72.),"MUTED   [M]",17,G,M,1.)
	var c=size*.5
	var m=Vector2(66.,61.)
	var anchor=m+Y*13.
	var hp=clampf(game.shield,0.,100.)
	var energy=clampf(game.charge,0.,100.)
	var focus=game.focus
	var sh=CY if hp>32 else AM
	var en=CY if energy>19 else AM
	diamond(anchor+X*9-Y*6,12,AM,2.8)
	rect(anchor+X*7-Y*8,Vector2(4,4),AM)
	var live=game.state=="play"
	txt(anchor+X*34,("07    /    "+game.NAMES[game.operation]) if live else "ARRAY   /   07",21,W)
	txt(anchor+X*34+Y*31,game.current_task,27 if game.touch_mode else 21,G)
	var k=Vector2(74.,height-66.)
	rect(k-Y*25,Vector2(9,24),sh)
	rect(k-X*7-Y*18,Vector2(23,9),sh)
	txt(k+X*31,"%03d"%ceili(hp),48,W,B)
	for i in 10:
		var q=k+X*(116+i*18)-Y*14
		rect(q-Vector2(1,1),Vector2(16.,11.),Color(0,.026,.05,.68))
		rect(q,Vector2(14.,9.),sh if hp>i*10 else Color(.47,.57,.64,.54))
	var r=Vector2(width-68,height-66)
	txt(r-X*88-Y*4,"AE–71   /   PULSE",20,W,M,1.)
	txt(r,"%03d"%ceili(energy),51,en,B,1.)
	rect(r+Vector2(-261.,10.),Vector2(261.,5.),Color(.019,.051,.07,.73))
	rect(r+Vector2(-261.,10.),Vector2(2.61*energy,5.),en)
	if game.drained:txt(r+Vector2(0,-62),"RECHARGING",18,AM,M,1.)
	var radius=8.8+game.kick*9.-focus*6.4
	var hit=game.hitmark
	var kill=game.killmark
	for i in 4:
		var n=X.rotated(i*PI*.5)
		if focus<.93:
			sl(c+n*radius,c+n*(radius+8.),Color(0,0,0,.58),3.8)
			sl(c+n*radius,c+n*(radius+8.),Color(1.,1.,1.,1.-focus),1.85)
		if hit>.0 or kill>.0:
			n=n.rotated(PI*.25)
			var color=AM if kill>.0 else W
			color.a=maxf(hit,kill)
			sl(c+n*(12.+hit*7.),c+n*(24.+hit*7.),color,2.55)
	draw_circle(c,3.3,Color(0,0,0,.64))
	draw_circle(c,2.05,CY if focus>.65 else W)
	if focus>.65:draw_arc(c,14.,.54,PI*1.84,34,Color(.34,1.,.95,.51),1.2,true)
	if game.state=="play":
		if game.operation==Ops.Mode.BLACKOUT:
			var time_color=AM if game.remaining<15. else W
			txt(anchor+Vector2(34,85),game.ticks_label(game.remaining),51,time_color,B)
			txt(anchor+Vector2(163,76),"POWER  %d / 2"%game.node_index,22,CY)
			if game.bonus_time>0.:
				txt(anchor+Vector2(34,128),"+15 SEC    /    SHIELD RESTORED",21,CY)
		if game.carrier_live():carrier_status()
		for d in game.bots:
			if not d.node.visible or not d.active:continue
			var p=d.node.global_position
			var rel=game.cam.to_local(p)
			var pos=game.cam.unproject_position(p)
			if rel.z>0. or not Rect2(Vector2(48,48),size-Vector2(96,96)).has_point(pos):
				var v=Vector2(rel.x,-rel.y if rel.z<0 else absf(rel.y)+.01).normalized()
				var a=c+v*minf(width*.38,height*.38)
				draw_colored_polygon(PackedVector2Array([a+v*11.,a-v*6.+v.orthogonal()*7.,a-v*6.-v.orthogonal()*7.]),AM)
			elif d.windup>.0 and d.windup<.61:
				draw_arc(pos,36.,-.5*PI,-.5*PI+TAU*(1.-d.windup/.61),48,AM,2.5,true)
		if game.link_available():link_marker()
		if game.damage>.04:
			draw_arc(c,172.,game.bearing-.36,game.bearing+.36,25,Color(1.,.27,.08,game.damage),4.,true)
		if game.touch_mode:touch_controls()

func carrier_status():
	var boss=game.bots[2]
	var shield=game.shielded()
	var color=AM if shield else Color("fa7658")
	var pos=Vector2(width*.5,75.)
	var label="SHIELDED   /   CLEAR ESCORTS" if shield else "LEVIATHAN"
	txt(pos,label,30,color if shield else W,B,.5)
	var left=pos+Vector2(-231.,14.)
	var ratio=float(boss.hp)/boss.max_hp
	rect(left-Vector2(3,3),Vector2(468,16),Color(.009,.021,.029,.9))
	rect(left,Vector2(462,10),Color(.18,.23,.26))
	rect(left,Vector2(462.*ratio,10),color)
	if game.operation==Ops.Mode.LEVIATHAN:
		for x in [154.,308.]:rect(left+X*(x-2.),Vector2(4,10),INK)

func link_marker():
	var c=size*.5
	var target=game.link_target()
	var p=target+Vector3.UP*3.
	var dist=game.player.position.distance_to(target)
	if dist<2.95:
		var tip="HOLD LINK" if game.touch_mode else "HOLD  E"
		txt(c+Y*115.,tip+"    /    "+game.link_label(),26,W,M,.5)
		rect(c+Vector2(-131.,132.),Vector2(262.,6.),Color(.18,.25,.31,.85))
		rect(c+Vector2(-131.,132.),Vector2(262.*game.link_progress,6.),CY)
		return
	var loc=game.cam.unproject_position(p)
	var rel=game.cam.to_local(p)
	if rel.z>=0. or not Rect2(Vector2(145,165),size-Vector2(290,300)).has_point(loc):
		var dir=Vector2(rel.x,-rel.y).normalized() if rel.z<0. else X*signf(rel.x+.0001)
		loc=c+dir*height*.32
		var a=loc+dir*36.
		draw_colored_polygon(PackedVector2Array([a+dir*12.,a-dir*6.+dir.orthogonal()*9.,a-dir*6.-dir.orthogonal()*9.]),CY)
	diamond(loc,18.,CY,3.)
	txt(loc-Y*34.,game.link_label()+"   %02d M"%roundi(dist),24,W,M,.5)

func touch_controls():
	var base=game.stick_base
	draw_circle(base,119,Color(.01,.05,.08,.35))
	draw_arc(base,119.,0.,TAU,70,Color(1,1,1,.5),3.,true)
	draw_circle(base+game.movement*82.,46,Color(1.,1.,1.,.62))
	for k in game.touch_targets:
		if k=="LINK" and not game.link_available():continue
		var pos=game.touch_targets[k]
		var r=106. if k=="PULSE" else 77.
		var pressed=game.fingers.values().has(k)
		var col=AM if k=="PULSE" else (CY if k=="LINK" else W)
		draw_circle(pos,r,col if pressed else Color(.01,.05,.08,.52))
		draw_arc(pos,r,0.,TAU,60,col,3.,true)
		txt(pos+Y*12.,k,38 if k=="PULSE" else 32,INK if pressed else col,B,.5,false)

func menu_button(box,action,primary=false):
	buttons.append([box,action])
	var on=not game.touch_mode and box.has_point(get_local_mouse_position())
	var fg=INK if on or primary else W
	draw_rect(box,AM if on else (W if primary else Color(.025,.058,.081,.86)))
	var label_size=42 if game.touch_mode else 32
	txt(box.position+Vector2(22,box.size.y*.5+label_size*.33),action,label_size,fg,B,0,false)
	if not game.touch_mode:
		txt(box.position+Vector2(box.size.x-22.,box.size.y*.5+6.),"ENTER" if primary else ">",17,fg,M,1.,false)

func mission_picker(anchor):
	var g=game
	var logo_box=Rect2(anchor+Vector2(-32.,24.),Vector2(952.,160.))
	draw_texture_rect(LOGO,Rect2(logo_box.position+Y*4.,logo_box.size),false,Color(0.,0.,0.,.63))
	draw_texture_rect(LOGO,logo_box,false)
	txt(anchor+Y*246.,"SELECT OPERATION",21,G)
	if not g.touch_mode:txt(anchor+Vector2(896,246),"1 – 4   /   ARROW KEYS",17,G,M,1.)
	for i in g.NAMES.size():
		var a=anchor+Vector2(i*226.,266.)
		var box=Rect2(a,Vector2(218,105))
		var chosen=g.operation==i
		var on=not g.touch_mode and box.has_point(get_local_mouse_position())
		buttons.append([box,i])
		draw_rect(box,Color(.09,.16,.20,.96) if on else Color(.015,.047,.071,.88))
		var color=AM if chosen else (W if on else G)
		rect(a,Vector2(218,4),color if chosen or on else Color(.27,.39,.44,.66))
		txt(a+Vector2(18,36),"0%d"%(i+1),20,color,M)
		var record=g.best_result(i)
		if record!="":txt(a+Vector2(200,36),record,17,CY,M,1.)
		txt(a+Vector2(18,85),g.NAMES[i],39 if g.touch_mode else 36,color,B)
	txt(anchor+Y*425.,g.BRIEF[g.operation],24 if g.touch_mode else 22,W)
	var h=92 if g.touch_mode else 70
	menu_button(Rect2(anchor+Y*474.,Vector2(359,h)),"DEPLOY",true)
	menu_button(Rect2(anchor+Vector2(375,474),Vector2(200,h)),"EXIT")

func menu():
	var g=game
	var start=g.state=="start"
	var anchor=Vector2(108,height*(.18 if start else .24))
	var detail="NORTH ATLANTIC     /     RELAY STATION  07" if start else "OPERATION  0%d     /     %s"%[g.operation+1,g.NAMES[g.operation]]
	var dark=Color(.008,.029,.043,.91)
	var clear=Color(.008,.029,.043,.037)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(width*.79,0.),Vector2(width*.79,height),Vector2(0.,height)]),PackedColorArray([dark,clear,clear,dark]))
	rect(Vector2(width*.79,0.),Vector2(width*.21,height),clear)
	rect(anchor-Y*16,Vector2(5,19),AM)
	txt(anchor+X*26,detail,22,AM)
	if start:
		mission_picker(anchor)
	else:
		var title="PAUSED"
		var sub=g.BRIEF[g.operation]
		var options=["RESUME","RESTART","OPERATIONS"]
		if g.state=="won":
			title=g.CLEARED[g.operation]
			sub=["Transmission confirmed. Relay Station 07 is back online.","Both nodes are stable. The emergency grid is online.","The carrier is down. The skies are clear."][g.operation]
			options=["NEXT MISSION","REDEPLOY","OPERATIONS"] if g.operation<Ops.Mode.LEVIATHAN else ["REDEPLOY","OPERATIONS"]
		elif g.state=="lost":
			title="SIGNAL LOST"
			sub="Break line of sight behind cargo while your shield recovers."
			if g.operation==Ops.Mode.BLACKOUT and g.remaining<=0.:
				title="TIME EXPIRED"
				sub="Each power node adds 15 seconds. You can link under fire."
			if g.operation==Ops.Mode.SURVIVAL:
				title="END OF WATCH"
				sub="Wave %02d reached. The next watch starts on a fresh deck."%g.phase
			options=["REDEPLOY","OPERATIONS"]
		txt(anchor+Y*158.,title,145,W,B)
		txt(anchor+Y*218.,sub,24 if g.touch_mode else 21,G)
		if g.state!="pause":
			var stats="%02d DOWN    /    %.1f SEC"%[g.kills,g.victory_time]
			if g.new_record:stats+="    /    NEW BEST"
			txt(anchor+Y*271.,stats,23,CY)
		else:txt(anchor+Y*271.,g.current_task,21,CY)
		for i in options.size():
			var pos=anchor+Y*(316.+i*(101. if g.touch_mode else 78.))
			menu_button(Rect2(pos,Vector2(418,90) if g.touch_mode else Vector2(342,65)),options[i],i==0)
	var left=Vector2(108.,height-87.)
	if g.touch_mode:
		txt(left,"DRAG LEFT TO MOVE       /       DRAG RIGHT TO LOOK       /       HOLD PULSE TO FIRE",26,G)
		return
	txt(left,"WASD   MOVE      SHIFT   SPRINT      SPACE   JUMP      LMB   PULSE      RMB   FOCUS      E   LINK",18,G)
	txt(Vector2(width-83.,height-87.),"F   FULLSCREEN    /    F3   "+("HIGH" if g.quality else "LITE"),18,G,M,1.)
