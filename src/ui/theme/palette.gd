class_name Palette
extends RefCounted
## Colors used by code (theme builder, custom drawing). Change the look of a game here,
## then run tools/build_theme.cmd to regenerate the theme resource.

const BACKGROUND_DEEP: Color = Color("0b0908")
const BACKGROUND: Color = Color("14100e")
const BACKGROUND_GLOW: Color = Color("3a2318")
const SURFACE: Color = Color("1d1815")
const SURFACE_RAISED: Color = Color("2a231f")
const SURFACE_HOVER: Color = Color("3a302a")
const OUTLINE: Color = Color("4a3d34")
const OUTLINE_BRIGHT: Color = Color("7a6656")
const TEXT: Color = Color("f4e9d8")
const TEXT_DIM: Color = Color("b3a391")
const ACCENT: Color = Color("5fd6b5")
const ACCENT_BRIGHT: Color = Color("8ae8cd")
const ACCENT_TEXT: Color = Color("06221b")

## Set by Settings. When on, meaning is never carried by red against green.
static var color_safe: bool = false


static func positive() -> Color:
	return Color("4cc9f0") if color_safe else Color("5fd38d")


static func negative() -> Color:
	return Color("f77f00") if color_safe else Color("ff6b6b")


static func pickup() -> Color:
	return Color("4cc9f0") if color_safe else Color("59e0c2")


## Money, ore value and everything else that is a reward.
static func gold() -> Color:
	return Color("ffd66b")


## The warm light of the headlamp, for highlights in the UI.
static func lamp() -> Color:
	return Color("ffb866")
