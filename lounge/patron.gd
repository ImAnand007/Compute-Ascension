extends RefCounted

# Body space faces +Z. The pelvis carries the spine, while limbs aim at
# independent targets so hands can stay on the desk as the chest moves.
const SKIN=["b58160","c88c65","8c533a","a97450","e3ac91"]
const HAIR=["24171a","22171a","1b141a","281b19","874122"]
const CLOTH=["83384e","2c6262","a86c43","4d5366","416256"]
const PANTS=["242738","434647","232f39","59483d","364157"]
const INK="151623"
const CREAM="f8ead2"
const STRIDE_LENGTH=1.24
const CLOTH_SHADER=preload("res://lounge/patron_cloth.gdshader")
var w
var who
var body
var spine
var head
var face_surface
var headset
var pad
var visor
var cue
var limbs=[]
var blend=0.
var walk=0.
var gesture_time=0.
var look=Vector2.ZERO
var steer=0.
var play_hands=[Vector3.ZERO,Vector3.ZERO]
var last_game=-1
var emote=""
var emote_clock=0.
var attention=Vector2.ZERO
var jaw=0.
var skin
var hair
var cloth
var pants
var seam
var height
var width
var hands=[]
var shoes=[]
var denim
var jacket_mat
var cuffs
var fingers=[]

# Rows specify height, half-width, half-depth and forward offset. Faces
# use a denser surface with additional local relief and blended temple UVs.
func loft(parent,rows,tint,face=false):
	var key="patron/"+str(who if face else rows)
	if w.surfaces.has(key):
		return w.mesh(parent,w.surfaces[key],Vector3.ZERO,tint)
	var n=64 if face else 20
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	for r in rows:
		for j in n:
			var theta=TAU*j/n
			var x=sin(theta)*r[1]
			var y=r[0]
			var z=cos(theta)*r[2]+r[3]
			if face:
				var front=smoothstep(.04,.76,cos(theta))
				var nose=exp(-pow(x/.013,2)-pow((y+.026)/.019,2))*[.016,.015,.022,.022,.017][who]
				var bridge=exp(-pow(x/.012,2)-pow((y+.005)/.033,2))*.009
				var socket=exp(-pow((absf(x)-.033)/.025,2)-pow((y-.009)/.013,2))*.0065
				var cheek=exp(-pow((absf(x)-.042)/.028,2)-pow((y+.027)/.022,2))*.005
				var lips=exp(-pow(x/.026,2)-pow((y+.064)/.014,2))*.005
				z+=front*(nose+bridge-socket+cheek+lips)
				var eye_y=[204.,194.,191.,195.,201.][who]
				var px=Vector2(256.+x*2550.,eye_y+(.009-y)*2410.)
				uv.append((Vector2(who%3,who/3)+px.clamp(Vector2(2,2),Vector2(509,509))/512.)/Vector2(3,2))
				var alpha=smoothstep(.10,.49,cos(theta))*smoothstep(-.117,-.095,y)*(1.-smoothstep(.079,.095,y))
				colors.append(Color(1,1,1,alpha))
			vertices.append(Vector3(x,y,z))
	var total=vertices.size()
	for i in total:
		var j=i%n
		var next=i-j+(j+1)%n
		var prev=i-j+(j+n-1)%n
		var up=vertices[i+n if i+n<total else i]-vertices[i-n if i>=n else i]
		normals.append((vertices[next]-vertices[prev]).cross(up).normalized())
		if i+n<total:
			indices.append_array(PackedInt32Array([i,i+n,next,next,i+n,next+n]))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=indices
	if face:
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_COLOR]=colors
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	w.surfaces[key]=shape
	return w.mesh(parent,shape,Vector3.ZERO,tint)

func build_face():
	var key="face/"+str(who)
	if not w.materials.has(key): w.materials[key]=face_material()
	var m=w.materials[key]
	sculpt(m)

func face_material():
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
uniform sampler2D portraits : source_color, filter_linear_mipmap;
uniform vec3 tone : source_color;
uniform vec2 tile;
uniform vec2 eyes;
uniform float eye_line;
instance uniform float blink = 0.0;
instance uniform float speech = 0.0;
void vertex(){
	float jaw_weight = (1.0 - smoothstep(-0.074, -0.040, VERTEX.y))
		* smoothstep(-0.002, 0.072, VERTEX.z);
	VERTEX.y -= 0.009 * speech * jaw_weight;
}
void fragment(){
	vec2 local = UV * vec2(3.0, 2.0) - tile;
	float eye = min(abs(local.x - eyes.x), abs(local.x - eyes.y));
	float lid = (1.0 - smoothstep(0.074, 0.103, eye))
		* (1.0 - smoothstep(0.027, 0.064, abs(local.y - eye_line)));
	vec3 portrait = texture(portraits, UV - vec2(0.0, lid * blink * 0.029)).rgb;
	float shut = (1.0 - smoothstep(0.001, 0.006, abs(local.y - eye_line - 0.012)));
	portrait *= 1.0 - blink * shut * (1.0 - smoothstep(0.040, 0.088, eye)) * 0.35;
	ALBEDO = mix(tone, portrait, COLOR.a);
	ROUGHNESS = 0.76;
	SPECULAR = 0.22;
}
"""
	m.set_shader_parameter("portraits",w.faces)
	m.set_shader_parameter("tone",Color(skin))
	m.set_shader_parameter("tile",Vector2(who%3, floori(who/3.)))
	m.set_shader_parameter("eyes",[Vector2(.32,.671),Vector2(.33,.667),Vector2(.31,.688),Vector2(.29,.679),Vector2(.315,.67)][who])
	m.set_shader_parameter("eye_line",[.403,.384,.384,.388,.4][who])
	return m

func sculpt(m):
	var profile=[
		[-.117,.006,.012,.055],[-.11,.032,.044,.031],[-.088,.057,.066,.014],
		[-.058,.068,.079,.005],[-.024,.076,.094,-.007],[.012,.079,.097,-.009],
		[.042,.08,.098,-.009],[.077,.076,.091,-.011],[.102,.062,.071,-.017],
		[.125,.034,.044,-.018],[.132,.002,.004,-.018]]
	var rows=[]
	for i in profile.size()-1:
		for j in 6:
			var row=[]
			for a in 4: row.append(lerpf(profile[i][a],profile[i+1][a],j/6.))
			row[1]*=lerpf([.87,.92,1.04,.97,.88][who],1.,smoothstep(-.093,.054,row[0]))
			rows.append(row)
	face_surface=loft(head,rows,m,true)
	var hair_tint=Color(hair).lightened(.105).to_html(false)
	for side in [-1,1]:
		var ear=w.oval(head,side*.078,-.015,-.016,.022,.053,.030,skin)
		ear.rotation.x=-.14
		w.oval(head,side*.082,-.012,-.0005,.012,.031,.006,Color(skin).darkened(.21).to_html(false))
		w.oval(head,side*.077,-.021,.001,.011,.026,.009,skin)
		w.oval(head,side*.073,.028,-.039,.031,.119,.095,textile(hair))
	w.oval(head,0,.073,-.036,.178,.161,.191,textile(hair))
	w.oval(head,0,.009,-.071,.158,.174,.099,textile(hair))
	w.oval(head,0,.104,.013,.155,.089,.132,textile(hair))
	if who in [0,4]:
		w.oval(head,.015,.14,-.122,.095,.104,.098,textile(hair))
		w.oval(head,0,-.015,-.144,.083,.263,.074,textile(hair)).rotation.x=-.21
		for side in [-1,1]:
			w.oval(head,side*.073,.049,.035,.023,.113,.042,textile(hair)).rotation.z=side*.139
			w.oval(head,side*.085,-.036,-.003,.008,.009,.008,"c1a077")
	elif who==1:
		for i in 9:
			w.oval(head,(i-4)*.016,.107+sin(i*.6)*.012,.027,.041,.06,.093,textile(hair_tint)).rotation.z=-.58
	elif who==3:
		w.oval(head,0,.101,-.019,.206,.132,.235,INK)
		w.oval(head,0,.078,.092,.192,.021,.157,cloth).rotation.x=.095
		w.box(head,0,.118,.089,.044,.019,.002,CREAM)
	else:
		for i in 21:
			w.oval(head,.062*sin(i*2.4),.111+.012*sin(i),.061*cos(i*2.4),.038,.046,.045,textile(hair_tint))
	headset=w.group(head)
	if who in [0,2,3]:
		var band=w.ring(headset,0,.046,-.012,.124,.013,INK)
		band.scale.z=.68
		for side in [-1,1]:
			w.oval(headset,side*.094,.001,-.008,.031,.092,.079,INK)
			w.oval(headset,side*.109,.001,-.008,.015,.077,.069,cloth)
			w.oval(headset,side*.118,.001,-.008,.005,.025,.026,w.accent,.25)
	visor=w.group(head,0,.008,.093)
	w.box(visor,0,0,0,.203,.098,.097,CREAM,.032)
	w.box(visor,0,0,.045,.186,.08,.024,INK,.011)
	w.box(visor,0,0,.059,.068,.007,.004,w.accent,0.,1.2)
	for side in [-1,1]: w.box(visor,side*.085,0,-.096,.018,.039,.183,INK,.006)

func textile(tint):
	var key="textile/"+tint
	if not w.materials.has(key): w.materials[key]=w.finish(tint,1)
	return w.materials[key]

func garment(rows,tint):
	var key="garment/"+tint
	if not w.materials.has(key):
		var fabric=ShaderMaterial.new()
		fabric.shader=CLOTH_SHADER
		fabric.set_shader_parameter("tint",Color(tint))
		w.materials[key]=fabric
	var mesh=loft(body,rows,w.materials[key])
	# The shader folds the whole garment around the joint in body space.
	mesh.custom_aabb=AABB(Vector3(-1.,-1.1,-1.),Vector3(2.,1.9,2.))
	return mesh

func build(models,index):
	w=models
	who=index
	skin=SKIN[who]
	hair=HAIR[who]
	cloth=CLOTH[who]
	pants=PANTS[who]
	seam=Color(cloth).darkened(.29).to_html(false)
	jacket_mat=textile(cloth)
	denim=textile(pants)
	cuffs=textile(seam)
	height=[.973,1.025,1.097,1.044,.949][who]
	width=[.91,.96,1.095,1.03,.88][who]
	var actor=w.group(w)
	body=w.group(actor)
	spine=w.group(body)
	head=w.group(spine,0,.689,.031)
	head.scale=Vector3.ONE*1.048
	spine.scale.y=height
	build_face()
	w.oval(body,0,-.023,0,.356,.211,.276,denim)
	w.drum(spine,0,.564,.003,.063,.17,skin,.052)
	var jacket=loft(spine,[[-.028,.177,.128,0],[.025,.182,.13,0],[.047,.199,.149,0],[.073,.198,.146,.004],
		[.092,.192,.14,.003],[.154,.192,.139,0],[.213,.179,.134,0],[.233,.184,.133,0],[.244,.18,.129,0],
		[.332,.196,.135,0],[.397,.211,.137,.004],[.45,.224,.123,-.005],[.494,.218,.105,-.01],[.513,.184,.097,-.01],[.538,.087,.08,0]],jacket_mat)
	jacket.scale.x=width
	w.drum(spine,0,.003,0,.191,.065,cuffs,.196).scale=Vector3(width,1,.767)
	if who in [0,2]:
		w.oval(spine,0,.451,-.103,.268,.229,.182,jacket_mat)
		w.drum(spine,0,.518,-.008,.118,.054,cuffs,.088).scale.z=.83
		for side in [-1,1]:
			w.drum(spine,side*.042,.447,.126,.0028,.155,"b6aba0").rotation.x=-.21
			w.box(spine,side*.102,.139,.128,.006,.081,.006,seam).rotation.z=side*.54
	elif who in [1,3]:
		w.drum(spine,0,.529,-.006,.113,.039,cuffs,.083).scale.z=.84
		w.box(spine,0,.279,.139,.012,.453,.012,seam,.005)
		w.box(spine,0,.461,.126,.013,.036,.013,"7f7b74",.004)
		w.box(spine,-.096,.359,.128,.093,.012,.009,seam,.003).rotation.y=-.24
	else:
		w.drum(spine,0,.53,0,.088,.027,cuffs,.083).scale.z=.93
		for row in 4:
			w.oval(spine,0,.407-row*.074,.136,.01,.01,.007,seam)
	pad=w.group(body)
	w.box(pad,0,0,0,.182,.049,.123,INK,.024)
	cue=w.drum(body,0,0,0,.016,1.27,"c79151",.008)
	cue.rotation.x=PI/2
	for side in [-1,1]:
		w.oval(pad,side*.081,0,-.025,.065,.069,.156,INK)
		w.drum(pad,side*.047,.03,-.016,.014,.018,w.accent)
		var leg=garment([[-1.024,.046,.044,0],[-.979,.051,.052,0],[-.885,.049,.05,.002],
			[-.812,.055,.057,.003],[-.742,.061,.064,-.002],[-.664,.069,.067,-.006],[-.60,.065,.067,-.006],
			[-.55,.068,.07,.002],[-.512,.066,.069,.005],[-.462,.074,.08,0],[-.384,.08,.087,.002],
			[-.247,.093,.1,.001],[-.093,.099,.105,0],[.05,.097,.103,-.005],[.10,.065,.067,-.008]],pants)
		var foot=w.group(body)
		var sleeve=garment([[-1.018,.038,.036,0],[-.991,.043,.041,0],[-.937,.042,.042,0],
			[-.882,.045,.046,.002],[-.772,.051,.049,.002],[-.688,.054,.056,-.002],[-.60,.056,.056,0],
			[-.553,.054,.055,-.003],[-.498,.06,.062,-.002],[-.428,.063,.065,0],[-.306,.067,.071,0],
			[-.166,.067,.075,0],[-.01,.063,.076,0],[.065,.054,.063,0],[.112,.033,.047,0],[.145,.001,.001,0]],cloth)
		var hand=w.group(body)
		limbs.append([leg,sleeve])
		hands.append(hand)
		shoes.append(foot)
		w.box(foot,0,-.064,.044,.114,.03,.246,"ada498" if who!=3 else "534840",.015)
		w.oval(foot,0,-.033,.049,.111,.081,.242,textile(INK if who!=3 else pants))
		w.oval(foot,0,.002,.005,.107,.113,.15,textile(pants))
		w.oval(foot,side*.051,-.028,.047,.011,.034,.116,cloth).rotation.x=.27
		for j in 4: w.box(foot,0,.026-.01*j,.043+.02*j,.066,.005,.009,"b3ada6",.002)
		w.oval(hand,0,0,0,.073,.039,.093,skin)
		for finger in 4:
			fingers.append(w.oval(hand,(finger-1.5)*.016,-.009,.046,.016,.029,.057-.006*absf(finger-1.3),skin))
		w.oval(hand,-side*.033,-.013,.008,.029,.026,.068,skin).rotation.y=-side*.54
	actor.set_meta("rig",self)
	animate(0.,false,-1,false,0.,true,null)
	return actor

# Analytic two-link solution. The pole points at the front of the knee
# or the outside of the elbow, so bending stays consistent through a turn.
func bend(mesh,start,end,pole,a,b):
	var dir=start.direction_to(end)
	var length=clampf(start.distance_to(end),absf(a-b)+.001,a+b-.001)
	var along=(a*a-b*b+length*length)/(2.*length)
	var joint=start+dir*along+(pole-dir*pole.dot(dir)).normalized()*sqrt(maxf(0.,a*a-along*along))
	mesh.position=joint
	mesh.set_instance_shader_parameter("upper",start-joint)
	mesh.set_instance_shader_parameter("lower",end-joint)

func react(action):
	emote=action
	emote_clock=0.

func animate(t,moving,game,waiting,dt,restore,driver,gait=-1.,talking=false,partner=Vector2.ZERO,speech=0.):
	if game>=0 and game!=last_game:
		look=Vector2.ZERO
		steer=0.
		last_game=game
	var k=last_game
	var playing=game>=0
	var seated=k in [0,1,3]
	var target_blend=float(playing)
	var pace=float(moving) if gait<0. else gait
	var responsive=1. if restore else 1.-exp(-dt*14.)
	attention=attention.lerp(partner if talking else Vector2.ZERO,responsive*.55)
	emote_clock+=dt
	var cue_length=1.42 if emote in ["win","loss"] else .92
	var cue_strength=smoothstep(0.,.19,emote_clock)*(1.-smoothstep(cue_length*.48,cue_length,emote_clock))
	var celebrating=emote=="win"
	var disappointed=emote=="loss"
	var chatting=emote in ["greet","nod","call"]
	var restrained=k in [4,5,6] and blend>.5
	blend=target_blend if restore else move_toward(blend,target_blend,dt*(1.44 if seated else 2.4))
	walk=lerpf(walk,pace,responsive)
	gesture_time=t if restore else gesture_time+dt
	var clock=gesture_time+who*.71
	var mix=smoothstep(0.,.82,blend)
	var reach_in=smoothstep(.35,1.,blend)
	var stride=walk*(1.-mix)
	var sway=sin(t)
	var breath=sin(clock*2.7)
	var wave=sin(clock*2.1)
	var beat=sin(clock*7.6)
	var demo=driver.game if driver else null
	var gaze=Vector2.ZERO
	if k==0 and demo: gaze=(demo.pointer-Vector2(440,190))/Vector2(880,380)
	if k==4 and demo: gaze=(demo.pointer-Vector2(440,190))/Vector2(650,400)
	if k==3 and driver: steer=driver.wheel.rotation.z
	look=look.lerp(gaze,responsive*.65)
	var lean=[.188,.052,.095,.134,.042,.70,.388,.087,.253][maxi(0,k)]
	var stand=.917*height
	var floor_y=.077 if k in [4,7] else (.175 if k==3 else 0.)
	var pelvis=.59 if seated else stand+floor_y
	if k in [5,6]: pelvis-=.075
	if k==7: pelvis-=.062+.038*absf(beat)
	var weight_shift=sin(PI*mix) if seated else 0.
	var y=lerpf(stand-(.022+.013*cos(2.*t))*stride,pelvis,mix)
	var x=.025*sway*stride+.008*wave*(1.-stride)
	if k==7: x+=beat*.16*reach_in
	if k==6: x+=.084*wave*reach_in
	body.position=Vector3(x,y,-.06*weight_shift)
	spine.rotation=Vector3(.03+lean*mix+.205*weight_shift+.009*breath,
		-.091*cos(t)*stride+.065*steer*reach_in,-.036*stride*sway-.036*wave*reach_in)
	head.rotation=Vector3(.014*breath-mix*lean*.57,
		.12*sin(clock*.87)*(1.-maxf(stride,mix))-.38*look.x*reach_in,.024*wave)
	if k==4: head.rotation+=Vector3((.13+look.y*.43),-.26*look.x,0.)*reach_in
	if k in [5,6,8]: head.rotation.x+=mix*.39
	if k==0: head.rotation.x+=.23*look.y*reach_in
	if waiting: head.rotation.y+=.055*sin(clock*1.47)*(1.-stride)
	head.rotation.y+=attention.x
	head.rotation.x+=attention.y
	if celebrating:
		spine.rotation.x-=cue_strength*(.11+float(who%3)*.035)
		head.rotation.x-=cue_strength*.12*cos(emote_clock*11.)
	elif disappointed:
		spine.rotation.x+=cue_strength*(.089+float(who%3)*.022)
		head.rotation.x+=cue_strength*.23
		head.rotation.y+=cue_strength*.14*sin(emote_clock*12.)
	elif chatting:
		head.rotation.x+=cue_strength*.15*sin(emote_clock*9.)
	var blink_clock=fposmod(clock+.19*sin(clock*.67),3.7)-1.91
	var blink=smoothstep(-.1,0.,blink_clock)*(1.-smoothstep(0.,.13,blink_clock))
	face_surface.set_instance_shader_parameter("blink",blink)
	jaw=lerpf(jaw,speech,1.-exp(-dt*24.))
	face_surface.set_instance_shader_parameter("speech",jaw)
	pad.visible=k==1 and reach_in>.81
	var jump=0. if not demo or k!=1 else clampf((288.-demo.pos.y)/91.,0.,1.)
	pad.position=Vector3(.018*wave,.26+.045*jump,.365+.015*weight_shift)
	pad.rotation=Vector3(-.19-.21*jump,.049*wave,.09*wave)
	visor.visible=k==4 and reach_in>.72
	headset.visible=k==0 and reach_in>.77
	cue.visible=k==5 and reach_in>.72
	var stroke=sin(3.2*clock)*.07
	if k==5 and demo: stroke=.092*clampf(demo.items[0].v.length()/840.,0.,1.)-.043
	cue.position=Vector3(-.109,.984-y,.492+stroke)
	for i in 2:
		var side=i*2-1
		var leg=limbs[i]
		var u=fposmod(t/TAU+.5*i,1.)
		var swing=clampf((u-.58)/.42,0.,1.)
		var lift=pow(maxf(0.,sin(PI*swing)),1.4)
		var z=STRIDE_LENGTH*(.29-u) if u<.58 else STRIDE_LENGTH*.58*(smoothstep(0.,1.,swing)-.5)
		var foot=shoes[i]
		var ankle=Vector3(.104*side,.079+.143*lift*stride,.012+z*stride)
		var tap=maxf(0.,-side*beat) if k==7 else 0.
		var reach=.44 if seated else (.098*side if k in [4,5,6] else .04)
		var spread=.132 if seated else .181
		if k==7:
			spread+=.207*absf(beat)
			reach=.21*side*wave
		var planted=Vector3(spread*side,floor_y+.079+tap*.128,reach)
		ankle=ankle.lerp(planted,smoothstep(.04,.74,blend))
		ankle.y+=.041*weight_shift*(.64 if i==0 else 1.)
		foot.position=ankle-body.position
		var roll=sin(TAU*swing)*.29*lift
		foot.rotation=Vector3(roll*stride+.12*tap*mix,-side*.092,0.)
		bend(leg[0],Vector3(.092*side,0,0),foot.position,Vector3(side*.136,0,1),.443*height,.437*height)
		var shoulder=spine.transform*Vector3(.188*side*width,.437,-.002)
		var hand=hands[i]
		var palm=Vector3(side*.231,.826*height-y,-z*stride*.62+.039)
		palm.y+=absf(z)*stride*.26
		if waiting and i==who%2:
			palm+=Vector3(.024*wave,.025,.032)*(1.-stride)
		var target=Vector3.ZERO
		var press=0.
		match k:
			0:
				target=Vector3(-.373+look.x*.07,.871,.519+look.y*.072) if i==0 else Vector3(.142+.022*wave,.862+.006*sin(clock*17.),.48)
				if demo and i==0: press=smoothstep(0.,.12,demo.hit)
			1: target=pad.transform*Vector3(.095*side,.012,-.034)
			2:
				var stick=wave if not demo else (demo.pointer.x-440.)/440.
				target=Vector3(.231+.045*stick,1.188,.376) if i==1 else Vector3(-.044+.015*wave,1.105+.008*beat,.345)
			3: target=Vector3(side*.193*cos(steer),1.-side*.193*sin(steer),.555)
			4: target=Vector3(side*.221-look.x*.37,1.27-look.y*.21,.375+.06*wave*side)
			5: target=Vector3(-.111,.981,.128+stroke if i==0 else .713)
			6:
				target=Vector3(.343,.957,.375)
				if i==0 and driver:
					var at=driver.mobiles[0].position
					target=Vector3(-.5-at.x,.983,.92-at.z)
			7: target=Vector3(.318*side,1.057+.163*side*beat,.202)
			8:
				if demo: press=float(demo.flipping(i))
				target=Vector3(.434*side,1.017-.016*press,.272)
		if k!=1: target-=body.position
		# Hands find the seat before moving to the controls. Fast pointer
		# samples from a cabinet remain damped at the wrist.
		play_hands[i]=target if restore or mix==0. else play_hands[i].lerp(target,responsive)
		var braced=palm.lerp(Vector3(side*.267,.737-y,.105),weight_shift*.83)
		hand.position=braced.lerp(play_hands[i],reach_in)
		var grip=k in [1,3,4,8] or (k==2 and i==1)
		var roll_angle=(-steer if k==3 else 0.)+side*(1.02 if grip else .085)
		hand.rotation=Vector3(1.34*(1.-reach_in),-side*.146,roll_angle*reach_in)
		if i==who%2 and not restrained:
			var hand_cue=Vector3.ZERO
			if celebrating:
				var pump=sin(emote_clock*(10. if who in [1,2] else 6.))
				hand_cue=Vector3(side*.305,1.35+.115*pump-y,.16+.06*pump)
			elif disappointed:
				hand_cue=Vector3(side*.326,1.06-y,.244)
			elif emote=="greet":
				hand_cue=Vector3(side*.296,1.19-y,.24)
			elif emote=="call":
				hand_cue=Vector3(side*.353,1.37+.035*sin(emote_clock*16.)-y,.205)
			if hand_cue!=Vector3.ZERO:
				hand.position=hand.position.lerp(hand_cue,cue_strength)
				hand.rotation=hand.rotation.lerp(Vector3(.66,-side*.19,side*.4),cue_strength)
		for j in 4:
			var typing=maxf(0.,sin(clock*14.+i+j*2.1)) if k in [0,1,2] else 0.
			fingers[i*4+j].rotation.x=.32+reach_in*((.63 if grip else .04)+typing*.36+press*.29)
			if celebrating and i==who%2 and not restrained:
				fingers[i*4+j].rotation.x=lerpf(fingers[i*4+j].rotation.x,1.4,cue_strength)
		var wrist=hand.transform*Vector3(0,0,-.035)
		bend(leg[1],shoulder,wrist,Vector3(side*.51,-.493,-1.),.311*height,.286*height)
