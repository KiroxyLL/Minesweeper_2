extends RefCounted

# Only read clues on proven safe squares. 0 unknown, 1 safe, 2 mine.
static func proves(b,first):
	var marks=PackedByteArray()
	marks.resize(b.n)
	marks[first]=1
	var queue=[first]
	var safe=1
	while queue.size():
		var i=queue.pop_back()
		var unknown=[]
		var count=b.grid[i]
		for j in b.near[i]:
			match marks[j]:
				0: unknown.append(j)
				2: count-=1
		if unknown.is_empty() or (count!=0 and count!=unknown.size()): continue
		for j in unknown:
			if count==0:
				marks[j]=1
				queue.append(j)
				safe+=1
			else: marks[j]=2
			for k in b.near[j]:
				if marks[k]==1: queue.append(k)
	return safe==b.n-b.m
