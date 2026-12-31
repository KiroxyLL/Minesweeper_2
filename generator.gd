extends RefCounted
const Solver=preload("res://solver.gd")
static func attempt(b,i,rng,logical):
	var pool=[]
	for j in b.n:
		if i!=j and not b.near[i].has(j): pool.append(j)
	b.grid.fill(0)
	for k in b.m:
		var r=rng.randi_range(k,pool.size()-1)
		var j=pool[r]
		pool[r]=pool[k]
		b.grid[j]=-1
		for h in b.near[j]:
			if b.grid[h]>=0: b.grid[h]+=1
	b.ready=not logical or Solver.proves(b,i)
	return b.ready
