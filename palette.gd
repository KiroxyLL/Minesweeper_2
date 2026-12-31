extends RefCounted
const SETS=[
	["f6f2e8","193e38","387869","23564e","e2e2d4","ff805d","fffdf5"],
	["172827","f1edda","406963","254843","293f3c","ff9774","223734"],
	["f5ece1","4c302b","b1684a","82452e","e5d7ca","ffd465","fff8eb"]]
static func get_colors(i):
	return SETS[i].map(func(s):return Color(s))
