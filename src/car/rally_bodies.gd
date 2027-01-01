class_name RallyBodies
extends RefCounted

## 1:10 rally bodies in BodyCatalog's compact format, standing a little higher than the road cars.
##   like   a full shape in BodySpecs to use at this size, with any of its values replaced
## The colours and stripes are our own: no real team or sponsor markings.

const ALL := {
	"rally_wrx": {"name": "Subaru Impreza WRX STI (2002)", "kind": "rally", "fits": 257, "wb": 2525, "rim": "ten", "corners": [0, 0], "w": [780, 885, 830], "bow": [170, 70, 90], "tumble": 0.25, "sill": 215.0,
		"corner": 62.0, "round": [75, 55], "flare": 0.0115,
		"top": [[-880, 880], [-770, 925], [500, 1035], [1060, 1420], [1400, 1480], [2100, 1465], [2480, 1415], [2950, 1150], [3040, 1135], [3450, 1125], [3525, 1060]], "fg": [525, 1050],
		"rg": [2935, 2495],
		"parts": [["mirrors", 790, 1090, "paint"], ["blade", 3440, 1455, 730, 270, 9, "paint"], ["ends", 560, 1290, 3430, 4, 33, 18, "paint"], ["ends", 725, 1440, 3440, 2, 13, 27, "paint"], ["ends", 740, 170, 390, 20, 17, 1.2, "accent"], ["ends", 740, 170, 2915, 20, 17, 1.2, "accent"]]},
	"rally_stratos": {"name": "Lancia Stratos HF", "kind": "rally", "fits": 257, "wb": 2350, "rim": "five", "corners": [0, 0], "w": [820, 885, 850], "bow": [70, 40, 400], "tumble": 0.36, "sill": 205.0,
		"crest": [165, 560, 420, 430, 660], "corner": 40.0, "crown": 20.0, "inset": 14.0, "round": [30, 40], "flare": 0.011,
		"top": [[-800, 430], [-690, 490], [0, 680], [240, 765], [860, 1125], [1060, 1150], [1320, 1135], [1480, 1075], [2000, 1000], [2500, 970], [2820, 970], [2880, 905]],
		"belt": [[-800, 385], [-690, 445], [0, 635], [240, 725], [900, 800], [1450, 935], [1800, 945], [2500, 905], [2880, 850]], "fg": [215, 850],
		"parts": [["mirrors", 640, 860, "trim"], ["blade", 1440, 1190, 600, 170, 10, "paint"], ["ends", 520, 1140, 1430, 3, 10, 13, "paint"], ["lamp", 345, 585, -620, 78, "trim"], ["lamp", 125, 585, -620, 78, "trim"], ["ends", 740, 160, 370, 20, 16, 1.2, "accent"], ["ends", 740, 160, 2715, 20, 16, 1.2, "accent"]]},
	"rally_rs200": {"name": "Ford RS200", "kind": "rally", "fits": 257, "like": "ford_rs200", "scale": 9.844, "sill": 200.0, "flare": 0.008,
		"parts": [["mirrors", 640, 960, "paint"], ["lamp", 330, 790, -700, 96, "trim"], ["lamp", 115, 790, -715, 96, "trim"], ["ends", 740, 170, 390, 20, 17, 1.2, "accent"], ["ends", 740, 170, 2920, 20, 17, 1.2, "accent"]]},
	"rally_delta": {"name": "Lancia Delta HF Integrale", "kind": "rally", "fits": 257, "wb": 2480, "rim": "mesh", "w": [735, 885, 810], "bow": [45, 40, 70], "tumble": 0.25, "sill": 235.0, "round": [40, 45],
		"flare": 0.008, "corner": 50.0, "top": [[-790, 770], [-720, 825], [380, 970], [950, 1370], [1250, 1415], [2250, 1395], [2640, 1355], [2990, 1060], [3080, 1000], [3110, 930]], "fg": [405, 940],
		"rg": [2970, 2655],
		"parts": [["mirrors", 690, 1040, "paint"], ["blade", 2690, 1440, 620, 210, 14, "paint"], ["lamp", 500, 900, -800, 92, "trim"], ["lamp", 180, 900, -800, 92, "trim"], ["ends", 740, 170, 390, 20, 17, 1.2, "accent"], ["ends", 740, 170, 2870, 20, 17, 1.2, "accent"]]},
	"rally_impreza": {"name": "Subaru Impreza (GC8)", "kind": "rally", "fits": 257, "wb": 2520, "rim": "five", "w": [720, 880, 800], "bow": [120, 70, 90], "tumble": 0.31, "sill": 235.0, "round": [60, 55],
		"flare": 0.006, "top": [[-850, 700], [-740, 785], [470, 985], [1040, 1375], [1400, 1445], [2050, 1420], [2330, 1370], [2900, 1095], [3400, 1085], [3490, 1020]], "fg": [495, 1030],
		"rg": [2870, 2345],
		"parts": [["mirrors", 770, 1050, "paint"], ["blade", 3400, 1385, 720, 260, 9, "paint"], ["ends", 560, 1235, 3400, 4, 28, 16, "paint"], ["ends", 740, 170, 390, 20, 17, 1.2, "accent"], ["ends", 740, 170, 2910, 20, 17, 1.2, "accent"]]},
	"rally_quattro": {"name": "Audi quattro", "kind": "rally", "fits": 257, "wb": 2524, "rim": "steel", "w": [760, 870, 800], "bow": [40, 40, 70], "tumble": 0.29, "sill": 235.0, "round": [40, 45], "flare": 0.009,
		"top": [[-900, 780], [-840, 825], [490, 965], [1070, 1345], [1400, 1395], [2000, 1375], [2800, 1035], [3390, 1015], [3480, 960]], "fg": [510, 1060], "rg": [2760, 2050],
		"parts": [["mirrors", 800, 1030, "trim"], ["blade", 3400, 1090, 720, 220, 16, "trim"], ["lamp", 480, 890, -915, 100, "trim"], ["lamp", 165, 890, -915, 100, "trim"], ["ends", 740, 170, 390, 20, 17, 1.2, "trim"], ["ends", 740, 170, 2915, 20, 17, 1.2, "trim"]]},
	"rally_i20": {"name": "Hyundai i20 N Rally", "kind": "rally", "fits": 257, "wb": 2580, "rim": "ten", "w": [740, 905, 850], "bow": [180, 90, 110], "tumble": 0.28, "sill": 220.0, "crown": 32,
		"round": [70, 60], "flare": 0.010, "top": [[-820, 740], [-700, 860], [340, 1050], [1000, 1430], [1400, 1490], [2300, 1430], [2840, 1330], [3130, 1060], [3240, 960]], "fg": [365, 985],
		"rg": [3105, 2855],
		"parts": [["mirrors", 720, 1080, "trim"], ["blade", 3010, 1500, 740, 300, 8, "trim"], ["ends", 740, 1450, 3010, 2, 22, 32, "accent"], ["ends", 400, 1420, 2960, 3, 14, 14, "trim"], ["ends", 750, 170, 390, 20, 17, 1.2, "trim"], ["ends", 750, 170, 2970, 20, 17, 1.2, "trim"]]}
}
