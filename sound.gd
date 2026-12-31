extends AudioStreamPlayer
var sounds=[]
func _ready():
	for hz in [510,770,145,980]:
		var buf=PackedByteArray()
		for i in 3200:
			var t=i/22050.0
			buf.append(int(38*sin(TAU*hz*t*(1-.65*t))*exp(-33*t)*min(1,t*500)) & 255)
		var clip=AudioStreamWAV.new()
		clip.mix_rate=22050
		clip.data=buf
		sounds.append(clip)
func cue(i):
	stream=sounds[i]
	play()
