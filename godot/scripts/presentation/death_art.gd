extends RefCounted

const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const Impact = preload("res://scripts/presentation/impact_art.gd")

static func color_for(cause: String) -> Color:
	match cause:
		"holes", "gravity_core": return Color("ad90ff")
		"electric_beetle", "laser", "boss_laser": return Color("a6eaff")
		"lava", "arsonist", "fire": return Color("ff984e")
		"frost": return Color("b3f7ff")
		"poison": return Color("bbf385")
	return Color("ffad86")

static func draw(v: CanvasItem, points: PackedVector2Array, origin: Vector2, cause: String, t: float) -> void:
	if points.is_empty() or not origin.is_finite(): return
	var motif := Ink.BLAST
	var tint := color_for(cause)
	match cause:
		"holes", "gravity_core":
			motif = Ink.VORTEX
		"electric_beetle", "laser", "boss_laser":
			motif = Ink.VOLTAGE
		"lava", "arsonist", "fire":
			motif = Ink.FLAME
		"frost":
			motif = Ink.ICE
		"poison":
			motif = Ink.SPORES
	Impact.burst(v, origin, t*1.9, 68., tint, 12, .16)
	# A travelling breakup wave. Sample long bodies evenly, keeping both ends.
	var count := mini(points.size(), 36)
	for i in count:
		var u := float(i)/maxi(1,count-1)
		var f := clampf((t-u*.49)/.49,0.,1.)
		if f <= 0.0 or f >= 1.0: continue
		var at := points[roundi(u*(points.size()-1))]
		var dir := Vector2.from_angle(i*2.4)
		var fall := Vector2(0,12.*f*f) if cause=="holes" else dir*(14.*f)
		Ink.stamp(v,at+fall, (21.+12.*sin(PI*f))*(1.-f*.52),motif,f,Color(Color.WHITE,1.-f))
		var chip := at-dir*(4.+f*17.)+Vector2.DOWN*f*f*7.
		v.draw_line(chip,chip+dir*(6.-f*4.),Color(tint,1.-f),2.2,true)
