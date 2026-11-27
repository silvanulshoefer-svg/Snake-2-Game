extends RefCounted
## A beam has a fixed cross-section within its grid cell. Cache the ink,
## coloured stroke and highlights together; timers and pulses draw separately.
const TURRET_ACTIVE := 0
const WORM_ACTIVE := 1
const WORM_WARNING := 2
const BEAMS := [
	'<path d="M7.7 21h26.6" stroke="#101923" stroke-width="8"/><path d="M7.7 21h26.6" stroke="#%s" stroke-width="5.4"/><path d="M7.7 21h26.6" stroke="#f0ece3" stroke-width="1.8"/>',
	'<path d="M1.5 21h39" stroke="#111923" stroke-width="9"/><path d="M1.5 21h39" stroke="#%s" stroke-width="6"/><path d="M1.5 21h39" stroke="#f2f4e8" stroke-width="2"/>',
	'<path d="M1.5 21h39" stroke="#111923" stroke-width="4"/><g stroke="#%s"><path d="M1.5 21h39" stroke-width="1.6"/><path d="M17 13h8 M17 29h8" stroke-opacity=".65"/></g>',
]
static var _textures: Dictionary = {}


static func draw(canvas: CanvasItem, rect: Rect2, axis: Vector2i, style: int, tint: Color) -> void:
	var key := Vector2i(style, (tint.to_rgba32() >> 8))
	if not _textures.has(key):
		var image := Image.new()
		var strokes: String = BEAMS[style] % tint.to_html(false)
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="42" height="42" fill="none">%s</svg>' % strokes, 4.0)
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect(_textures[key], rect, false, Color.WHITE, axis.y != 0)
