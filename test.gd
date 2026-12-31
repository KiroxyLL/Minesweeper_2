extends SceneTree
const Board=preload("res://board.gd")
func _init():
	var rng=RandomNumberGenerator.new()
	rng.seed=417
	for spec in [[9,9,10],[16,16,40],[30,16,99]]:
		var b=Board.new(spec)
		var tries=0
		while not b.Generator.attempt(b,0,rng,true):
			tries+=1
			assert(tries<5000)
		print(spec,tries)
		assert(b.grid.count(-1)==b.m and b.grid[0]==0)
		b.flag(1)
		b.reveal(0)
		assert(b.cells[1]==2 and b.opened>1)
		b.flag(1)
		for j in b.n:
			if b.grid[j]>=0:
				assert(b.grid[j]==b.near[j].filter(func(k):return b.grid[k]<0).size())
				b.reveal(j)
		assert(b.result==1)
		b=Board.new(spec)
		b.Generator.attempt(b,0,rng,false)
		b.reveal(b.grid.find(-1))
		assert(b.result==-1)
	print("PASS")
	quit()
