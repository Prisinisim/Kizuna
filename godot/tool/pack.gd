extends SceneTree
# turn the raw meshes into packed resources the game loads: -- [names]
func _init():
	var out := "res://mesh/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var want := OS.get_cmdline_user_args()
	var tot := 0
	for f in DirAccess.get_files_at("res://../raw"):
		if not f.ends_with(".kzm") or f.begins_with("t_"): continue
		var n := f.get_basename()
		if want.size() and not n in want: continue
		var m := Kzm.load_raw("res://../raw/" + f)
		ResourceSaver.save(m, out + n + ".res", ResourceSaver.FLAG_COMPRESS)
		tot += FileAccess.get_file_as_bytes(out + n + ".res").size()
	print("PACKED ", tot / 1024, " KB")
	quit()
