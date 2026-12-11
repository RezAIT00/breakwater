extends "res://site.gd"

var projector:Node3D
var emitter:Node3D
var power_meter:Label3D
var prism_light:OmniLight3D
var scout_model:Node3D
var flash_lamp:OmniLight3D

func machine():
	var root=Node3D.new()
	space=root
	# Ceramic body over an articulated graphite chassis. Local +Z faces the viewer.
	soft(O,V(1.14,.73,1.12),"poly")
	bevel(V(0,.265,-.083),V(1.22,.39,.93),"shell")
	bevel(V(0,.31,.31),V(1.12,.25,.47),"graphite",Basis(X,.17))
	bevel(V(0,.427,-.14),V(.76,.15,.81),"steel")
	bevel(V(0,.53,-.192),V(.25,.082,.35),"graphite")
	bevel(V(0,.573,-.192),V(.13,.031,.16),"red")
	bevel(V(0,-.33,-.02),V(.85,.28,.97),"steel")
	bevel(V(0,-.36,.29),V(.82,.24,.41),"graphite",Basis(X,-.32))
	for j in 9:
		bevel(V(j*.069-.276,.501,-.13),V(.038,.048,.56),"poly")
		box(V(j*.069-.276,-.444,.073),V(.039,.055,.36),"poly")
	for s in [-1,1]:
		soft(V(.53*s,.003,.028),V(.28,.59,.96),"steel")
		bevel(V(.56*s,.12,.14),V(.31,.49,.71),"shell",Basis(Z,-s*.21))
		bevel(V(.54*s,-.06,.423),V(.18,.43,.22),"saffron",Basis(Z,-s*.23))
		bevel(V(.496*s,.083,.531),V(.122,.163,.064),"poly")
		for j in 2:box(V(.496*s,.043+j*.076,.567),V(.094,.03,.022),"red")
		for j in 4:
			tube(V(.68*s,.04+j*.058,.074),V(.742*s,.04+j*.058,.074),.018,"poly")
			box(V(.705*s,.039,j*.052-.154),V(.054,.216,.023),"graphite",Basis(X,-.42))
		# Suspension yokes and forward shrouds
		var q=V(1.31*s,.085,-.04)
		for j in [-1,1]:
			strut(V(.55*s,.05,j*.31),q+Z*j*.44,.139,"steel",.116)
			strut(V(.49*s,.016,j*.34),q+Z*j*.51,.093,"saffron",.075)
			tube(V(.58*s,.179,j*.26),q+Z*j*.44+U*.08,.026,"poly")
			tube(V(.67*s,-.07,j*.22),q+Z*j*.31-U*.12,.044,"steel")
		var prev=xfm
		xfm=Transform3D(Basis(Z,.19*s)*Basis(X,-.22),q)
		for y in [-.112,-.076,.073,.109]:
			ring(U*y,1.29,"steel" if abs(y)>.10 else "poly",Basis.IDENTITY,.06)
		ring(O,1.3,"graphite",Basis.IDENTITY,.06)
		ring(-U*.128,1.22,"red",Basis.IDENTITY,.06)
		tube(-U*.135,U*.15,.16,"steel",20)
		tube(-U*.17,-U*.128,.105,"arc",20)
		ball(U*.136,V(.31,.14,.31),"poly")
		for k in 18:
			var a=k*TAU/18.
			var dir=V(cos(a),0,sin(a))
			bevel(dir*.626,V(.117,.21,.223),"shell" if k%6<4 else "saffron",Basis(U,-a))
			if k%3==0:
				tube(dir*.71,dir*.674,.031,"graphite")
				tube(U*.11,dir*.62+U*.11,.023,"steel")
			box(dir*.347,V(.45,.028,.092),"graphite",Basis(U,-a-.15)*Basis(X,-.31))
		xfm=prev
		bevel(V(s*.85,.13,.552),V(.345,.19,.316),"graphite",Basis(Z,s*.144))
		bevel(V(s*.85,.142,.713),V(.246,.097,.036),"poly")
		box(V(s*.85,.141,.739),V(.159,.044,.017),"red")
		strut(V(s*.74,-.12,-.21),V(s*.91,-.55,.16),.087,"graphite")
		strut(V(s*.91,-.55,.16),V(s*.93,-.52,.5),.051,"steel")
		soft(V(.91*s,-.54,.17),V(.174,.152,.286),"poly")
		tube(V(.61*s,.36,-.35),V(.7*s,.712,-.73),.025,"steel")
		tube(V(.7*s,.712,-.73),V(.78*s,1.03,-1.09),.009,"poly")
		tube(V(.21*s,-.2,-.18),V(.18*s,-.48,.39),.065,"steel")
		cable(V(.3*s,-.26,.0),V(.81*s,-.23,.37),.255,.033,"poly",10)
		cable(V(.32*s,-.25,-.16),V(.85*s,-.22,.32),.302,.019,"saffron",10)
		for k in 4:
			bevel(V((.14+.078*k)*s,.326,.544),V(.046,.155,.053),"steel",Basis(Z,-s*.24))
	for spec in [[.244,.55,.391,"poly"],[.508,.6,.356,"steel"],[.6,.632,.337,"graphite"],[.631,.65,.304,"saffron"],[.65,.68,.287,"poly"],[.68,.69,.246,"steel"],[.688,.71,.23,"optic"]]:
		tube(V(0,-.026,spec[0]),V(0,-.026,spec[1]),spec[2],spec[3],40)
	for k in 12:
		var d=V(cos(k*tau/12),sin(k*tau/12),0)
		tube(V(0,-.026,.622)+d*.322,V(0,-.026,.648)+d*.322,.014,"poly",6)
	ball(V(0,-.026,.71),V(.46,.46,.12),"optic")
	ring(V(0,-.026,.751),.365,"red",Basis(X,PI2),.06)
	ball(V(0,-.026,.78),V(.241,.241,.092),"optic")
	ball(V(0,-.026,.819),V(.118,.118,.042),"red")
	box(V(0,-.026,.835),V(.143,.019,.012),"bulb")
	label_at(V(0,.363,.561),"V E S P A",.046,"d0d0c9")
	flush()
	var eye=light_at(V(0,-.05,1.04),"ff2509",.28,2.86)
	eye.name="Eye"
	var search=beam(V(0,-.31,.72),V(0,-.61,1),"ff3311",6.21,10.,16.,false)
	search.light_volumetric_fog_energy=1.7
	search.name="Scanner"
	space=world
	return root

func view_model():
	projector=Node3D.new()
	cam.add_child(projector)
	space=projector
	cast_shadow=false
	# Twin phase guides around a glowing induction core
	bevel(V(0,0,-.09),V(.157,.153,.62),"poly")
	bevel(V(0,-.006,.137),V(.182,.178,.206),"graphite")
	bevel(V(0,-.016,.225),V(.17,.16,.048),"steel")
	bevel(V(0,-.008,.249),V(.148,.131,.017),"poly")
	bevel(V(0,-.012,.263),V(.128,.106,.019),"graphite")
	bevel(V(0,-.004,.276),V(.111,.072,.011),"optic")
	power_meter=label_at(V(0,.002,.283),"100",.031,"a8f7ff",Basis.IDENTITY,true)
	power_meter.shaded=false
	for i in 8:
		box(V(-.038+i*.011,-.025,.283),V(.008,.005,.003),"ice")
	for j in 5:
		box(V(0,-.052-j*.007,.26),V(.117,.003,.008),"poly")
	# End collars
	for spec in [[-.67,-.653,.057,"steel"],[-.653,-.615,.078,"poly"],[-.615,-.603,.078,"saffron"],[-.603,-.571,.083,"graphite"],[-.571,-.561,.078,"ice"],[-.561,-.37,.06,"steel"]]:
		tube(Z*spec[0],Z*spec[1],spec[2],spec[3],40)
	for i in 9:
		var at=-.56+i*.023
		tube(Z*at,Z*(at+.014),.079,"graphite",40)
		tube(Z*(at+.014),Z*(at+.023),.068,"ice",40)
	for s in [-1,1]:
		bevel(V(.079*s,0,-.459),V(.044,.118,.316),"steel")
		bevel(V(.086*s,.051,-.435),V(.048,.036,.285),"shell",Basis(Z,-s*.57))
		bevel(V(.096*s,-.006,-.483),V(.028,.046,.251),"poly")
		tube(V(.071*s,.059,-.55),V(.071*s,.064,-.19),.009,"saffron")
		bevel(V(.075*s,-.014,-.085),V(.064,.161,.439),"shell",Basis(Z,-s*.15))
		bevel(V(.081*s,.046,-.162),V(.06,.062,.316),"steel",Basis(Z,-s*.49))
		bevel(V(.075*s,.043,.1),V(.064,.094,.178),"graphite",Basis(Z,-s*.32))
		bevel(V(.081*s,.074,.109),V(.077,.053,.119),"saffron",Basis(Z,-s*.57))
		bevel(V(.086*s,-.024,.158),V(.043,.149,.16),"poly")
		for j in 10:
			box(V(s*.112,.011,-.272+j*.023),V(.012,.049,.012),"poly",Basis(X,.32))
		for j in [-.27,-.05,.063,.19]:
			tube(V(s*.101,-.029,j),V(s*.118,-.029,j),.012,"steel",10)
			tube(V(s*.118,-.029,j),V(s*.119,-.029,j),.007,"poly",6)
		tube(V(s*.123,-.027,-.289),V(s*.123,-.027,.11),.006,"steel")
		for j in [-.26,-.23,-.20,.073,.103]:
			tube(V(s*.123,-.027,j),V(s*.123,-.027,j+.014),.012,"graphite")
		cable(V(.082*s,-.062,-.41),V(.094*s,-.061,.152),.079,.011,"graphite",18)
		cable(V(.099*s,-.055,-.39),V(.097*s,-.063,.148),.071,.006,"saffron",18)
		for j in 4:
			bevel(V(.083*s,-.046-j*.007,.2),V(.043,.003,.072),"steel")
			box(V(.077*s,.062,.056+j*.025),V(.048,.008,.007),"poly",Basis(Z,-s*.54))
		label_at(V(.116*s,-.001,.033),"AE   /   71",.017,"1b2024",Basis(U,s*PI2))
	for j in 13:
		bevel(V(0,.083,-.386+j*.026),V(.096,.025,.016),"graphite")
	for j in 6:bevel(V(0,.087,.097+j*.024),V(.107,.022,.016),"poly")
	bevel(V(0,.074,-.427),V(.073,.053,.082),"graphite")
	box(V(0,.095,-.382),V(.034,.006,.003),"ice")
	for k in 4:
		box(V(-.084,.096,.073+k*.021),V(.039,.003,.008),"graphite",Basis(Z,.56)*Basis(U,.19))
	# Open optical bridge
	bevel(V(0,.096,.002),V(.133,.041,.171),"graphite")
	bevel(V(0,.123,.024),V(.125,.034,.095),"steel")
	for s in [-1,1]:
		bevel(V(s*.065,.163,.009),V(.016,.104,.074),"graphite",Basis(Z,-s*.105))
		bevel(V(s*.071,.166,.011),V(.011,.084,.049),"steel",Basis(Z,-s*.105))
		strut(V(.07*s,.207,.008),V(.046*s,.235,.008),.017,"graphite",.047)
		bevel(V(.058*s,.134,.056),V(.014,.009,.007),"ice")
		for y in [.109,.166,.204]:
			tube(V(s*.061,y,.036),V(s*.061,y,.052),.006,"steel",10)
		tube(V(.068*s,.147,-.022),V(.094*s,.147,-.022),.026,"poly",20)
		tube(V(.083*s,.147,-.022),V(.088*s,.147,-.022),.027,"saffron",20)
	bevel(V(0,.235,.008),V(.106,.015,.055),"graphite")
	bevel(V(0,.225,.041),V(.092,.004,.005),"steel")
	bevel(V(0,.132,.077),V(.086,.026,.069),"poly")
	box(V(0,.134,.114),V(.041,.005,.005),"ice")
	for j in [-1,1]:
		bevel(V(j*.048,.111,.133),V(.019,.02,.021),"steel")
	# Operator's pressure suit. Layered cuff and articulated glove on the left.
	var wrist=V(-.142,-.112,-.276)
	var elbow=V(-.51,-.39,.244)
	var arm=(wrist-elbow).normalized()
	tube(elbow,wrist,.099,"graphite",20)
	for i in 8:
		var c=elbow.lerp(wrist,.11+i*.089)
		tube(c-arm*.038,c+arm*.04,.11-i*.001,"gauntlet",20)
	for j in [0.,.015,.06,.084,.104]:
		tube(wrist-arm*(j+.017),wrist-arm*j,.099,"saffron" if j==.06 else "poly",20)
	soft(wrist+V(.017,.013,-.035),V(.139,.157,.151),"gauntlet",Basis(Z,-.47))
	for i in 4:
		var k=wrist+V(.046,-.003,-.092+.031*i)
		soft(k,V(.112,.048,.032),"poly",Basis(Z,.43))
		soft(k+V(-.036,.013,0),V(.053,.042,.031),"gauntlet",Basis(Z,.48))
	soft(wrist+V(-.016,.085,.003),V(.053,.149,.065),"gauntlet",Basis(Z,-.34))
	soft(wrist+V(.005,.145,-.017),V(.065,.061,.075),"poly")
	soft(wrist+V(-.014,.133,-.02),V(.032,.046,.054),"steel",Basis(Z,-.26))
	for i in 3:
		bevel(wrist+V(-.047,.035-i*.032,-.037),V(.049,.023,.104),"poly",Basis(Z,-.57))
	bevel(wrist-arm*.168+U*.091,V(.122,.047,.131),"poly",Basis(U,-.53)*Basis(X,.33))
	for i in 3:box(wrist-arm*.168+U*.118+V(.018*i-.023,0,0),V(.009,.005,.052),"steel",Basis(U,-.53)*Basis(X,.33))
	flush()
	var rim=light_at(V(-.06,.21,.09),"a3cfea",.037,.72)
	rim.light_volumetric_fog_energy=0.
	prism_light=light_at(V(-.02,.115,-.467),"51ceff",.018,.33)
	flash_lamp=light_at(V(-.059,.139,-.751),"77e8ff",0.,4.16)
	emitter=Node3D.new()
	emitter.position=V(0,.026,-.711)
	projector.add_child(emitter)
	cast_shadow=true
	space=world

func pose_projector(t,ads,kick,gait,swing,lower,shake):
	var desired=V(.222,-.283,-.625).lerp(V(0,-.181,-.551),ads)
	var j=(1.-ads*.82)
	var bob=V(sin(gait)*.022,abs(cos(gait))*.026-.008,.022*sin(gait*2.0))*swing
	var breath=V(sin(t*2.)*.003,cos(t*1.7)*.003,.003*cos(t*1.31))
	projector.position=desired+(bob+breath)*j+V(.004,kick*.021,kick*.075)+V(.035,-.133,.1)*lower
	projector.rotation=V((.114+.021*swing*cos(gait*2.))*j+kick*.089-lower*.29,.175*j+sin(gait)*swing*.027*j+.19*lower,(-.103+swing*sin(gait)*.033)*j+lower*.45+kick*.014)
	projector.rotation+=V(shake.y,shake.x,shake.x*.68)*.23
	flash_lamp.light_energy=kick**4*4.
