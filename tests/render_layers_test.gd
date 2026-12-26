extends Node3D

const Layers := preload("res://scripts/render_layers.gd")

func _ready() -> void:
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1, 0)
	add_child(light)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	add_child(mesh)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1, 4)
	add_child(camera)
	for i in 4:
		await get_tree().process_frame
	for i in 12:
		var mask := 2 if i % 2 == 0 else 1
		Layers.set_mask(mesh, mask)
		if mesh.layers != mask or not mesh.visible:
			get_tree().quit(1)
			return
		await get_tree().process_frame
	mesh.visible = false
	Layers.set_mask(mesh, 2)
	if mesh.visible or mesh.layers != 2:
		get_tree().quit(1)
		return
	light.queue_free()
	mesh.queue_free()
	for i in 3:
		await get_tree().process_frame
	print("Render layer test passed")
	get_tree().quit()
