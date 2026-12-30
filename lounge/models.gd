extends Node3D

const Round=preload("res://rounded_mesh.gd")
const STEEL="434953"
const BLACK="141621"
const DARK="242936"
const MILK="e0e2de"
const GOLD="c18b4a"
const STRIP="fff1c7"
const MINT="39ffeb"
const RED="ff4366"
const PAINT=["444457","485e5c","783638","a3a4ac","34303e"]
const TRIM=["58f4ff","ff4275","ffb454","a276ff","c6ff47"]
const FLOORS=["754b35","454858","bf9969","686771"]
const NAMES=["Gaming PC","Console","Arcade","Racing","VR arena","Pool","Air hockey","Dance","Pinball","Coffee bar","Sofa","Palm","Partition","Floor light","Bistro table","Bookshelf","Ottoman","Planter","Acoustic screen"]
const SIZES=[Vector2(1.85,1.75),Vector2(2.1,2.25),Vector2(1.05,1.45),Vector2(1.65,2.2),Vector2(2,2),Vector2(2.8,1.7),Vector2(2.45,1.4),Vector2(1.65,2.1),Vector2(.95,1.95),Vector2(3.15,1.25),Vector2(1.9,.86),Vector2(.65,.65),Vector2(2,.2),Vector2(.45,.45),Vector2(1.2,1.2),Vector2(1.65,.42),Vector2(.65,.65),Vector2(1.5,.5),Vector2(1.5,.24)]
var materials={}
var surfaces={}
var pics=[]
var faces
var wood
var fabric
var accent=MINT
var shell
var roof
var floor_mesh
var marquee
var doors=[]
var entry_open=0.
var environment
var rotors=[]
var hanging=[]
var sign_font=SystemFont.new()
var grain=NoiseTexture2D.new()

func configure(atlas):
	sign_font.font_names=["Bahnschrift","Segoe UI","Arial"]
	sign_font.font_weight=800
	var pixels=atlas.get_image()
	var half=Vector2i(pixels.get_size()/2)
	for i in 4:
		var tile=pixels.get_region(Rect2i(Vector2i(i%2,i/2)*half+Vector2i(4,4),half-Vector2i(8,8)))
		tile.generate_mipmaps()
		pics.append(ImageTexture.create_from_image(tile))
	var noise=FastNoiseLite.new()
	noise.frequency=.068
	noise.fractal_octaves=5
	grain.noise=noise
	grain.seamless=true
	wood=finish("a56742",0)
	fabric=finish("31303c",1)
	var env=WorldEnvironment.new()
	var e=Environment.new()
	environment=e
	env.environment=e
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("242339")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("d3dcff")
	e.ambient_light_energy=.36
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.tonemap_exposure=.96
	e.glow_enabled=true
	e.glow_intensity=.65
	e.glow_bloom=.07
	e.glow_hdr_threshold=1.25
	e.ssao_enabled=true
	e.ssao_radius=.75
	e.ssao_intensity=3.
	e.ssao_light_affect=.65
	e.ssr_enabled=true
	e.ssr_max_steps=48
	add_child(env)

# UVs in object metres keep wood grain consistent on small trims and large surfaces.
func finish(color,style):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
uniform sampler2D fiber:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform int mode;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 uv=vec2(p.x+p.y,p.z+p.y);
	bool boards=mode==2;
	bool tile=mode==3;
	float joint=0.;
	float variance=0.;
	if (boards || tile) {
		vec2 q=uv/(boards?vec2(1.9,.21):vec2(.9));
		q.x+=boards?floor(q.y)*.39:0.;
		variance=fract(sin(dot(floor(q),vec2(91.27,39.5)))*3893.2)-.5;
		vec2 seam=abs(fract(q+.5)-.5)*(boards?vec2(1.9,.21):vec2(.9));
		float f=min(.05,max(fwidth(uv).x,fwidth(uv).y));
		joint=(1.-smoothstep(.001,.004+f,min(seam.x,seam.y)))*(.004/(.004+f));
		uv.x+=variance;
	}
	vec2 k=uv*((mode==0||boards)?vec2(.17,3.3):vec2(.38));
	float g=texture(fiber,k).r-.5;
	float grain=texture(fiber,uv*2.2).r-.5;
	ALBEDO=tint*(1.+g*.7+grain*.29+variance*.24)*(1.-joint*.68);
	ROUGHNESS=(mode==1?.87:(tile?.33:.37))+grain*.17+joint*.21+g*.13;
	NORMAL_MAP=vec3(.5+grain*.11,.5+g*.13,1.);
}
"""
	m.set_shader_parameter("fiber",grain)
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("mode",style)
	return m

func material(tint,power=0.):
	if tint is Material:
		return tint
	var key=tint+str(power)
	if materials.has(key):
		return materials[key]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.roughness=.34 if tint in [BLACK,STEEL,GOLD,MILK] else .59
	m.metallic=.65 if tint in [STEEL,GOLD] else .09
	if power:
		m.emission_enabled=true
		m.emission=Color(tint)
		m.emission_energy_multiplier=power
	materials[key]=m
	return m

func group(parent,x=0.,y=0.,z=0.,angle=0.):
	var a=Node3D.new()
	parent.add_child(a)
	a.position=Vector3(x,y,z)
	a.rotation.y=angle
	return a

func mesh(parent,shape,pos,tint,power=0.):
	var a=MeshInstance3D.new()
	parent.add_child(a)
	a.mesh=shape
	a.position=pos
	a.material_override=material(tint,power)
	if power:
		a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return a

func box(parent,x,y,z,w,h,d,tint,r=0.,power=0.):
	var dim=Vector3(w,h,d)
	var key=str(dim)+"/"+str(r)
	if not surfaces.has(key):
		if r:
			surfaces[key]=Round.make(dim,r)
		else:
			var block=BoxMesh.new()
			block.size=dim
			surfaces[key]=block
	return mesh(parent,surfaces[key],Vector3(x,y,z),tint,power)

func drum(parent,x,y,z,r,h,tint,top=-1.,power=0.):
	var key="c"+str(Vector3(r,h,top))
	if not surfaces.has(key):
		var c=CylinderMesh.new()
		c.bottom_radius=r
		c.top_radius=r if top<0 else top
		c.height=h
		c.radial_segments=32 if r>.08 else 16
		c.rings=1
		surfaces[key]=c
	return mesh(parent,surfaces[key],Vector3(x,y,z),tint,power)

func oval(parent,x,y,z,w,h,d,tint,power=0.):
	if not surfaces.has("o"):
		var shape=SphereMesh.new()
		shape.radial_segments=20
		shape.rings=10
		surfaces.o=shape
	var a=mesh(parent,surfaces.o,Vector3(x,y,z),tint,power)
	a.scale=Vector3(w,h,d)
	return a

func ring(parent,x,y,z,r,width,tint,power=0.):
	var t=TorusMesh.new()
	t.inner_radius=r-width
	t.outer_radius=r
	t.rings=40
	t.ring_segments=8
	var a=mesh(parent,t,Vector3(x,y,z),tint,power)
	a.rotation.x=PI/2
	return a

func label(parent,x,y,z,st,height,tint=MILK):
	var a=Label3D.new()
	parent.add_child(a)
	a.text=st
	a.font=sign_font
	a.font_size=96
	a.pixel_size=height/96.
	a.outline_size=0
	a.modulate=Color(tint)
	a.position=Vector3(x,y,z)
	a.double_sided=false
	a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return a

func photo(parent,x,y,z,w,h,i,energy=1.):
	var q=QuadMesh.new()
	q.size=Vector2(w,h)
	var m=StandardMaterial3D.new()
	m.albedo_color=Color.BLACK
	m.emission_enabled=true
	m.emission_texture=pics[i]
	m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission=Color.WHITE
	m.emission_energy_multiplier=energy
	m.roughness=.32
	return mesh(parent,q,Vector3(x,y,z),m)

func lamp(parent,x,y,z,color,energy,radius,spot=false):
	var a
	if spot:
		a=SpotLight3D.new()
		a.spot_range=radius
		a.spot_angle=59.
		a.spot_angle_attenuation=.84
		a.rotation.x=-PI/2
		a.shadow_enabled=true
		a.shadow_blur=2.2
		a.shadow_bias=.045
	else:
		a=OmniLight3D.new()
		a.omni_range=radius
	a.light_color=Color(color)
	a.light_specular=.29
	a.light_energy=energy
	a.position=Vector3(x,y,z)
	parent.add_child(a)
	return a

func architecture(style,brand):
	if is_instance_valid(shell):
		shell.free()
	shell=group(self)
	roof=group(shell)
	aesthetics(style)
	var paint=finish(PAINT[style[0]],1)
	floor_mesh=box(shell,0,-.06,0,16.1,.12,12.1,finish(FLOORS[style[1]],2+style[1]%2))
	box(roof,0,4.07,0,16.25,.14,12.25,BLACK)
	box(shell,0,2,-6.1,16.3,4,.2,paint)
	doors.clear()
	# A short lit corridor is visible behind the automatic doors.
	box(shell,0,3.3,6.1,2.4,1.4,.2,paint)
	box(shell,0,1.5,8.5,3.2,3.,.1,STEEL)
	box(shell,0,-.04,7.2,3.2,.08,2.5,STEEL)
	box(shell,0,2.67,7.2,3.2,.1,2.5,BLACK)
	for side in [-1,1]:
		box(shell,4.65*side,2,6.1,6.9,4,.2,paint)
		box(shell,1.45*side,1.31,7.27,.1,2.62,2.52,BLACK)
		box(shell,1.06*side,1.34,8.4,.045,2.48,.04,STRIP,0,3.)
		box(shell,.55*side,1.31,8.42,1.,2.48,.09,DARK)
	lamp(shell,0,2.1,7.1,"f4c694",1.4,3.1)
	box(shell,8.1,2,0,.2,4,12,paint)
	for i in 4:
		var wall=group(shell,0 if i%2==0 else (8 if i==1 else -8),0,0 if i%2 else (-6 if i==0 else 6),-i*PI/2)
		var w=16 if i%2==0 else 12
		box(wall,0,.085,0,w,.17,.07,BLACK)
		box(wall,0,3.79,0,w,.25,.32,DARK)
		box(wall,0,3.64,.105,w,.035,.085,accent,0,3.)
		box(wall,0,.16,.04,w,.013,.018,STRIP,0,1.7)
		if i==3:
			photo(wall,0,1.58,-.52,14.4,6.8,0,1.25)
			for n in 9:
				box(wall,-6+1.5*n,1.97,0,.085,3.77,.14,BLACK,.012)
			for h in [.32,2.95]:
				box(wall,0,h,0,12,.066,.15,BLACK)
			box(wall,0,.17,0,12,.33,.1,STEEL)
			for n in [-3,3]:
				lamp(wall,n,2.3,.48,"e89dc8",1.55,5.)
		else:
			for side in [-1,1]:
				for n in 22:
					box(wall,side*(w/2-.075-n*.12),1.94,.045,.079,3.74,.087,wood,.005)
				box(wall,side*(w/2-2.75),1.96,.052,.024,3.46,.062,STRIP,0,3.5)
		if i==1:
			for j in 3:
				var a=group(wall,(j-1)*2,2.25,.091)
				box(a,0,0,0,1.87,1.18,.075,BLACK,.019)
				photo(a,0,0,.04,1.76,1.06,j+1,1.1)
				label(a,0,-.82,0,["01    /    RUSH LANE","02    /    TARGET BLITZ","03    /    SKY SPRINT"][j],.108)
		if i==2:
			for side in [-1,1]:
				var leaf=group(wall,side*.63,0,.057)
				doors.append(leaf)
				box(leaf,0,1.31,0,1.25,2.62,.09,BLACK,.01)
				box(leaf,0,1.42,.05,1.1,2.18,.035,STEEL)
				box(leaf,-side*.38,1.15,.12,.035,.65,.05,GOLD)
				label(wall,side*3.18,2,.12,"LEVEL     18",.35)
			box(wall,0,2.95,.08,1.34,.35,.13,"0e473c")
			label(wall,0,2.95,.151,"E X I T",.25,MINT)
	# Recessed fluted feature wall and floating marquees.
	for n in 51:
		box(shell,(n-25)*.118,1.95,-5.964,.079,3.74,.085,DARK)
	box(shell,0,2.66,-5.845,6.12,1.22,.17,BLACK,.06)
	for side in [-1,1]:
		box(shell,side*3.13,2.66,-5.804,.032,1.2,.043,accent,0,4.)
		lamp(shell,side*2.8,2.42,-5.48,accent,2.2,2.8)
		var art=group(shell,side*5.42,2.34,-5.82)
		box(art,0,0,0,3.04,1.78,.11,BLACK,.03)
		photo(art,0,0,.059,2.9,1.64,2 if side==-1 else 1)
		for j in 3:
			box(shell,side*(3.58+.24*j),2.33,-5.93,.09,1.19,.035,accent,0,3.).rotation.z=-.35
	marquee=label(shell,0,2.83,-5.74,brand,.67,"fff3e1")
	set_sign(brand)
	label(shell,0,2.31,-5.74,"G  A  M  I  N  G       /       C  A  F  É",.19,accent)
	for n in 16:
		box(roof,n-7.5,3.93,0,.072,.13,12,STEEL)
	for side in [-1,1]:
		for n in 7:
			box(roof,side*(3.31+.154*n),3.803,0,.089,.273,12.,wood,.009)
		box(roof,side*3.17,3.696,0,.024,.056,12,accent,0,3.5)
	for z in [-3.,2.8]:
		for x in [-5.,0.,5.]:
			var a=group(roof,x,3.55,z)
			for sign_x in [-1,1]:
				box(a,sign_x*1.52,.24,0,.018,.48,.018,STEEL)
			box(a,0,0,0,3.5,.113,.145,BLACK,.018)
			box(a,0,-.06,0,3.39,.014,.125,STRIP,0,5.)
			lamp(shell,x,3.39,z,"ffe5d4",2.25,6.5,true)

func set_sign(brand):
	marquee.text=brand
	var length=sign_font.get_string_size(brand,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x
	marquee.pixel_size=minf(.67/96.,5.53/maxf(1.,length))

func automatic_door(nearby,dt):
	entry_open=move_toward(entry_open,1. if nearby else 0.,dt*3.25)
	for i in 2:
		doors[i].position.x=(i*2-1)*(.63+1.12*smoothstep(0.,1.,entry_open))

func _process(dt):
	for i in range(rotors.size()-1,-1,-1):
		if is_instance_valid(rotors[i]):
			rotors[i].rotation.z+=dt*7.
		else:
			rotors.remove_at(i)
	for i in range(hanging.size()-1,-1,-1):
		if is_instance_valid(hanging[i]):
			hanging[i].visible=roof.visible and not hanging[i].get_parent().has_meta("playing")
		else:
			hanging.remove_at(i)

func pendants(a,k):
	var frame=group(a)
	hanging.append(frame)
	for j in 3:
		var x=(j-1)*.85
		drum(frame,x,3.25,0,.011,1.5,BLACK)
		drum(frame,x,2.594,0,.052,.203,GOLD)
		drum(frame,x,2.442,0,.243,.219,"163c37" if k==5 else BLACK,.061)
		drum(frame,x,2.331,0,.247,.028,GOLD)
		drum(frame,x,2.313,0,.225,.01,STRIP,-1.,3.)
		oval(frame,x,2.31,0,.107,.106,.107,STRIP,3.)
		lamp(frame,x,2.207,0,"ffe6bc",.59,2.53)

func aesthetics(style):
	accent=TRIM[style[2]]

func screen(a,w,h,i):
	box(a,0,0,0,w+.036,h+.04,.053,BLACK,.018)
	var display=photo(a,0,.004,.027,w,h,i,1.42)
	display.name="Display"
	oval(a,w*.45,-h/2-.01,.029,.012,.006,.004,MINT,2.)

func couch(a,x,z,w,tint):
	var p=group(a,x,0,z)
	box(p,0,.205,0,w-.15,.31,.7,BLACK,.05)
	box(p,0,.61,.275,w,.64,.25,tint,.093).rotation.x=.13
	for side in [-1,1]:
		box(p,w*.22*side,.384,-.092,w*.425,.17,.56,tint,.061)
		box(p,(w/2-.08)*side,.383,0,.16,.59,.79,tint,.064)
		box(p,w*.23*side,.678,.13,w*.45,.46,.165,tint,.074).rotation.x=.17
		box(p,(w/2-.08)*side,.27,-.4,.082,.023,.014,accent,0,1.)
	return p

func chair(parent,x,z,trim):
	var a=group(parent,x,0,z)
	drum(a,0,.216,0,.043,.37,STEEL)
	for j in 5:
		var foot=group(a,0,.09,0,j*TAU/5)
		box(foot,0,0,.159,.048,.038,.324,STEEL,.016)
		drum(foot,0,-.048,.29,.041,.054,BLACK).rotation.z=PI/2
	box(a,0,.454,0,.55,.13,.5,BLACK,.06)
	box(a,0,.48,0,.56,.033,.49,trim,.014)
	for side in [-1,1]:
		box(a,side*.284,.59,0,.032,.24,.041,STEEL)
		box(a,side*.285,.726,-.014,.082,.044,.27,BLACK,.019)
	var backrest=group(a,0,.522,.186)
	backrest.rotation.x=.145
	box(backrest,0,.366,0,.454,.81,.137,BLACK,.067)
	box(backrest,0,.691,0,.362,.35,.132,BLACK,.06)
	for side in [-1,1]:
		box(backrest,side*.24,.356,-.046,.094,.68,.172,trim,.045).rotation.z=side*-.095
		box(backrest,side*.203,.74,0,.065,.277,.118,trim,.026).rotation.z=side*.4
	box(backrest,0,.69,-.083,.32,.17,.12,BLACK,.046)
	label(backrest,0,.656,.07,"PARLOUR",.054)

func rig(a,level):
	for side in [-1,1]:
		box(a,side*.783,.368,-.42,.06,.74,.62,STEEL,.014)
		box(a,side*.783,.046,-.42,.067,.09,.72,BLACK,.018)
	box(a,0,.75,-.42,1.82,.077,.82,wood,.02)
	box(a,0,.698,-.047,1.77,.016,.018,accent,0,2.7)
	box(a,-.104,.794,-.29,1.182,.009,.462,BLACK,.003)
	for n in (2 if level>1 else 1):
		var monitor=group(a,-.144 if level==1 else -.48+.68*n,1.164,-.619,-n*.16)
		var w=.79 if level==1 else .66
		box(monitor,0,-.356,0,.29,.03,.215,BLACK,.011)
		box(monitor,0,-.206,-.039,.052,.32,.041,STEEL)
		screen(monitor,w,w*.535,2+n)
	var tower=group(a,.668,1.068,-.451)
	box(tower,0,0,0,.282,.553,.473,BLACK,.017)
	box(tower,0,0,.232,.244,.49,.014,DARK,.006)
	for j in 3:
		var f=group(tower,0,(j-1)*.154,.25)
		rotors.append(f)
		ring(f,0,0,0,.073,.011,[accent,"b27aff",MINT][j],3.8)
		for n in 6:
			var blade=group(f,0,0,0)
			blade.rotation.z=n*PI/3
			oval(blade,.03,.01,0,.06,.025,.012,STEEL).rotation.z=.31
		oval(f,0,0,.004,.034,.034,.012,DARK)
	for side in [-1,1]:
		var panel=group(tower,.144*side,0,0,PI*.5*side)
		box(panel,0,0,0,.422,.48,.006,DARK)
		box(panel,0,-.064,.009,.403,.054,.015,STEEL)
		box(panel,0,-.042,.017,.375,.008,.009,accent,0,2.5)
		for j in 3:
			box(panel,.046+.037*j,.101,.012,.017,.127,.013,accent,0,2.)
		ring(panel,-.082,.112,.016,.079,.009,accent,2.)
		label(panel,0,-.162,.014,"VECTOR    /    0"+str(level),.033,MILK)
	box(a,-.178,.811,-.197,.467,.023,.166,DARK,.009)
	for row in 5:
		for col in 15:
			box(a,-.384+col*.029,.83,-.257+row*.03,.025,.014,.024,STEEL if col%4 else BLACK,.003)
		box(a,-.177,.822,-.246+row*.03,.436,.002,.005,[MINT,"877dff",RED][row%3],0,2.)
	oval(a,.256,.817,-.191,.089,.061,.136,DARK)
	box(a,.256,.84,-.183,.004,.008,.069,accent,0,2.)
	chair(a,-.117,.365,accent)
	# Headset on a stand beside the keyboard.
	drum(a,-.717,.809,-.42,.087,.025,STEEL)
	drum(a,-.717,.935,-.42,.013,.26,STEEL)
	var audio=group(a,-.717,.987,-.42,.596)
	ring(audio,0,.023,0,.107,.019,BLACK)
	for side in [-1,1]:
		oval(audio,side*.095,-.02,0,.061,.14,.094,BLACK)
		oval(audio,side*.124,-.02,0,.009,.073,.056,accent,1.)
	lamp(a,0,1.05,-.29,accent,.38,1.45)

func cabinet(a,k):
	var tint=[accent,accent,"fa317a","ff5d28",MINT,MINT,MINT,"ac66ff","ffbe33"][k]
	var unit=group(a,0,0,-.29 if k==2 else -.65)
	box(unit,0,.514,0,.853,.99,.718,BLACK,.035)
	box(unit,0,1.433,-.122,.895,1.02,.44,DARK,.026)
	for side in [-1,1]:
		box(unit,side*.443,.994,-.06,.053,1.962,.612,BLACK,.019)
		box(unit,side*.445,1.012,.252,.022,1.872,.023,tint,0,2.6)
	box(unit,0,1.823,.149,.86,.22,.15,tint,.022,1.3)
	label(unit,0,1.82,.231,"STAR   PATROL" if k==2 else ("BEAT  STEPS" if k==7 else "ORBIT   POP"),.106,BLACK)
	screen(group(unit,0,1.382,.138),.774,.53,1 if k==7 else 2)
	if k==8:
		var deck=group(unit,0,.967,.716)
		deck.rotation.x=.108
		deck.name="Deck"
		box(deck,0,0,0,.89,.21,1.38,DARK,.026)
		var pieces=group(deck)
		pieces.name="Pieces"
		for i in 12:
			drum(pieces,sin(i*4.)*.28,.125,-.52+.076*i,.058,.075,[RED,MINT,STRIP][i%3],.045,1.7)
		for side in [-1,1]:
			box(pieces,side*.14,.115,.451,.188,.043,.048,MILK,.02).rotation.y=side*-.4
			box(deck,side*.42,.12,0,.027,.042,1.35,tint,0,2.)
		return
	box(unit,0,1.005,.342,.91,.096,.431,STEEL,.021)
	for side in [-1,1]:
		drum(unit,side*.23,1.115,.36,.014,.139,BLACK)
		oval(unit,side*.23,1.189,.36,.073,.073,.073,RED)
		for j in 3:
			drum(unit,.066*j-.065,1.065,.393+.068*side,.025,.032,[RED,MINT,MILK][j],-1.,1.)
		box(unit,side*.155,.687,.372,.089,.2,.03,DARK)
		box(unit,side*.155,.753,.39,.048,.015,.013,RED,0,3.)
	if k==7:
		box(a,0,.034,.33,1.59,.068,1.4,BLACK)
		for j in 9:
			box(a,(j%3-1)*.507,.078,-.125+int(j/3)*.452,.475,.018,.425,[tint,RED,MINT][(j+j/3)%3],.01,1.1)
	lamp(unit,0,.75,.65,tint,.84,2.3)

func table(a,k):
	var pool=k==5
	var w=2.56 if pool else 2.2
	var d=1.45 if pool else 1.22
	for side in [-1,1]:
		for edge in [-1,1]:
			box(a,side*w*.36,.342,edge*d*.32,.207,.685,.203,BLACK,.037)
			drum(a,side*w*.36,.051,edge*d*.32,.123,.07,GOLD)
	box(a,0,.695,0,w,.29,d,wood if pool else BLACK,.069)
	box(a,0,.819,0,w+.018,.042,d+.017,GOLD if pool else MINT,.021,0 if pool else 2.)
	box(a,0,.847,0,w-.09,.03,d-.09,finish("167160",1) if pool else MILK)
	var pieces=group(a)
	pieces.name="Pieces"
	for side in [-1,1]:
		box(a,side*(w/2-.058),.878,0,.125,.101,d,BLACK,.024)
		box(a,0,.878,side*(d/2-.058),w,.1,.123,BLACK,.024)
		for j in range(-3,4):
			drum(a,j*.292,.929,side*(d/2-.058),.012,.004,MILK)
		if pool:
			for n in [-1,0,1]:
				drum(a,n*(w/2-.092),.931,side*(d/2-.084),.067,.01,BLACK)
		else:
			drum(pieces,side*.7,.87,.112*side,.098,.038,RED)
			drum(pieces,side*.7,.915,.112*side,.05,.09,RED)
	if pool:
		a=pieces
		for i in 10:
			var row=floori((sqrt(1+8*i)-1)*.5)
			oval(a,.45+row*.066,.901,(i-row*(row+1)/2-row*.5)*.076,.076,.076,.076,["f0ae29","ef3645","1877bf","f8e5bf","121520"][i%5])
		oval(a,-.58,.901,.15,.076,.076,.076,MILK)
		drum(a,-.33,.944,d/2-.043,.016,1.42,"b8844c",.009).rotation.z=PI/2
	else:
		ring(a,0,.864,0,.248,.018,RED).rotation.x=0
		box(a,0,.863,0,.016,.003,d-.24,RED)
		drum(pieces,.09,.887,0,.062,.033,BLACK)

func station(k,level):
	var a=group(self)
	match k:
		0: rig(a,level)
		1:
			couch(a,0,.69,1.88,fabric)
			box(a,0,.284,-.815,1.94,.5,.485,wood,.042)
			box(a,0,.385,-.57,1.84,.174,.018,BLACK)
			box(a,0,.6,-.897,.68,.21,.059,BLACK)
			screen(group(a,0,1.127,-.932),1.58,.894,3)
			box(a,.862,.752,-.786,.129,.458,.295,MILK,.021)
			for side in [-1,1]:
				oval(a,side*.239,.565,-.678,.18,.073,.109,BLACK)
			lamp(a,0,.9,-.6,"ff935e",.61,2.6)
		2,7,8: cabinet(a,k)
		3:
			box(a,0,.096,0,1.37,.153,2.079,BLACK,.039)
			for side in [-1,1]:
				box(a,.656*side,.146,0,.021,.041,2.,RED,0,3.)
				box(a,side*.433,.56,-.59,.078,.82,.102,STEEL).rotation.x=.28
			box(a,0,.939,-.57,1.061,.124,.528,BLACK,.023)
			screen(group(a,0,1.337,-.726),1.52,.652,1)
			ring(a,0,1.,-.185,.223,.032,BLACK).rotation.x=1.17
			var wheel=group(a,0,1.,-.181)
			wheel.name="Wheel"
			box(wheel,0,0,0,.391,.06,.042,STEEL,.019)
			box(wheel,0,.199,0,.033,.036,.038,RED,.006,1.5)
			drum(a,0,.968,-.261,.074,.173,BLACK).rotation.x=1.17
			chair(a,0,.476,RED)
		4:
			drum(a,0,.038,0,.976,.076,BLACK)
			ring(a,0,.082,0,.928,.028,MINT,3.).rotation.x=0
			for side in [-1,1]:
				drum(a,side*.75,1.09,-.595,.049,2.18,STEEL)
				box(a,side*.75,2.1,-.553,.12,.12,.13,MINT,.035,2.)
			box(a,0,2.18,-.59,1.58,.076,.1,STEEL)
			var visor=group(a)
			visor.name="Visor"
			drum(visor,0,1.83,-.59,.012,.691,BLACK)
			box(visor,0,1.483,-.533,.306,.152,.193,MILK,.058)
			box(visor,0,1.483,-.422,.268,.09,.042,BLACK,.024)
		5,6: table(a,k)
		9: barista(a)
		10: couch(a,0,0,1.84,fabric).rotation.y=PI
		11: palm(a,0,0)
		12,18:
			var w=SIZES[k].x
			box(a,0,1.21,0,w,2.42,.13,fabric if k==18 else wood,.032)
			for side in [-1,1]:
				for n in 11:
					box(a,(n-5)*w*.09,1.22,side*.077,.042,2.39,.023,STEEL if k==18 else BLACK)
				box(a,0,2.35,side*.081,w,.022,.027,accent,0,2.)
		13:
			drum(a,0,.032,0,.216,.062,BLACK)
			drum(a,0,1.,0,.026,2.,GOLD)
			drum(a,1e-3,1.68,0,.211,.362,STRIP,.163,2.)
			lamp(a,0,1.65,.025,"ffba75",1.9,3.4)
		14:
			drum(a,0,.041,0,.327,.082,STEEL)
			drum(a,0,.376,0,.049,.752,STEEL)
			drum(a,0,.739,0,.562,.063,wood)
			cup(a,0,.771,0)
		15:
			box(a,0,1.,-.175,1.63,2.,.041,BLACK)
			for side in [-1,1]:
				box(a,side*.793,1.,0,.055,2.,.395,wood)
			for row in 6:
				box(a,0,.063+row*.382,0,1.624,.042,.4,wood)
				if row<5:
					for i in 16:
						var h=.212+.058*cos(row+i)
						box(a,-.664+.081*i,.084+row*.382+h/2,0,.073,h,.237,[RED,DARK,STEEL,GOLD,MILK][(i+row)%5],.009)
		16:
			drum(a,0,.22,0,.313,.44,fabric)
			drum(a,0,.107,0,.317,.018,GOLD)
		17:
			box(a,0,.26,0,1.48,.52,.484,wood,.032)
			for i in 3:
				palm(group(a,(i-1)*.47,.32,0),0,0).scale=Vector3.ONE*.59
	if k<9 and level>1:
		for j in level:
			box(a,-.1+j*.1,.038,SIZES[k].y*.5-.048,.064,.022,.086,GOLD,0,1.6)
	if k in [5,9]:
		pendants(a,k)
	return a

func cup(a,x,y,z):
	drum(a,x,y+.078,z,.05,.156,MILK,.068)
	drum(a,x,y+.074,z,.062,.079,"a14c28",.065)
	drum(a,x,y+.167,z,.075,.022,BLACK,.07)

func barista(a):
	box(a,0,.5,0,3.026,1.,1.06,BLACK,.049)
	for j in 39:
		box(a,(j-19)*.077,.514,.539,.045,.937,.047,wood,.006)
	box(a,0,1.,0,3.127,.105,1.19,wood,.026)
	box(a,0,.941,.57,3.06,.019,.02,STRIP,0,3.)
	label(a,0,.575,.572,"C O F F E E     +     B I T E S",.159)
	box(a,.901,1.407,-.099,.981,.697,.618,STEEL,.043)
	box(a,.901,1.313,.139,.844,.426,.203,BLACK,.022)
	box(a,.901,1.627,.228,.941,.218,.15,MILK,.032)
	for n in 3:
		cup(a,.65+.247*n,1.058,.301)
		drum(a,.65+.247*n,1.468,.287,.046,.11,GOLD)
		drum(a,.65+.247*n,1.623,.308,.027,.009,MINT,-1.,2.).rotation.x=PI/2
	box(a,-.881,1.31,0,.06,.5,.058,STEEL)
	screen(group(a,-.881,1.487,0),.601,.336,3)
	for n in 4:
		cup(a,-.396+.165*n,1.054,.2)

func palm(parent,x,z):
	var a=group(parent,x,0,z)
	drum(a,0,.281,0,.19,.562,MILK,.288)
	drum(a,0,.535,0,.293,.057,GOLD)
	drum(a,0,.564,0,.272,.023,BLACK)
	for i in 22:
		var sprig=group(a,0,.56,0,i*2.4)
		sprig.rotation.x=.097+.046*i
		var length=1.187-.018*i+.173*cos(i*5.)
		drum(sprig,0,length*.28,0,.009,length*.56,"356539")
		oval(sprig,0,length*.731,0,.134,length*.659,.035,["377448","1c4c34","649551"][i%3]).rotation.x=.191
	return a

func visitor(who):
	var rig=preload("res://lounge/patron.gd").new()
	return rig.build(self,who)
