extends RefCounted
## The game palette from CLAUDE.md. Shades are mixed from it, so everything stays in one family.

const LIME_WHITE := Color("f2ebdd")
const STRAW := Color("d9a845")
const STEPPE_GRASS := Color("a9a548")
const DEEP_GREEN := Color("3f6b3a")
const BLACK_EARTH := Color("3b2a22")
const DNIPRO_BLUE := Color("3e6e8e")
const KALYNA_RED := Color("b8312f")
const SNOW_BLUE := Color("dde6ee")


static func mix(from: Color, to: Color, share: float) -> Color:
	return from.lerp(to, share)
