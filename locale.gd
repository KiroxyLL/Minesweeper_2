extends RefCounted
static func level(i,en):
	return ["Beginner","Intermediate","Expert","Custom","Daily challenge"][i] if en else ["Новичок","Любитель","Эксперт","Своя игра","Задача дня"][i]
