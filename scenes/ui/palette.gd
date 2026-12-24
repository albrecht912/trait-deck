class_name Palette

## TraitDeck monochrome palette: every colour is the hue of the main cream #FFF9EC (about 41°),
## only lighter or darker. game_theme.tres and the .tscn files use these same hex values.
## Text pairs: COCOA on CREAM/PAPER/SAND/WHEAT, UMBER for secondary text, CREAM on COCOA/ESPRESSO.

const CREAM := Color("FFF9EC")    # main colour: panels, page backgrounds
const PAPER := Color("F9EDD2")    # inputs, secondary surfaces
const SAND := Color("EEDCB5")     # borders, hover, track backgrounds
const WHEAT := Color("D9C18C")    # buttons, accents
const CARAMEL := Color("B89851")  # strong accent: selected, progress fill, markers
const UMBER := Color("856B32")    # secondary text
const COCOA := Color("51411F")    # body text, dark cards
const ESPRESSO := Color("29210F") # darkest: fades, dim overlays (use with alpha)

## The five traits by domain_id: the only hues outside the cream family, kept muted and equally
## dark so cream symbols read on all of them (at least 3:1).
const TRAIT := {
	1: Color("B57A24"),  # Extraversion: honey
	2: Color("B8685C"),  # Agreeableness: clay rose
	3: Color("668250"),  # Conscientiousness: sage
	4: Color("587A9A"),  # Negative Emotionality: dusk blue
	5: Color("8A6596"),  # Open-Mindedness: plum
}

const DIM := Color(0.16, 0.13, 0.06, 0.55)  # ESPRESSO at 55% for overlays behind popups
