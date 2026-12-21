extends RefCounted
## Small pixel pictures for the user interface, drawn as text. Shown at double size.

const Palette := preload("res://game/world/palette.gd")

const SCALE := 2
const PICTURES := {
	"grain": [
		".....yy.....",
		"....yYYy....",
		"..y.yYYy.y..",
		".yYy.yy.yYy.",
		".yYy.kk.yYy.",
		"..yy.kk.yy..",
		".y...kk...y.",
		".yYy.kk.yYy.",
		"..yYykkyYy..",
		"...yykkyy...",
		".....kk.....",
		".....kk.....",
	],
	"wood": [
		"............",
		"...kkkkkkk..",
		"..kyybbbbbk.",
		"..kyybbbbbk.",
		".kkkkkkkkkk.",
		"kyybbbkyybbk",
		"kyybbbkyybbk",
		"kkkkkkkkkkkk",
		"kyybbbkyybbk",
		"kyybbbkyybbk",
		".kkkkkkkkkk.",
		"............",
	],
	"salt": [
		"............",
		"............",
		".....ww.....",
		"....wwww....",
		"...wwwwss...",
		"..wwwwwwss..",
		".wwwwwwwsss.",
		"kkkkkkkkkkkk",
		"kyybbbbbbbbk",
		".kyybbbbbbk.",
		"..kkkkkkkk..",
		"............",
	],
	"silver": [
		"............",
		"...kkkkkk...",
		"..kswwsssk..",
		".kswsssssSk.",
		".kwsskkssSk.",
		".kwskkkksSk.",
		".kwskkkksSk.",
		".ksskkssSk..",
		".kssssssSSk.",
		"..kssssSSk..",
		"...kkkkkk...",
		"............",
	],
	"families": [
		"..kkk..kkk..",
		".kyyykkrrrk.",
		"kyyyyykrrrrk",
		".kttk.kttrk.",
		".kttk.kttrk.",
		"kwwwwkwwwwk.",
		"kwwwwkwwwwk.",
		"krrrrkggggk.",
		".kbbk.kgggk.",
		".kbbk.kgggk.",
		".kkkk.kkkkk.",
		"............",
	],
	"contentment": [
		"............",
		"..rrr..rrr..",
		".rrrrrrrrrr.",
		".rrpprrrrrr.",
		".rrprrrrrrd.",
		".rrrrrrrrrd.",
		"..rrrrrrrd..",
		"...rrrrrd...",
		"....rrrd....",
		".....rd.....",
		"............",
		"............",
	],
	"home": [
		"............",
		"....yyyyk...",
		"...yyyyyyy..",
		"..yYyyyYyyy.",
		".yyyyyyyyyyy",
		".kkkkkkkkkk.",
		"..kwwwwwwk..",
		"..kwbbwkkk..",
		"..kwbbwkbk..",
		"..kwwwwkbk..",
		"..krrrrkbk..",
		"............",
	],
	"protection": [
		".kkkkkkkkkk.",
		".krrrwwrrrk.",
		".krrrwwrrrk.",
		".krrrwwrrrk.",
		".kwwwwwwwwk.",
		".kwwwwwwwwk.",
		".krrrwwrrrk.",
		"..krrwwrrk..",
		"..krrwwrrk..",
		"...krwwrk...",
		"....kwwk....",
		".....kk.....",
	],
	"standing": [
		".s........s.",
		".ss......ss.",
		"..ss....ss..",
		"..sss..sss..",
		"...sssSss...",
		"....sSss....",
		"....SssS....",
		".k.SSssSS.k.",
		".kkSs..sSkk.",
		"..kk....kk..",
		".yykk..kkyy.",
		".y........y.",
	],
	"guest": [
		"............",
		"...rrrrr....",
		"..rrrrrrr...",
		"..kkkkkkk...",
		"..kttttk....",
		"..ktkktk....",
		"..kkkkkk....",
		".kddddddk...",
		".kdddddrrk..",
		".kddyydrrk..",
		".kdddddddk..",
		".kkkkkkkkk..",
	],
	"demolish": [
		"............",
		"..kkkkkkk...",
		".ksssssSSk..",
		".ksssssSSk..",
		"..kkkbbkk...",
		"....kbbk....",
		"....kbbk....",
		"....kbbk....",
		"....kbbk....",
		"....kbbk....",
		"....kbbk....",
		".....kk.....",
	],
	"pause": ["........", ".kk..kk.", ".kk..kk.", ".kk..kk.", ".kk..kk.", ".kk..kk.", ".kk..kk.", "........"],
	"speed_1": ["........", "..kk....", "..kkkk..", "..kkkkk.", "..kkkkk.", "..kkkk..", "..kk....", "........"],
	"speed_2": [
		"............", ".kk...kk....", ".kkkk.kkkk..", ".kkkkkkkkkk.", ".kkkkkkkkkk.", ".kkkk.kkkk..", ".kk...kk....", "............"],
	"speed_4": [
		"................", ".kk...kk...kk...", ".kkkk.kkkk.kkkk.", ".kkkkkkkkkkkkkkk", ".kkkkkkkkkkkkkkk",
		".kkkk.kkkk.kkkk.", ".kk...kk...kk...", "................"],
	"flower": [
		"......r......",
		".r...rrr...r.",
		".rr..rrr..rr.",
		".rrr.rrr.rrr.",
		"..rrrryrrrr..",
		"..rrryyyrrr..",
		"...rrryrrr...",
		"......g......",
		".gg...g...gg.",
		"ggggg.g.ggggg",
		".gGGgggggGGg.",
		"...gg.g.gg...",
		"......g......",
	],
	"stitch": ["..r..", ".r.r.", "r.k.r", ".r.r.", "..r.."],
}

static var _textures := {}


static func has(id: String) -> bool:
	return PICTURES.has(id)


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		var rows: Array = PICTURES[id]
		var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				image.set_pixel(x, y, _color(rows[y][x]))
		image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
		_textures[id] = ImageTexture.create_from_image(image)
	return _textures[id]


static func _color(mark: String) -> Color:
	match mark:
		"k": return Palette.BLACK_EARTH
		"r": return Palette.KALYNA_RED
		"d": return Palette.mix(Palette.KALYNA_RED, Palette.BLACK_EARTH, 0.4)
		"p": return Palette.mix(Palette.KALYNA_RED, Palette.LIME_WHITE, 0.6)
		"y": return Palette.STRAW
		"Y": return Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.5)
		"b": return Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.45)
		"w": return Palette.mix(Palette.LIME_WHITE, Color.WHITE, 0.5)
		"s": return Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.25)
		"S": return Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.5)
		"g": return Palette.mix(Palette.DEEP_GREEN, Palette.BLACK_EARTH, 0.1)
		"G": return Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.5)
		"t": return Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.45), Palette.KALYNA_RED, 0.12)
		_: return Color.TRANSPARENT
