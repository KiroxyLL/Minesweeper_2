extends RefCounted

static func box(c,r,color,radius=6):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	c.draw_style_box(style,r)

static func icon(c,p,s,color,flag):
	if flag:
		c.draw_line(p+Vector2(-.15,-.31)*s,p+Vector2(-.15,.3)*s,color,max(2,s*.06),true)
		c.draw_line(p+Vector2(-.28,.3)*s,p+Vector2(.06,.3)*s,color,max(2,s*.06),true)
		c.draw_colored_polygon([p+Vector2(-.16,-.34)*s,p+Vector2(.34,-.16)*s,p+Vector2(-.16,.04)*s],color)
	else:
		for i in 4:
			var a=Vector2.RIGHT.rotated(i*PI/4)*s*.33
			c.draw_line(p-a,p+a,color,max(1,s*.065),true)
		c.draw_circle(p,s*.22,color,true,-1,true)
		c.draw_circle(p-Vector2.ONE*s*.064,s*.05,Color.WHITE,true,-1,true)

static func tile(c,p,s,v,t,pressed=false):
	var a=c.colors
	var r=Rect2(p-Vector2.ONE*s*.47,Vector2.ONE*s*.94)
	var d=max(1,s*.075)
	var rad=int(s*.115)
	if v<0:
		box(c,r,a[3],rad)
		r.size.y-=d
		r.position.y+=d if pressed else 0.0
		box(c,r,a[2].lightened(.1*t),rad)
		if v==-2: icon(c,r.get_center(),s*(1+.2*t),a[5],true)
	else:
		box(c,r,a[5] if v==10 else a[4].lerp(a[2],t),rad)
		if v>=9: icon(c,p,s,a[1],false)
		elif v:
			var ink=["","226490","287545","b34029","613895","884722","167478","353333","767575"]
			c.label_at(str(v),p,int(s*.55),Color(ink[v]) if c.data.theme!=1 else Color(ink[v]).lightened(.58))
