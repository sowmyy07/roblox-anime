class_name CastSpec
# Story cast built on the imported figure: detailed body (rounded edges, hands, shoes) repainted per character,
# a wig lifted from the long-haired figure, and a drawn face that can change expression.

static func all() -> Dictionary:
	return {
		"brother": {"kit": "brother", "scale": 1.14, "skin": "#eec089", "hair": "bro_short", "hair_col": "#0e0e0e", "expr": "bro", "iris": Color("#6b4322"),
			"text": "ask\nme\nwhy", "text_x": -0.02, "text_y": 1.27, "text_z": 0.325, "text_px": 0.0018},
		"narrator": {"kit": "narrator", "scale": 1.25, "skin": "#eec28c", "iris": Color("#4a5560"), "zip": true, "wig": {"tex": "black", "scale": [1.02, 0.7, 1.04], "y": 0.12}, "expr": "deadpan"},
		"mom": {"kit": "mom", "scale": 1.25, "skin": "#f0c898", "collar": "#f6f4ee", "wig": {"tex": "silver", "scale": [1.0, 1.0, 1.02], "y": -0.08}, "expr": "happy", "iris": Color("#3f86d8"), "lash": true, "blush": true},
		"dad": {"kit": "dad", "scale": 1.38, "bulk": 1.3, "arm_bulk": 1.45, "skin": "#e19a5b", "hair": "dad_messy", "hair_col": "#7a2210", "hair_col2": "#b23e1a", "stubble": true, "expr": "dadsmirk", "iris": Color("#5a7a3a")},
		"teacher": {"kit": "teacher", "scale": 1.25, "skin": "#f1cba0", "collar": "#c4ebb6", "bow": "#3f7fe0", "wig": {"tex": "red", "scale": [1.04, 1.05, 1.06], "y": -0.1}, "glasses": "rect", "expr": "happy", "iris": Color("#2f9a5a"), "lash": true},
	}

# Same cast on the imported "Woman Body" anatomy (taller, slimmer, separate hands).
static func all_b() -> Dictionary:
	return {
		"brother": {"kitb": true, "skin": "#eec089", "shirt": "#141416", "sleeve": "short", "pants": "#141416", "shoes": "#0a0a0b", "hair": "bro_short", "hair_col": "#0e0e0e", "expr": "bro",
			"text": "ask\nme\nwhy", "text_x": -0.03, "badge": [0.12, 1.66, "#d8201c"]},
		"narrator": {"kitb": true, "skin": "#eec28c", "shirt": "#101012", "sleeve": "long", "zip": true, "pants": "#101012", "shoes": "#09090a", "wig": {"tex": "black", "scale": [1.02, 0.7, 1.04], "y": 0.12}, "expr": "deadpan"},
		"mom": {"kitb": true, "skin": "#f0c898", "shirt": "#a6dbd0", "knit": true, "sleeve": "long", "collar": "#f6f4ee", "pants": "#f4f2ee", "leg_skin": "#f0c898", "shorts": -0.42, "shoes": "#f7f5f0", "shoe_y": -0.98,
			"wig": {"tex": "silver", "scale": [1.0, 1.0, 1.02], "y": -0.08}, "sheet": 4},
		"dad": {"kitb": true, "bulk": 1.45, "arm_bulk": 1.9, "scale": 1.04, "skin": "#e19a5b", "shirt": "#5a1210", "sleeve": "none", "pants": "#111113", "shoes": "#0b0b0c", "hair": "dad_messy", "hair_col": "#7a2210", "hair_col2": "#b23e1a", "stubble": true, "expr": "dadsmirk"},
		"teacher": {"kitb": true, "skin": "#f1cba0", "shirt": "#62c98f", "knit": true, "sleeve": "long", "hem": "#f1f1ee", "collar": "#c4ebb6", "bow": "#3f7fe0", "pants": "#8c6b3c", "pants_mottled": true, "shoes": "#3a2414",
			"wig": {"tex": "red", "scale": [1.04, 1.05, 1.06], "y": -0.1}, "glasses": "rect", "sheet": 7},
	}

# Classmates on the same body.
static func kids() -> Array:
	return [
		{"kit": "kid0", "scale": 1.12, "iris": Color("#7a4a22"), "skin": "#c98d62", "wig": {"tex": "brown", "scale": [1.0, 0.9, 1.02], "y": 0.0}},
		{"kit": "kid1", "scale": 1.12, "iris": Color("#3f86d8"), "skin": "#f3d2b0", "hair": "messy", "hair_col": "#d0702a"},
		{"kit": "kid2", "scale": 1.12, "iris": Color("#3a2a1a"), "skin": "#8d5a3b", "wig": {"tex": "black", "scale": [1.02, 0.72, 1.04], "y": 0.1}},
		{"kit": "kid3", "scale": 1.12, "iris": Color("#2f9a5a"), "skin": "#f1c9a0", "hair": "spiky", "hair_col": "#e6c35a"},
		{"kit": "kid4", "scale": 1.12, "iris": Color("#8a5ad0"), "skin": "#f6d1ad", "wig": {"tex": "blonde", "scale": [1.0, 1.0, 1.02], "y": -0.08}},
		{"kit": "kid5", "scale": 1.12, "iris": Color("#4a5560"), "skin": "#d9a57c", "hair": "bro_short", "hair_col": "#1a1a1a"},
	]

