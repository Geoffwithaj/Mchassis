extends SceneTree
## Walks the main menu with a simulated pad and prints where it got to. Ends in Practice.
##   godot --headless --path . -s tools/menu_check.gd

var m
var n:=0
func _initialize(): m=load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func foc(): var f=root.gui_get_focus_owner(); return str(f.get_meta("row","?")) if f else "none"
func press(b):
	if m._menu_pad.steer_menu(m._menu,m._radio,[b] as Array[int],0.016): m._menu.go_back()
func _process(_d):
	n+=1
	match n:
		5: m._menu_pad._move(m._menu,root.gui_get_focus_owner(),null,Vector2i.DOWN)
		8: press(JOY_BUTTON_A)
		12: print("pad A -> ",m._menu._page," focus ",foc()); m._menu_pad._move(m._menu,root.gui_get_focus_owner(),null,Vector2i.RIGHT)
		16: print("track -> ",m._menu.race["track"]," focus ",foc()); for i in 6: m._menu_pad._move(m._menu,root.gui_get_focus_owner(),null,Vector2i.DOWN)
		20: print("down 6 -> ",foc()); press(JOY_BUTTON_B)
		24: print("B -> ",m._menu._page," focus ",foc()); m._menu_pad._move(m._menu,root.gui_get_focus_owner(),null,Vector2i.UP)
		27: press(JOY_BUTTON_A)
		31: print("practice ",m._hud.visible," view ",m._camera.get_view_name()); quit()
	return false
