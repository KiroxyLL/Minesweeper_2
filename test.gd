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
	var a=Board.new([9,9,10])
	var b2=Board.new([9,9,10])
	for board in [a,b2]:
		rng.seed=20261231
		board.Generator.attempt(board,40,rng,false)
		board.reveal(40)
	assert(a.grid==b2.grid)
	for i in a.n:
		if a.cells[i]!=1 or a.grid[i]==0: continue
		var mines=a.near[i].filter(func(j): return a.grid[j]<0)
		var blank=a.near[i].filter(func(j): return a.grid[j]>=0 and not a.cells[j])
		if blank.is_empty(): continue
		var before=a.opened
		a.reveal(i)
		assert(a.opened==before)
		for j in mines: a.flag(j)
		a.reveal(i)
		assert(a.opened>before and a.result>=0)
		b2.flag(blank[0])
		for j in range(1,mines.size()): b2.flag(mines[j])
		b2.reveal(i)
		assert(b2.result==-1)
		print("CHORD PASS")
		break
	print("PASS")
	quit()

