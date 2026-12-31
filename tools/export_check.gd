extends SceneTree
## Prints cars and what the sim does with them, for tools/check_model.py. Speed (m/s), turning rate and sideways g each 0.5 s.
func _initialize():
	var out={}
	for x in [["modern_mini","m07"],["touring_stock","x4"]]:
		var c=ChassisConfig.new(); c.load_catalogs(); c.apply_class(x[0]); c.apply_chassis_preset(x[1]); c._enforce_class(); c.apply_surface_preset("crc_black_carpet"); c.sauce_front_width=1.0; c.esc_drag_brake=0.0
		var I=c.get_inertia_tensor(); var aero=c.get_aero()
		out[x[1]]={"m":c.mass_kg,"Iz":I.y,"a":c.get_front_axle_dist_m(),"b":c.get_rear_axle_dist_m(),"tf":c.get_track_width_m(),"tr":c.get_track_width_rear_m(),"h":c.get_cg_height_m(),"kf":c.get_wheel_rate_n_per_m(true),"kr":c.get_wheel_rate_n_per_m(false),"arbf":c.get_arb_stiffness_n_per_m(true),"arbr":c.get_arb_stiffness_n_per_m(false),"rcf":c.roll_center_front_mm,"rcr":c.roll_center_rear_mm,"Rf":c.get_tire_radius_m(true),"Rr":c.get_tire_radius_m(false),"tyf":c.front_tire_data,"tyr":c.rear_tire_data,"surf":c.surface_data,"sauce":c.get_sauce_grip(),"glue":c.front_sidewall_glue,"fdr":c.get_fdr(),"motor":c.motor_data,"drag":aero[0],"down":aero[1],"toef":c.toe_front_deg,"toer":c.toe_rear_deg,"camf":c.camber_front_deg,"camr":c.camber_rear_deg,"lock":c.max_steer_deg,"ack":c.ackermann,"dt":c.drivetrain,"oil":c.diff_oil_cst,"spoolf":c.front_diff_spool,"oilf":c.front_diff_oil_cst,"pre":c.diff_preload_nm,"punch":c.esc_punch}
		for sc in [["quarter",0.5,0.25,5.0],["shut",0.5,0.0,5.0],["launch",0.0,1.0,0.0],["corner",1.0,-1.0,4.0]]:
			var s=VehicleState.new(); s.reset(Vector3.ZERO,0,c.get_cg_height_m()); s.velocity=Vector3(0,0,-sc[3])
			for w in 4: s.wheel_omega[w]=sc[3]/c.get_tire_radius_m(w<2)
			var p=RCPhysicsSolver.new(); var l=[]; var i=0.0
			for k in 300:
				var th=sc[2]
				if th<0: # hold 4 m/s
					var e=sc[3]-s.speed_mps; i=clamp(i+e*0.01,-0.5,0.5); th=clamp(e*0.6+i*0.8,0,1)
				p.step(s,c,null,sc[1],th,0,0.01)
				if k%50==49: l.append([s.speed_mps,abs(s.angular_velocity.y),abs(s.angular_velocity.y)*s.speed_mps/9.81])
			out[x[1]][sc[0]]=l
	print(JSON.stringify(out)); quit()
