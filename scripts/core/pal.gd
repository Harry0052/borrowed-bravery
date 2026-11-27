class_name Pal
extends RefCounted
## Borrowed Bravery palette: warm miniature rooms at night. The four blueprint
## tokens are WOOD, LIGHT (warm lamplight), BLUE and RED; everything else is
## derived.

const WOOD := Color("8A604B")
const LIGHT := Color("F5CC8E")
const BLUE := Color("566B76")
const RED := Color("D86B5A")

const WOOD_DEEP := Color("5E3F31")
const WOOD_PALE := Color("B48A6E")
const NIGHT := Color("2E2420")
const NIGHT_SOFT := Color("4A3A33")
const CREAM := Color("FBF1E2")
const CREAM_DEEP := Color("EADBC4")
const INK := Color("2B201B")
const INK_SOFT := Color("5A4A42")
const BLUE_DEEP := Color("3E4F58")
const BLUE_PALE := Color("A9BCC6")
const RED_DEEP := Color("A8473A")
const CHEESE := Color("F2C14E")
const MOUSE := Color("A9A2A0")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": NIGHT,
		"surface": CREAM,
		"surface_alt": CREAM_DEEP,
		"primary": LIGHT,
		"on_primary": INK,
		"accent": BLUE_DEEP,
		"on_accent": WHITE,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": RED_DEEP,
		"success": Color("5E8B57"),
		"outline": Color(0, 0, 0, 0.14),
	}
