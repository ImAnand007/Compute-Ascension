extends SceneTree
const Voices=preload("res://lounge/voices.gd")
# Run with the Windows console editor to make a local, portable playtest folder.
func _initialize():
	var out=ProjectSettings.globalize_path("res://playtest/Pixel Parlour 3D/")
	DirAccess.make_dir_recursive_absolute(out+"reboot/art")
	DirAccess.make_dir_recursive_absolute(out+"parlour")
	DirAccess.make_dir_recursive_absolute(out+"lounge")
	if DirAccess.copy_absolute(ProjectSettings.globalize_path("res://lounge/START HERE.txt"),out+"START HERE.txt")!=OK:
		quit(1)
		return
	FileAccess.open("res://playtest/.gdignore",FileAccess.WRITE).close()
	var files=["lounge/lounge.gd","lounge/lounge.tscn","lounge/layout.gd","lounge/models.gd","lounge/views.png","lounge/faces.png","lounge/patron.gd","lounge/patron_cloth.gdshader","lounge/arena.gd","lounge/voices.gd","rounded_mesh.gd","parlour/cafe.gd","parlour/cafe.tscn","parlour/shop.gd","parlour/arcade.gd","parlour/stations.png","parlour/guests.png","reboot/art/team.png","reboot/art/rain.png"]
	for who in 5:
		var dir="lounge/voice/%d"%who
		DirAccess.make_dir_recursive_absolute(out+dir)
		for key in Voices.KEYS:
			files.append(dir+"/"+key+".wav")
	for path in files:
		if DirAccess.copy_absolute(ProjectSettings.globalize_path("res://"+path),out+path)!=OK:
			quit(1)
			return
	var project=FileAccess.get_file_as_string("res://project.godot").replace("Compute ASCENSION","Pixel Parlour 3D").replace("4.8","4.4")
	FileAccess.open(out+"project.godot",FileAccess.WRITE).store_string(project)
	var credits=FileAccess.open(out+"Godot licenses.txt",FileAccess.WRITE)
	credits.store_string(Engine.get_license_text()+"\n\n")
	for info in Engine.get_copyright_info():
		credits.store_line(info.name)
		for item in info.parts:
			for notice in item.copyright:
				credits.store_line(notice)
			credits.store_line(item.license)
	for license in Engine.get_license_info():
		credits.store_line(license)
		credits.store_line(Engine.get_license_info()[license])
	credits.close()
	var src=OS.get_executable_path().replace("_console.exe",".exe")
	quit(DirAccess.copy_absolute(src,out+"Pixel Parlour 3D.exe"))
