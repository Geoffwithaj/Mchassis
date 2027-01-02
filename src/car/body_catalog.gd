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
	"honda_s2000": {"name": "Honda S2000", "fits": 239, "wb": 2400, "rim": "five", "w": [650, 875, 740], "bow": [190, 120, 0], "tumble": 0.5, "round": [80, 90],
		"top": [[-810, 660], [-680, 730], [650, 890], [800, 895], [1900, 920], [2400, 940], [3150, 910], [3325, 850]], "open": [700, 1060, 860, 1225], "parts": [["mirrors", 880, 930, "paint"]]},
	"porsche_911": {"name": "Porsche 911 Carrera", "fits": 239, "wb": 2272, "rim": "five", "w": [660, 850, 800], "bow": [200, 80, 110], "tumble": 0.36, "round": [90, 100], "corners": [110, 90], "flare": 0.0075,
		"crest": [185, 900, 760, 300, 520], "width": [[-790, 680], [-600, 800], [-250, 860], [150, 850], [700, 800], [1400, 805], [1850, 880], [2272, 915], [2700, 895], [2950, 850], [3140, 790]],
		"top": [[-790, 530], [-700, 590], [-500, 645], [-150, 750], [200, 850], [470, 920], [680, 1150], [920, 1335], [1300, 1395], [1700, 1375], [2100, 1260], [2500, 1090], [2800, 975], [3000, 910], [3140, 800]],
		"belt": [[-790, 480], [-600, 560], [-100, 700], [470, 835], [1500, 860], [2300, 900], [2700, 890], [2950, 840], [3140, 720]], "fg": [480, 900], "rg": [2560, 1830],
		"parts": [["mirrors", 700, 945, "paint"]]},
	"toyota_gr_yaris": {"name": "Toyota GR Yaris", "fits": 239, "wb": 2560, "rim": "ten", "w": [740, 890, 850], "bow": [180, 90, 110], "tumble": 0.28, "crown": 32, "flare": 0.009,
		"top": [[-830, 770], [-700, 860], [330, 1020], [1000, 1400], [1400, 1455], [2300, 1380], [2830, 1280], [3090, 1030], [3165, 930]], "fg": [350, 990], "rg": [3060, 2840],
		"parts": [["mirrors", 720, 1050, "trim"], ["blade", 2880, 1330, 640, 210, 8, "trim"]]},
	"vw_karmann_ghia": {"name": "VW Karmann Ghia", "fits": 239, "wb": 2400, "rim": "steel", "w": [560, 830, 660], "bow": [230, 150, 110], "tumble": 0.46, "round": [120, 130], "corner": 85, "corners": [110, 110], "flare": 0.006,
		"crest": [160, 820, 760, 300, 500], "width": [[-800, 620], [-600, 760], [-200, 840], [300, 825], [900, 760], [1450, 765], [2050, 850], [2450, 865], [2900, 810], [3330, 650]],
		"top": [[-800, 540], [-730, 615], [-540, 700], [-200, 775], [200, 840], [580, 935], [850, 1170], [1150, 1315], [1480, 1355], [1800, 1315], [2130, 1180], [2450, 990], [2750, 905], [3000, 840], [3200, 745], [3330, 590]],
		"belt": [[-800, 470], [-600, 590], [0, 745], [580, 855], [1500, 880], [2300, 900], [2800, 850], [3330, 520]], "fg": [590, 1130], "rg": [2480, 1830], "parts": [["mirrors", 760, 955, "chrome"]]}
}
