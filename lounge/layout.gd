extends RefCounted
const Models=preload("res://lounge/models.gd")
const ROOM=Rect2(-7.75,-5.75,15.5,11.5)
const FOYER=Rect2(-1.,1.85,2.,3.9)
const DOOR=Vector2(0,5.5)
const LINEUP=[Vector2(-.5,2.25),Vector2(.5,2.25),Vector2(-.5,3.25),Vector2(.5,3.25)]
const INITIAL=[
	[-2.,1.25,0,0],[-.5,-4.25,0,1],[-3.25,-4.75,0,2],[4.,-4.25,0,3],[2.75,-.5,0,5],
	[],[],[],[],[],
	[6.75,1.,3,9],[-6.75,1.,1,10],[-6.75,-4.75,0,11],[1.5,-5.,0,11],
	[6.75,-4.75,0,11],[-5.25,1.,0,14],[-4.25,1.,0,16],[-6.75,3.25,0,13],
	[4.,5.25,2,15],[6.75,4.75,0,11],[-4.25,5.25,2,10],[-6.75,-2.,1,15],
	[-4.75,-4.75,0,17]
]
var grid=AStarGrid2D.new()
var blocks=[]
var clearance=.25

static func center(item):
	return Vector2(item[0],item[1])

static func direction(item):
	return Vector2.DOWN.rotated(-item[2]*PI/2).round()

static func rect(item):
	var size=Models.SIZES[item[3]]
	if item[2]%2:
		size=Vector2(size.y,size.x)
	return Rect2(center(item)-size*.5,size)

static func approach(item):
	var dir=direction(item)
	return ((center(item)+dir*(Models.SIZES[item[3]].y*.5+.4375))*4.).round()/4.

func bake(items):
	blocks.clear()
	grid.region=Rect2i(-30,-22,61,45)
	grid.cell_size=Vector2.ONE*.25
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for item in items:
		if item.is_empty():
			continue
		var r=rect(item).grow(clearance)
		blocks.append(r)
		var corner=Vector2i((r.position*4).ceil())
		var end=Vector2i((r.end*4).floor())
		var region=Rect2i(corner,end-corner+Vector2i.ONE).intersection(grid.region)
		if region.has_area():
			grid.fill_solid_region(region,true)

func walkable(point):
	if not ROOM.grow(-clearance+.01).has_point(point):
		return false
	for block in blocks:
		if block.has_point(point):
			return false
	return true

func cell(v):
	return Vector2i((v*4.).round())

func route(from,to):
	var start=cell(from)
	var goal=cell(to)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return PackedVector2Array()
	return grid.get_point_path(start,goal)

func check(items,idx,candidate,player):
	var r=rect(candidate)
	if not ROOM.encloses(r):
		return "Outside the room"
	if FOYER.intersects(r):
		return "Leave the entrance and queue clear"
	if r.grow(clearance).has_point(player):
		return "Move away from this spot first"
	var trial=items.duplicate()
	if idx==items.size():
		trial.append(candidate)
	else:
		trial[idx]=candidate
	for i in trial.size():
		if i!=idx and not trial[i].is_empty() and r.grow(.06).intersects(rect(trial[i])):
			return "Furniture overlaps"
	bake(trial)
	# Allow the player to stand just inside the grid margin beside furniture.
	var reachable=false
	for offset in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var point=player+offset*.2
		if walkable(point) and not route(DOOR,point).is_empty():
			reachable=true
			break
	if not reachable:
		return "Keep a path to the exit"
	for i in mini(11,trial.size()):
		if trial[i].is_empty():
			continue
		if route(DOOR,approach(trial[i])).is_empty():
			return "Leave an aisle in front of "+Models.NAMES[trial[i][3]]
	return ""
