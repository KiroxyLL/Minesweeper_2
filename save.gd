extends RefCounted
const PATH="user://terra.json"
static func read():
	var d={"theme":0,"en":false,"sound":true,"motion":true,"buzz":false,"logic":false,"wins":0,"loss":0,"streak":0,"best":{},"run":{},"daily":"","stamp":0}
	if FileAccess.file_exists(PATH):
		var saved=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if saved is Dictionary: d.merge(saved,true)
	return d

static func write(d):
	d.stamp=Time.get_unix_time_from_system()
	var f=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
		DirAccess.rename_absolute(PATH+".tmp",PATH)
