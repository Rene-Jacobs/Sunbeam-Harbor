extends "res://avatar.gd"
## Resident only. Position and facing belong to the story coordinator.
func _init():
	kind=5

func _process(delta:float):
	pose(delta,0.,false)
