extends RefCounted
const Generator=preload("res://generator.gd")
var w:int
var h:int
var n:int
var m:int
var grid=[]
var near=[]
var cells=[]
var ready=false
var result=0
var hit=-1
var flags=0
var opened=0
signal changed(i,depth)

func _init(spec):
	w=int(spec[0])
	h=int(spec[1])
	m=int(spec[2])
	n=w*h
	grid.resize(n)
	grid.fill(0)
	cells.resize(n)
	cells.fill(0)
	for i in n:
		var a=[]
		for y in range(max(0,i/w-1),min(h,i/w+2)):
			for x in range(max(0,i%w-1),min(w,i%w+2)):
				if y*w+x!=i: a.append(y*w+x)
		near.append(a)

func flag(i):
	if result or cells[i]==1: return
	cells[i]=2-cells[i]
	flags+=1 if cells[i] else -1
	changed.emit(i,0)

func reveal(i):
	if result or not ready or cells[i]==2: return
	var q=[i]
	if cells[i]==1:
		var f=0
		for j in near[i]: f+=int(cells[j]==2)
		if f!=grid[i]: return
		q=near[i].duplicate()
	var depth=0
	while q.size():
		var next=[]
		for j in q:
			if cells[j]: continue
			if grid[j]<0:
				hit=j
				result=-1
				return
			cells[j]=1
			opened+=1
			changed.emit(j,depth)
			if not grid[j]: next.append_array(near[j])
		q=next
		depth+=1
	if opened==n-m: result=1
