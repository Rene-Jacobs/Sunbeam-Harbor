extends Node3D
var sun:=DirectionalLight3D.new()
func _ready():
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("#269de4")
	sky.sky_horizon_color=Color("#9fe8ff")
	sky.sky_curve=0.21
	sky.ground_horizon_color=Color("#9fe8ff")
	sky.ground_bottom_color=Color("#6bcbf8")
	sky.sun_angle_max=2
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f0f6ff")
	env.ambient_light_energy=0.42
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var light:= WorldEnvironment.new()
	light.environment=env
	add_child(light)
	sun.rotation_degrees=Vector3(-48,-32,0)
	sun.light_energy=0.48
	sun.shadow_enabled=true
	sun.shadow_opacity=.67
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=46
	add_child(sun)
