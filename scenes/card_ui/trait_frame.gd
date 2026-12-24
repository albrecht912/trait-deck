class_name TraitFrame

## How a trait looks: its colour (Palette.TRAIT) on the corners of the choice cards, and its
## symbol on the results screen. The symbols stay off the cards so they can't hint at what a card
## scores. Decoration only; nothing is scored from them.

const SIZE := Vector2i(150, 210)
const DETAIL := 2.0  # drawn at twice the size, so edges and symbols stay smooth when a card tilts or grows

## Symbols by domain_id (data/seed.json DOMAIN) in a 24 x 24 box, drawn in cream; BACK is the badge's own colour.
const SYMBOLS := {
	1: '<path fill="none" stroke-width="2.6" d="M2.5 9.5C5.5 5 8.5 5 12 9.5S18.5 14 21.5 9.5M2.5 16.5C5.5 12 8.5 12 12 16.5S18.5 21 21.5 16.5"/>',  # Extraversion: wave
	2: '<path stroke-width="1" d="M6.3 17.8C5 13.5 6.5 9.5 10 6.5C13 4 17 2.8 21 2.8C21.2 5.8 20.6 8.2 19.4 10.2L15.8 10.6L18.2 12C17.2 13.6 16 14.8 14.6 15.7L11.6 15.2L13 16.6C11 17.6 8.6 18.2 6.3 17.8Z"/><path fill="none" stroke-width="2" d="M2.6 21.6L6.5 17.6"/><path fill="none" stroke="BACK" stroke-width="1.3" d="M6.8 17.3C9.5 13.5 13 9.5 17 6.6"/>',  # Agreeableness: feather
	3: '<path stroke-width="1" fill-rule="evenodd" d="M10.1 5.3L10.3 2.3L13.7 2.3L13.9 5.3L15.5 5.9L17.7 4.0L20.0 6.3L18.1 8.5L18.7 10.1L21.7 10.3L21.7 13.7L18.7 13.9L18.1 15.5L20.0 17.7L17.7 20.0L15.5 18.1L13.9 18.7L13.7 21.7L10.3 21.7L10.1 18.7L8.5 18.1L6.3 20.0L4.0 17.7L5.9 15.5L5.3 13.9L2.3 13.7L2.3 10.3L5.3 10.1L5.9 8.5L4.0 6.3L6.3 4.0L8.5 5.9ZM15.2 12A3.2 3.2 0 1 0 8.8 12A3.2 3.2 0 1 0 15.2 12Z"/>',  # Conscientiousness: gear
	4: '<path stroke-width="1" d="M19.5 15.2A8.6 8.6 0 1 1 10.2 3.4A7 7 0 0 0 19.5 15.2Z"/>',  # Negative Emotionality: moon
	5: '<path stroke-width="1.6" d="M12.0 3.0L14.5 8.6L20.6 9.2L16.0 13.3L17.3 19.3L12.0 16.2L6.7 19.3L8.0 13.3L3.4 9.2L9.5 8.6Z"/>',  # Open-Mindedness: star
}

static var _made := {}

## The choice card's face; 0 leaves the corners empty.
static func card(domain_id: int) -> Texture2D:
	return _texture(_card_svg(domain_id), SIZE)

## A round badge with the trait's symbol, for the results screen.
static func badge(domain_id: int) -> Texture2D:
	var back: String = "#" + Palette.TRAIT[domain_id].to_html(false)
	var cream := "#" + Palette.CREAM.to_html(false)
	return _texture('<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36">'
		+ '<circle cx="18" cy="18" r="17.5" fill="%s"/>' % back
		+ '<g transform="translate(6.6 6.6) scale(0.95)" fill="%s" stroke="%s" stroke-linecap="round" stroke-linejoin="round">' % [cream, cream]
		+ SYMBOLS[domain_id].replace("BACK", back) + '</g></svg>', Vector2i(36, 36))

static func _texture(svg: String, size: Vector2i) -> Texture2D:
	if not _made.has(svg):
		var img := Image.new()
		img.load_svg_from_string(svg, DETAIL)
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		tex.set_size_override(size)
		_made[svg] = tex
	return _made[svg]

static func _card_svg(domain_id: int) -> String:
	var ink := "#" + Palette.COCOA.to_html(false)
	var cream := "#" + Palette.CREAM.to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="150" height="210" viewBox="0 0 150 210">'
	svg += '<rect x="1" y="1" width="148" height="208" rx="8" fill="%s" stroke="%s" stroke-width="1.6"/>' % [cream, ink]
	svg += '<rect x="7" y="7" width="136" height="196" rx="44" fill="%s" stroke="%s" stroke-width="1.4"/>' % [cream, ink]
	for i in (4 if SYMBOLS.has(domain_id) else 0):
		var right := i % 2 == 1
		var low := i > 1
		var flip := "matrix(%d 0 0 %d %d %d)" % [-1 if right else 1, -1 if low else 1, 150 if right else 0, 210 if low else 0]
		svg += '<path transform="%s" d="M5 7.5Q5 5 7.5 5H39A47.5 47.5 0 0 0 5 39Z" fill="#%s"/>' % [flip, Palette.TRAIT[domain_id].to_html(false)]
	return svg + "</svg>"
