extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	if not OS.get_environment("TERRA_TEST") or FileAccess.file_exists("user://terra.json"):
		quit(2)
		return
	var c=load("res://main.tscn").instantiate()
	root.add_child(c)
	await process_frame
	await process_frame
	for page in ["home","levels","custom","settings","help","stats"]:
		c.go(page)
		await process_frame
		await process_frame
		if page=="home" and DisplayServer.get_name()!="headless": root.get_texture().get_image().save_png("user://home.png")
	c.pending=0
	c.begin()
	await process_frame
	await process_frame
	c.move(40,false)
	await process_frame
	await process_frame
	assert(c.b.ready)
	await create_timer(.6).timeout
	if DisplayServer.get_name()!="headless": root.get_texture().get_image().save_png("user://play.png")
	c.pause()
	c.data=c.Save.read()
	c.restore()
	assert(c.b.opened>0)
	c.go("play")
	c.open_cell(c.b.grid.find(-1))
	await create_timer(1.3).timeout
	assert(c.page=="result")
	c.pending=4
	c.begin()
	c.move(119,false)
	await process_frame
	await process_frame
	assert(c.b.ready)
	while not c.b.result: c.hint()
	assert(c.b.result==1 and c.data.wins==1)
	await create_timer(.4).timeout
	print("SMOKE PASS")
	quit()



