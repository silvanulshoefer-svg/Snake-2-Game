extends SceneTree
## Offline artwork source. Run with --headless --path godot --script ../tools/bake_arcade_vfx.gd.
## Frames are clipped separately so a bolt can cross a cell seam without atlas bleed.
const FRAMES := 24
const TILE := 84
const INK := "#171227"
const CREAM := "#fff3ca"
const KINDS := ["guide","beam","boss_beam","sight","blast","voltage","gate","spores","flame",
	"ice","silk","comet","vortex","lava","fracture","glint","dust","sigil"]

func _initialize() -> void:
	var sheet := Image.create_empty(TILE * FRAMES, TILE * KINDS.size(), false, Image.FORMAT_RGBA8)
	for row in KINDS.size():
		for frame in FRAMES:
			var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="42" height="42" viewBox="0 0 42 42">%s</svg>' % art(KINDS[row], float(frame) / FRAMES)
			var tile := Image.new()
			if tile.load_svg_from_string(svg, 2.0) != OK:
				quit(1)
				return
			sheet.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i(frame * TILE, row * TILE))
	quit(sheet.save_png("res://assets/arcade_vfx.png"))

func path(d: String, fill: String, stroke := "none", width := 1.0, opacity := 1.0) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%.2f" stroke-linejoin="round" stroke-linecap="round" opacity="%.3f"/>' % [d,fill,stroke,width,opacity]

func dot(x: float, y: float, r: float, color: String, alpha := 1.0) -> String:
	return '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" opacity="%.3f"/>' % [x,y,r,color,alpha]

func turn(content: String, degrees: float) -> String:
	return '<g transform="rotate(%.2f 21 21)">%s</g>' % [degrees,content]

func art(kind: String, t: float) -> String:
	var s := sin(t * TAU)
	var c := cos(t * TAU)
	var out := ""
	match kind:
		"guide", "beam", "boss_beam":
			var guide := kind == "guide"
			var boss := kind == "boss_beam"
			var tint := "#ffd249" if guide else ("#ff583e" if boss else "#36ddff")
			var w := 2.0 if guide else (9.0 if boss else 5.5)
			var line := "M-2 21H44"
			out += path(line,"none",tint,w*3,0.13) + path(line,"none",INK,w+2,0.88)
			out += path(line,"none",tint,w) + path(line,"none",CREAM,w*0.34)
			for side: int in [-1,1]:
				var rail := ""
				for x in range(-2,45,2):
					var a := (x/42.0 - t)*TAU
					var y := 21.0 + side*(w*0.65+2.0) + sin(a)*1.7 + sin(a*3)*0.9
					rail += ("M" if rail.is_empty() else " L") + "%.1f %.1f" % [float(x),y]
				out += path(rail,"none",tint,1.1,0.9)
				for repeat in range(-1,2):
					var x := (repeat+t)*42.0 + (12 if side>0 else 0)
					out += path("M%.1f %.1f l4 -2 2 1 3 -3" % [x,21+side*(w+3)],"none",CREAM,1.1,0.9)

		"sight","gate","sigil":
			var color := "#fff0a1" if kind == "sight" else ("#9dfff4" if kind == "gate" else "#dfaaff")
			var arc := path("M9 15a14 14 0 0 1 12 -8l-2 3 M33 27a14 14 0 0 1 -12 8l2 -3","none",INK,4)
			arc += path("M9 15a14 14 0 0 1 12 -8l-2 3 M33 27a14 14 0 0 1 -12 8l2 -3","none",color,1.7)
			out += turn(arc,360*t)
			for i in (3 if kind == "sigil" else 4):
				var rune := path("M19 10l2 -4 2 4 -2 2z",color,INK,0.8)
				out += turn(rune,i*(120 if kind=="sigil" else 90)-360*t)
			if kind == "sigil": out += turn(path("M21 11l8.7 15h-17.4z","none",color,1.1),360*t)
		"blast","glint":
			var star := ""
			var rays := 7 if kind=="blast" else 4
			for i in rays*2:
				var r := 6.3 if i%2 else (15.0 + 2.0*sin(i+t*TAU))
				var p := Vector2(21,21)+Vector2.from_angle(i*PI/rays+0.08*s)*r
				star += ("M" if i==0 else " L")+"%.2f %.2f"%[p.x,p.y]
			out += path(star+"Z","#ff8738" if kind=="blast" else "#ffd865",INK,1.3)
			out += turn(path("M21 9l2 9 8 2 -8 3 -3 9 -1 -9 -7 -2 7 -3z",CREAM),c*12)
		"voltage":
			var d := "M-1 23 L8 %.1f 13 22 19 %.1f 18 22 27 %.1f 33 23 43 23" % [18+s*3,12+c*4,15+s*4]
			out += path(d,"none","#a472ff",6,0.34)+path(d,"none",INK,3.4)+path(d,"none","#fff59f",1.7)
			out += path("M18 22l-4 3 1 3 -5 3 M27 17l3 -3 -1 -2 4 -3","none","#c9efff",1)
		"spores","dust":
			var poison := kind=="spores"
			for i in 5:
				var f := fposmod(t+i*0.23,1.0)
				var x := 10+i*5+2.4*sin(i*2+t*TAU)
				var y := 33-f*25
				var r := (3.0+f*3.0)*sin(f*PI)
				var opacity := sin(PI*f)*0.92
				out += dot(x,y,r+0.8,INK,opacity)+dot(x,y,r,"#69bb7c" if poison else "#9d7588",opacity)
				out += dot(x-0.27*r,y-0.35*r,r*0.48,"#d3ff9d" if poison else "#f2c29a",opacity)
		"flame","lava":
			if kind == "lava":
				out += path("M0 0h42v42H0z","#8d3027")
				for i in 4:
					var ribbon := ""
					for x in range(-2,46,2):
						var y := 4.+i*11.+sin(x*TAU/42.-t*TAU+i)*2.6+sin(x*TAU/21.+i+t*TAU)*1.1
						ribbon += ("M" if ribbon.is_empty() else " L")+"%.2f %.2f"%[float(x),y]
					out += path(ribbon,"none","#e65b24",7)+path(ribbon,"none","#ffb446",2.1)
				for i in 4:
					var x := 7.+i*9.+s*2.
					var y := 10.+fmod(i*13.,25.)+cos(i+t*TAU)*1.7
					out += path("M%.1f %.1f l4 -2 5 1 -3 2 -4 1z"%[x-3.,y],"#712e2a","#e78335",.6)
				out += dot(9.+s*2.,28.,1.8+.6*c,"#ffdb77")
				return out
			var fire := "M6 33 Q3 27 13 18 Q12 23 16 21 Q24 14 %.1f 4 Q35 16 26 23 Q32 22 34 17 Q39 29 30 34 Q18 40 6 33Z" % (22+s*4)
			out += path(fire,"#fa623b",INK,1.1)
			out += path("M12 32Q11 28 19 23Q18 27 21 26Q27 23 27 16Q32 28 25 33Q18 37 12 32Z","#ffbc45")
			out += dot(19,31,2.7,"#fff1a1")+dot(11+2*c,12-4*s,1.4,"#ffc278")
		"ice","fracture":
			if kind=="ice":
				for i in 6:
					out += turn(path("M21 21l-1 -13 2 -3 1 4 -1 11 M21 14l-4 -3m4 5 5 -5","none","#baf9ff",1.6),60*i+c*7)
				out += path("M17 20l4 -5 5 4 -2 6 -5 1z","#8ce5ff",CREAM)
			else:
				var d := "M2 6l10 5 2 5 8 3 -3 6 9 3 12 11 M19 25l-7 4 -3 7 M22 19l8 -7 8 -1"
				out += path(d,"none","#332638",4.0)+path(d,"none","#ffc47e",1.2,0.78+0.2*s)
		"silk":
			for i in 7:
				out += turn(path("M21 21L21 2 M21 10q4 4 8.6 4 M21 15q2 2 4.6 2","none","#d9ecff",1.1),i*360.0/7+s*3)
			out += dot(21,21,2.0,CREAM)
		"comet":
			var flame := "M28 21q-5 -8 -13 -5l-%.1f -2 4 5 -9 3 13 1 -4 4q10 2 19 -6Z" % (5+c*3)
			out += path(flame,"#7298ff",INK,1.0)+path("M25 21q-8 -5 -18 0 8 -1 6 3 9 1 12 -3Z","#c8ffff")
			out += dot(28,21,4.0,"#f8feff")
		"vortex":
			for i in 3:
				out += turn(path("M6 23q-1 -16 16 -17 -9 4 -12 13 4 -5 9 -6 -8 5 -8 12z","#9690fa",INK,0.7),i*120+t*120)
			out += dot(21,21,4.5,"#241a45")+dot(22,19,1.3,"#fff3cf")
	return out
