extends RefCounted
var api
var games=0
func _init():
	if OS.has_feature("web"):
		api=JavaScriptBridge.get_interface("terra")

func online():
	return api!=null and api.sdk!=null

func cloud(d):
	if api: api.save(JSON.stringify(d))

func record(level,seconds):
	if online(): api.score(["rookie","middle","expert"][level],maxi(1,ceili(seconds)))
