extends Control
const Board=preload("res://board.gd")
const Save=preload("res://save.gd")
const Art=preload("res://tiles.gd")
const Palette=preload("res://palette.gd")
const Locale=preload("res://locale.gd")
var sound=preload("res://sound.tscn").instantiate()
var data=Save.read()
var colors=[]
var font=ThemeDB.fallback_font
var page="home"
var buttons=[]
var scale_ui=1.0
var view=Vector2.ZERO
var b
var level=0
var custom=[12,12,22]
var day=""
var previous_spec=[]
var logical=false
var elapsed=0.0
var flagging=false
var zoom=1.0
var pan=Vector2.ZERO
var origin=Vector2.ZERO
var step=32.0
var area=Rect2()
var down=Vector2.ZERO
var last=Vector2.ZERO
var held=-1
var drag=false
var pressed=-1
var start_ms=0
var fx={}
var finish=0.0
var rng=RandomNumberGenerator.new()
var generating=-1
var pending=0
var assisted=false
var status=""
var attempts=0
var focused=true
var service=preload("res://platform.gd").new()
var waiting=false
var after_ad=""
var initial_stamp=data.stamp

func _ready():
	add_child(sound)
	resized.connect(queue_redraw)
	restore()
	if service.api: service.api.ready()

func restore():
	var r=data.run
	if r.is_empty(): return
	b=Board.new(r.spec)
	previous_spec=r.spec.map(func(v):return int(v))
	b.grid=r.grid.map(func(v):return int(v))
	b.cells=r.cells.map(func(v):return int(v))
	b.flags=b.cells.count(2)
	b.opened=b.cells.count(1)
	b.ready=b.opened>0
	level=int(r.level)
	elapsed=r.elapsed
	day=r.day
	logical=r.logic
	assisted=r.assisted
	b.changed.connect(animate)

func save():
	if b and not b.result:
		data.run={"spec":[b.w,b.h,b.m],"grid":b.grid,"cells":b.cells,"level":level,"elapsed":elapsed,"day":day,"logic":logical,"assisted":assisted}
	Save.write(data)
	service.cloud(data)

func go(s):
	page=s
	held=-1
	pressed=-1
	buttons.clear()
	queue_redraw()

func replay():
	if level==3: custom=previous_spec.duplicate()
	new_game(level)

func new_game(i):
	pending=i
	if b and not b.result and (b.ready or b.flags):
		go("confirm")
	else: begin()

func begin():
	if interstitial("begin"): return
	level=pending
	b=Board.new([[9,9,10],[16,16,40],[30,16,99],custom,[16,16,40]][level])
	previous_spec=[b.w,b.h,b.m]
	b.changed.connect(animate)
	day=Time.get_date_string_from_system(true)
	logical=data.logic and level!=4
	assisted=false
	flagging=false
	elapsed=0
	zoom=1
	pan=Vector2.ZERO
	fx.clear()
	status=""
	generating=-1
	finish=0
	go("play")
	save()

func animate(i,depth):
	if data.motion: fx[i]=now()+min(.35,depth*.027)

func now():
	return Time.get_ticks_msec()*.001

func move(i,flag):
	if generating>=0 or b.result: return
	if level==4 and not b.ready and i==119: flag=false
	if flag and b.cells[i]!=1:
		b.flag(i)
		feedback(1)
		save()
	elif b.cells[i]!=2:
		if not b.ready:
			if level==4 and i!=119: return
			if level==4: rng.seed=day.replace("-","").to_int()
			else: rng.randomize()
			generating=i
			attempts=0
			status=""
		else: open_cell(i)
	queue_redraw()

func feedback(k):
	if data.sound: sound.cue(k)
	if data.buzz: Input.vibrate_handheld(22)

func open_cell(i):
	var old=b.opened
	b.reveal(i)
	if b.result:
		data.run={}
		service.games+=1
		var win=b.result==1
		if win:
			data.wins+=1
			data.streak+=1
			if level==4: data.daily=day
			if not assisted and level<3:
				var key=str(level)
				if elapsed<data.best.get(key,INF): service.record(level,elapsed)
				data.best[key]=min(data.best.get(key,INF),elapsed)
		else:
			data.loss+=1
			data.streak=0
			for j in b.n:
				if b.grid[j]<0: animate(j,j%17)
		feedback(3 if win else 2)
		finish=now()+(1.15 if data.motion else .25)
	elif old!=b.opened: feedback(0)
	save()
	queue_redraw()

func pause():
	if page=="play" and not b.result:
		generating=-1
		go("pause")
		save()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		focused=false
		pause()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]: focused=true
	elif what==NOTIFICATION_WM_CLOSE_REQUEST and b: save()

func interstitial(dest):
	if service.online() and service.games>=3:
		service.games=0
		after_ad=dest
		waiting=true
		service.api.show(false)
		return true
	return false

func home():
	if not interstitial("home"): go("home")

func platform_tick():
	var api=service.api
	if not api: return
	if api.incoming!="":
		var remote=JSON.parse_string(api.incoming)
		api.incoming=""
		if data.stamp==initial_stamp and remote.get("stamp",0)>data.stamp and page=="home":
			data.merge(remote,true)
			b=null
			restore()
			Save.write(data)
			queue_redraw()
		elif data.stamp>remote.get("stamp",0): service.cloud(data)
	if waiting and api.ad!="waiting":
		waiting=false
		if after_ad=="begin": begin()
		elif after_ad=="home": go("home")
		elif api.ad=="earned": hint()
		after_ad=""
		api.ad=""
		queue_redraw()
	if api.paused and not waiting: pause()

func _process(dt):
	platform_tick()
	if waiting: return
	if page!="play": return
	if generating>=0:
		var end=Time.get_ticks_usec()+7000
		while Time.get_ticks_usec()<end:
			attempts+=1
			if b.Generator.attempt(b,generating,rng,logical):
				var i=generating
				generating=-1
				open_cell(i)
				break
			if attempts>=5000:
				generating=-1
				status=l("Выберите другую клетку","Try a different square")
				break
		queue_redraw()
	elif b.ready and not b.result and focused:
		var old=int(elapsed)
		elapsed+=dt
		if old!=int(elapsed):
			queue_redraw()
			if int(elapsed)%10==0: save()
	if finish and now()>=finish:
		finish=0
		go("result")
	for key in fx.keys():
		if now()-fx[key]>.18: fx.erase(key)
	if not fx.is_empty() or finish: queue_redraw()

func l(ru,en):
	return en if data.en else ru

func name_of(i):
	return Locale.level(i,data.en)

func clock(t):
	return "%02d:%02d"%[int(t)/60,int(t)%60]

func label_at(txt,p,fs,col):
	var width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	draw_string(font,(p+Vector2(-width*.5,(font.get_ascent(fs)-font.get_descent(fs))*.5)).round(),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)

func button(txt,x,y,w,action,primary=false,h=44):
	var r=Rect2(x-w/2.0,y-h/2.0,w,h)
	var active=buttons.size()==pressed
	buttons.append([r,action])
	Art.box(self,r,colors[3] if active else (colors[2] if primary else colors[6]),9)
	var fs=17
	while fs>11 and font.get_string_size(txt,0,-1,fs).x>w-12: fs-=1
	var ink=Color.WHITE if primary or active else colors[1]
	var p=Vector2(x,y)
	if txt=="↻":
		draw_arc(p,9,-PI*.42,PI*1.28,30,ink,2,true)
		draw_colored_polygon([p+Vector2(-1,-13),p+Vector2(7,-8),p+Vector2(-1,-5)],ink)
	elif txt=="II":
		for dx in [-4,4]: draw_line(p+Vector2(dx,-8),p+Vector2(dx,8),ink,3)
	else: label_at(txt.replace("✓","OK").replace("○","–"),p,fs,ink)

func toggle(k):
	data[k]=not data[k]
	save()
	queue_redraw()

func cycle_theme():
	data.theme=(int(data.theme)+1)%(3 if data.wins else 2)
	save()
	queue_redraw()

func menu():
	var x=view.x*.5
	var y=view.y*.5
	var ink=colors[1]
	var back=home
	var title=""
	var rows=[]
	match page:
		"home":
			for i in 15:
				Art.tile(self,Vector2(x+(i%5-2)*35,y-200+(i/5)*35),35,[-1,-1,1,0,0,-1,-2,2,1,1,-1,-1,-1,-1,-1][i],0)
			label_at(l("Сапёр","Mines"),Vector2(x,y-78),40,ink)
			label_at("T  E  R  R  A",Vector2(x,y-39),13,ink)
			var resume=b and not b.result
			button(l("Продолжить","Resume") if resume else l("Начать  ·  9 × 9","Play  ·  9 × 9"),x,y+16,300,go.bind("play") if resume else new_game.bind(0),true,52)
			button(l("Новая игра","New game") if resume else l("Сложность","Difficulty"),x,y+74,300,go.bind("levels"))
			button(name_of(4)+("  ✓" if data.daily==Time.get_date_string_from_system(true) else ""),x,y+126,300,new_game.bind(4))
			button(l("Статистика","Statistics"),x-77,y+178,146,go.bind("stats"))
			button(l("Настройки","Settings"),x+77,y+178,146,go.bind("settings"))
			button(l("Как играть","How to play"),x,y+230,300,go.bind("help"))
			return
		"levels":
			title=l("Сложность","Difficulty")
			for i in 3:
				button(name_of(i)+["   9 × 9    ·    10","   16 × 16    ·    40","   30 × 16    ·    99"][i],x,y-112+i*56,300,new_game.bind(i),i==0)
			button(name_of(3),x,y+56,300,go.bind("custom"))
			button(l("Без угадывания","Logic only")+onoff("logic"),x,y+124,300,toggle.bind("logic"),data.logic)
		"custom":
			title=name_of(3)
			for i in 3:
				var yy=y-105+60*i
				button("−",x-126,yy,48,adjust.bind(i,-1))
				button("+",x+126,yy,48,adjust.bind(i,1))
				label_at(l(["Ширина","Высота","Мины"][i],["Width","Height","Mines"][i])+"   "+str(custom[i]),Vector2(x,yy),18,ink)
			button(l("Начать","Play"),x,y+100,300,new_game.bind(3),true)
			back=go.bind("levels")
		"settings":
			title=l("Настройки","Settings")
			for i in 4:
				var k=["sound","motion","buzz","en"][i]
				button(l(["Звук","Анимация","Вибрация","Язык   ·   Русский"][i],["Sound","Animation","Vibration","Language   ·   English"][i])+("" if i==3 else onoff(k)),x,y-116+i*54,300,toggle.bind(k))
			button(l("Тема   ·   ","Theme   ·   ")+l(["Хвоя","Ночь","Глина"][data.theme],["Pine","Night","Clay"][data.theme]),x,y+100,300,cycle_theme,true)
			if not data.wins: label_at(l("Глина откроется после победы","Win once to unlock Clay"),Vector2(x,y+150),14,ink)
		"stats":
			title=l("Статистика","Statistics")
			rows=[l("Победы","Wins")+"   %d     "%data.wins+l("Поражения","Losses")+"   %d"%data.loss,l("Серия побед","Win streak")+"   %d"%data.streak,l("Рекорды без подсказок","Unassisted best times")]
			for i in 3: rows.append(name_of(i)+"    "+(clock(data.best[str(i)]) if data.best.has(str(i)) else "—"))
			rows.append(("✓ " if data.wins else "○ ")+l("Первая победа   ·   тема Глина","First win   ·   Clay theme"))
			rows.append(("✓ " if data.daily else "○ ")+l("Решена задача дня","Daily solved"))
		"help":
			title=l("Как играть","How to play")
			rows=l(["Откройте все клетки без мин.","Цифра показывает число мин","в восьми соседних клетках.","ПКМ или удержание — флаг.","Нажмите цифру, когда рядом","стоит нужное число флагов.","Ошибка во флагах опасна!","Масштаб — кнопки + / −.","Тяните поле для перемещения."],["Reveal every safe tile.","A number counts mines in","the eight surrounding tiles.","Right click or hold to flag.","Tap a number with enough","flags to open its neighbors.","Wrong flags can cost the game!","Zoom with + / −.","Drag to move the board."])
		"reward":
			title=l("Подсказка","Hint")
			rows=l(["Посмотрите рекламу, чтобы","открыть безопасную клетку.","Время не попадёт в рекорды."],["Watch an ad to reveal a safe tile.","No personal best for this run."])
			button(l("Смотреть","Watch"),x,y+40,300,watch,true)
			back=go.bind("play")
		"pause","confirm","result":
			var confirm=page=="confirm"
			var done=page=="result"
			title=l("Заменить партию?","Replace game?") if confirm else l("Пауза","Paused")
			if done: title=l("Победа","You won") if b.result==1 else l("Подрыв","Mine hit")
			label_at(name_of(level)+"   ·   "+clock(elapsed),Vector2(x,y-100),18,ink)
			button(l("Начать заново","Start over") if confirm else (l("Ещё раз","Play again") if done else l("Продолжить","Resume")),x,y-20,300,begin if confirm else (replay if done else go.bind("play")),true)
			if done: button(l("Посмотреть поле","View board"),x,y+36,300,go.bind("play"))
			if confirm: back=go.bind("play")
	label_at(title,Vector2(x,y-194),28,ink)
	for i in rows.size(): label_at(rows[i].replace("✓","OK").replace("○","–"),Vector2(x,y-128+i*36),16,ink)
	button(l("Назад","Back") if page in ["confirm","custom","reward"] else l("В меню","Main menu"),x,y+218,300,back)

func adjust(i,d):
	custom[i]=clampi(custom[i]+d,[5,5,1][i],[30,24,180][i])
	custom[2]=min(custom[2],custom[0]*custom[1]/4)
	queue_redraw()

func onoff(k):
	return l("   ·   вкл","   ·   on") if data[k] else l("   ·   выкл","   ·   off")

func _draw():
	colors=Palette.get_colors(int(data.theme))
	buttons.clear()
	scale_ui=min(size.x/344.0,size.y/(310.0 if page=="play" else 540.0),max(1.0,size.y/850.0))
	view=size/scale_ui
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_ui)
	draw_rect(Rect2(Vector2.ZERO,view),colors[0])
	if page!="play":
		menu()
		return
	var x=view.x*.5
	var y=view.y-32
	var span=min(620,x-20)
	var ink=colors[1]
	var compact=view.y<460
	var top=62 if compact else 100
	area=Rect2(10,top,view.x-20,view.y-top-66)
	step=min(area.size.x/b.w,area.size.y/b.h,64)*zoom
	var dims=Vector2(b.w,b.h)*step
	var limit=(dims-area.size).max(Vector2.ZERO)*.5
	pan=pan.clamp(-limit,limit)
	origin=area.get_center()-dims*.5+pan
	for i in b.n:
		var p=origin+Vector2(i%b.w+.5,i/b.w+.5)*step
		if not area.grow(step*.5).has_point(p): continue
		var v=[-1,b.grid[i],-2][b.cells[i]]
		var t=0.0
		if fx.has(i):
			t=clampf(1-(now()-fx[i])/.16,0,1)
			if not t: fx.erase(i)
		if b.result and b.grid[i]<0 and t<1: v=(-2 if b.result==1 else (10 if i==b.hit else 9))
		if t==1 and v>=0: v=-1
		Art.tile(self,p,step,v,t,i==held and not drag)
		if level==4 and not b.ready and i==119: draw_circle(p,step*.18,colors[5])
		if b.result==-1 and b.cells[i]==2 and b.grid[i]>=0: label_at("×",p,int(step*.7),Color.WHITE)
	draw_rect(Rect2(0,0,view.x,top),colors[0])
	draw_rect(Rect2(0,y-34,view.x,70),colors[0])
	button("II" if not b.result else "<",x-span+22,30,44,pause if not b.result else go.bind("result"))
	button("↻",x+span-22,30,44,replay)
	Art.icon(self,Vector2(x-82,30),28,ink,false)
	label_at(str(b.m-b.flags if b.result!=1 else 0),Vector2(x-47,30),20,ink)
	label_at(clock(elapsed),Vector2(x+52,30),20,ink)
	var caption=name_of(level)+"   ·   %d × %d"%[b.w,b.h]
	if status: caption=status
	if level==4 and not b.ready: caption=l("Начните с точки","Start at the dot")
	if generating>=0: caption=l("Подбор поля…","Building board…")
	if not compact: label_at(caption,Vector2(x,77),15,ink)
	elif generating>=0 or status: label_at(caption,Vector2(x,53),12,ink)
	button("−",x-130,y,44,magnify.bind(.8))
	button("+",x-80,y,44,magnify.bind(1.25))
	if not b.result: button(l("Флаг","Flag"),x+4,y,110,switch_flag,flagging)
	if not b.result:
		button(l("Подсказка","Hint"),x+109,y,86,request_hint)
	else:
		button(l("Итог","Result"),x+109,y,86,go.bind("result"))
	if finish and b.result==1:
		draw_rect(Rect2(origin,dims).grow(2),colors[2],false,3)

func switch_flag():
	flagging=not flagging
	queue_redraw()

func magnify(f):
	var z=clampf(zoom*f,1,6)
	pan*=z/zoom
	zoom=z
	queue_redraw()

func request_hint():
	if generating>=0: return
	if service.online() and b.ready:
		go("reward")
	else: hint()

func watch():
	go("play")
	waiting=true
	service.api.show(true)

func hint():
	if not b.ready:
		var i=119 if level==4 else b.n/2
		if b.cells[i]==2: b.flag(i)
		move(i,false)
		return
	for i in b.n:
		if b.grid[i]>=0 and b.cells[i]!=1:
			assisted=true
			if b.cells[i]==2: b.flag(i)
			open_cell(i)
			return

func cell(p):
	var v=((p-origin)/step).floor()
	if not area.has_point(p) or not Rect2(0,0,b.w,b.h).has_point(v): return -1
	return int(v.y*b.w+v.x)

func _input(e):
	if waiting: return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if page=="play" and b.result: go("result")
		elif page=="play": pause()
		else: go("home")
		return
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if held>=0:
			var p=e.position/scale_ui
			if p.distance_to(down)>8: drag=true
			if drag:
				pan+=p-last
				queue_redraw()
			last=p
		return
	if not (e is InputEventMouseButton or e is InputEventScreenTouch): return
	if e is InputEventScreenTouch and e.index!=0: return
	var p=e.position/scale_ui
	var right=e is InputEventMouseButton and e.button_index==2
	if e is InputEventMouseButton and e.button_index>=4:
		if page=="play" and e.pressed: magnify(1.25 if e.button_index==4 else .8)
		return
	if e.pressed:
		down=p
		last=p
		start_ms=Time.get_ticks_msec()
		drag=false
		for i in buttons.size():
			if buttons[i][0].has_point(p):
				pressed=i
				queue_redraw()
				return
		if page=="play": held=cell(p)
	else:
		var i=pressed
		pressed=-1
		if i>=0 and i<buttons.size() and buttons[i][0].has_point(p):
			buttons[i][1].call()
		elif held>=0 and not drag and cell(p)==held:
			move(held,right or flagging or Time.get_ticks_msec()-start_ms>440)
		held=-1
	queue_redraw()

