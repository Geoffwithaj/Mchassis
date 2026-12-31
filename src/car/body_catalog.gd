class_name BodyCatalog
extends RefCounted

## Tamiya M-chassis bodies in a compact form that BodySpecs.expand() turns into a full shell.
## Real-car millimetres throughout: Z behind the front axle, Y above ground, X from the centreline.
##   fits   chassis wheelbase (mm) the RC body is sold for    wb   real wheelbase
##   top    centreline silhouette from nose to tail           w    half width [nose, middle, tail]
##   fg/rg  windscreen / rear window [z at base, z at top]
##   belt   shoulder line, instead of worked out from the rest
##   crest  front fenders above the hood: [height, reach forward, reach back, x where the rise starts, x where it is full]
##   open   roadster screen [z base, z top, y base, y top]
##   parts  see BodyBuilder      rim  see BodyBuilder.RIMS

const ALL := {
	# ---- 210 mm ----
	"alpine_a110": {"name": "Alpine A110", "fits": 210, "wb": 2100, "rim": "tri", "w": [560, 775, 640], "bow": [170, 90, 110], "tumble": 0.46, "round": [110, 100], "corners": [200, 170],
		"crest": [95, 640, 520, 300, 520], "top": [[-790, 520], [-650, 605], [-150, 690], [430, 800], [900, 1085], [1150, 1130], [1500, 1105], [2050, 900], [2500, 760], [2900, 690], [3060, 620]],
		"fg": [440, 890], "rg": [2200, 1560], "parts": [["mirrors", 600, 860, "chrome"]]},
	"nissan_s15": {"name": "Nissan Silvia S15", "fits": 210, "wb": 2525, "rim": "five", "w": [660, 848, 740], "bow": [190, 100, 130], "tumble": 0.42,
		"top": [[-900, 660], [-760, 720], [430, 900], [1080, 1230], [1450, 1285], [1950, 1245], [2700, 960], [3300, 945], [3545, 900]], "fg": [450, 1070], "rg": [2660, 2020],
		"parts": [["mirrors", 750, 940, "paint"], ["blade", 3440, 1110, 690, 170, 8, "paint"], ["ends", 470, 1030, 3430, 3, 18, 10, "paint"]]},
	"renault_5_turbo": {"name": "Renault 5 Turbo", "fits": 210, "wb": 2430, "rim": "five", "w": [660, 790, 875], "bow": [90, 60, 80], "tumble": 0.27, "flare": 0.007,
		"top": [[-650, 740], [-520, 800], [330, 930], [870, 1270], [1250, 1323], [2150, 1300], [2560, 1230], [2920, 900], [3010, 830]], "fg": [350, 860], "rg": [2890, 2570],
		"parts": [["mirrors", 680, 960, "trim"], ["blade", 2600, 1250, 560, 120, 10, "trim"]]},
	# ---- 225 mm ----
	"alfa_giulia_gta": {"name": "Alfa Romeo Giulia Sprint GTA", "fits": 225, "wb": 2350, "rim": "minilite", "w": [650, 790, 640], "bow": [70, 70, 90], "tumble": 0.36,
		"top": [[-720, 740], [-600, 785], [480, 910], [1000, 1250], [1350, 1315], [1900, 1280], [2480, 930], [3150, 860], [3360, 770]], "fg": [500, 990], "rg": [2455, 1970],
		"parts": [["mirrors", 760, 950, "chrome"]]},
	"mini_cooper_s": {"name": "Mini Cooper S (2006)", "fits": 225, "wb": 2467, "rim": "five", "w": [690, 842, 770], "bow": [120, 80, 80], "tumble": 0.2, "crown": 30,
		"top": [[-700, 820], [-590, 890], [430, 1010], [860, 1350], [1250, 1407], [2300, 1385], [2690, 1330], [2920, 1010], [3000, 930]], "fg": [450, 850], "rg": [2905, 2705],
		"parts": [["mirrors", 720, 1040, "accent"], ["blade", 2740, 1345, 600, 170, 8, "accent"]]},
	"swift_sport": {"name": "Suzuki Swift Sport", "fits": 225, "wb": 2450, "rim": "ten", "w": [700, 866, 780], "bow": [170, 90, 90], "tumble": 0.22, "crown": 32,
		"top": [[-820, 790], [-690, 880], [330, 1040], [960, 1430], [1350, 1500], [2300, 1465], [2790, 1390], [3010, 1030], [3070, 950]], "fg": [350, 950], "rg": [2990, 2800],
		"parts": [["mirrors", 700, 1080, "paint"], ["blade", 2850, 1420, 600, 200, 8, "paint"]]},
	# ---- 239 mm ----
	"fiat_131_abarth": {"name": "Fiat 131 Abarth Rally", "fits": 239, "wb": 2490, "rim": "cross", "w": [760, 860, 800], "bow": [40, 40, 70], "tumble": 0.27, "flare": 0.008, "round": [40, 45],
		"top": [[-760, 790], [-700, 815], [420, 930], [930, 1300], [1250, 1360], [2050, 1345], [2270, 1300], [2650, 960], [3380, 930], [3420, 900]], "fg": [440, 920], "rg": [2620, 2290],
		"parts": [["mirrors", 720, 980, "trim"], ["blade", 2340, 1370, 600, 170, 12, "trim"], ["blade", 3380, 1000, 720, 150, 12, "trim"], ["lamp", 330, 640, -790, 90, "trim"], ["lamp", 115, 640, -790, 90, "trim"]]},
	"ford_escort_mk2": {"name": "Ford Escort Mk.II Rally", "fits": 239, "wb": 2405, "rim": "minilite", "w": [720, 830, 740], "bow": [40, 40, 70], "tumble": 0.27, "flare": 0.009, "round": [40, 45],
		"top": [[-700, 800], [-630, 830], [430, 950], [910, 1330], [1220, 1395], [1950, 1375], [2170, 1325], [2520, 975], [3230, 925], [3280, 895]], "fg": [450, 900], "rg": [2490, 2190],
		"parts": [["mirrors", 720, 990, "trim"], ["blade", 3230, 990, 640, 160, 14, "trim"], ["lamp", 330, 610, -735, 88, "trim"], ["lamp", 115, 610, -735, 88, "trim"]]},
	"honda_s2000": {"name": "Honda S2000", "fits": 239, "wb": 2400, "rim": "five", "w": [650, 875, 740], "bow": [190, 120, 0], "tumble": 0.5, "round": [80, 90],
		"top": [[-810, 660], [-680, 730], [650, 890], [800, 895], [1900, 920], [2400, 940], [3150, 910], [3325, 850]], "open": [700, 1060, 860, 1225], "parts": [["mirrors", 880, 930, "paint"]]},
	"porsche_911": {"name": "Porsche 911 Carrera", "fits": 239, "wb": 2350, "rim": "five", "w": [620, 875, 700], "bow": [190, 140, 110], "tumble": 0.42, "round": [100, 120], "corners": [210, 190],
		"crest": [150, 760, 640, 330, 560], "width": [[-940, 600], [-720, 750], [0, 850], [1500, 850], [2350, 900], [2900, 850], [3330, 680]],
		"top": [[-940, 480], [-800, 555], [-100, 720], [470, 890], [1000, 1240], [1330, 1300], [1750, 1262], [2300, 1090], [2800, 900], [3150, 790], [3330, 660]], "fg": [490, 985], "rg": [2520, 1830],
		"parts": [["mirrors", 760, 930, "paint"], ["lamp", 560, 665, -620, 118, "paint"]]},
	"toyota_gr_yaris": {"name": "Toyota GR Yaris", "fits": 239, "wb": 2560, "rim": "ten", "w": [740, 890, 850], "bow": [180, 90, 110], "tumble": 0.28, "crown": 32, "flare": 0.009,
		"top": [[-830, 770], [-700, 860], [330, 1020], [1000, 1400], [1400, 1455], [2300, 1380], [2830, 1280], [3090, 1030], [3165, 930]], "fg": [350, 990], "rg": [3060, 2840],
		"parts": [["mirrors", 720, 1050, "trim"], ["blade", 2880, 1330, 640, 210, 8, "trim"]]},
	"vw_karmann_ghia": {"name": "VW Karmann Ghia", "fits": 239, "wb": 2400, "rim": "steel", "w": [500, 815, 590], "bow": [170, 130, 100], "tumble": 0.42, "round": [120, 130], "corner": 85, "corners": [200, 200],
		"crest": [120, 700, 560, 300, 520], "top": [[-800, 590], [-620, 700], [100, 810], [520, 910], [970, 1270], [1300, 1330], [1750, 1300], [2350, 960], [2950, 820], [3340, 600]], "fg": [540, 960],
		"rg": [2320, 1850], "parts": [["mirrors", 780, 950, "chrome"]]}
}
