extends RefCounted

const DIRECTORY="res://lounge/voice"
const KEYS=["arrival","playing","win","loss","order","served","food0","food1","food2",
	"tip0","tip1","tip2","tip3","tip4","tip5","tip6","tip7","tip8"]

var clips={}
var speaker: AudioStreamPlayer3D
var line=""
var reaction_speaker: AudioStreamPlayer3D
var reaction_line=""
var pending={}
var reactions: Array[Dictionary]=[]
var clock=0.

func clip(who: int, key: String) -> AudioStreamWAV:
	var path="%s/%d/%s.wav"%[DIRECTORY,who,key]
	if not clips.has(path):
		# The portable Windows build runs the source project without an import cache.
		clips[path]=load(path) if ResourceLoader.exists(path) else (AudioStreamWAV.load_from_file(path) if FileAccess.file_exists(path) else null)
	return clips[path]

func busy() -> bool:
	return is_instance_valid(speaker) and speaker.playing

func background_busy() -> bool:
	return busy() or reacting() or not reactions.is_empty()

func reacting() -> bool:
	return is_instance_valid(reaction_speaker) and reaction_speaker.playing

func stop_dialogue():
	if is_instance_valid(speaker):
		speaker.stop()
		speaker.queue_free()
	speaker=null
	line=""
	pending.clear()

func stop_reaction():
	if is_instance_valid(reaction_speaker):
		reaction_speaker.stop()
		reaction_speaker.queue_free()
	reaction_speaker=null
	reaction_line=""

func stop():
	stop_dialogue()
	stop_reaction()
	reactions.clear()

func emitter(rig,key: String,direct: bool) -> AudioStreamPlayer3D:
	var stream=clip(rig.who,key)
	if stream==null or not is_instance_valid(rig.head):
		return null
	var player=AudioStreamPlayer3D.new()
	player.stream=stream
	player.unit_size=12. if direct else 3.5
	player.max_distance=0. if direct else 10.
	player.volume_db=-1. if direct else (0. if key.begins_with("food") else -3.)
	player.panning_strength=.58 if direct else 1.
	rig.head.add_child(player)
	player.position=Vector3(0.,-.064,.075)
	player.play()
	return player

func play(rig, key: String, direct: bool) -> bool:
	stop_dialogue()
	speaker=emitter(rig,key,direct)
	if speaker==null:
		return false
	line=key
	return true

func speak(rig, key: String, next_key: String=""):
	if play(rig,key,true) and not next_key.is_empty():
		pending={"rig":rig,"key":next_key}

func react(rig, key: String):
	reactions.append({"rig":rig,"key":key,"until":clock+1.85})

func update(dt: float, enabled: bool, conversation: bool):
	clock+=dt
	if not enabled:
		stop()
		return
	if not conversation:
		pending.clear()
	if not busy():
		if not pending.is_empty() and is_instance_valid(pending.rig.head):
			var reply=pending.duplicate()
			play(reply.rig,reply.key,true)
		else:
			stop_dialogue()
	if not reacting():
		stop_reaction()
		play_reaction()
	if reacting():
		reaction_speaker.volume_db=-12. if conversation else -3.

func play_reaction():
	while not reactions.is_empty():
		var reply=reactions.pop_front()
		if reply.until>=clock and is_instance_valid(reply.rig.head):
			reaction_speaker=emitter(reply.rig,reply.key,false)
			if reaction_speaker!=null:
				reaction_line=reply.key
				return

func articulation(rig) -> float:
	var player=speaker if busy() and speaker.get_parent()==rig.head else reaction_speaker
	if not is_instance_valid(player) or player.get_parent()!=rig.head or not player.playing:
		return 0.
	var stream=player.stream as AudioStreamWAV
	if stream.format!=AudioStreamWAV.FORMAT_16_BITS or stream.stereo:
		return 0.
	var samples=stream.data
	var index=roundi(player.get_playback_position()*stream.mix_rate)*2
	var end=mini(samples.size()-1,index+roundi(.023*stream.mix_rate)*2)
	var peak=0
	for i in range(index,end,18):
		peak=maxi(peak,absi(samples.decode_s16(i)))
	return smoothstep(360.,12500.,float(peak))
