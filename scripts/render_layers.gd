extends RefCounted
## Unpair a visible instance from local lights before changing its render layer.
## Godot's scene culler can retain stale light pairs when a live mesh changes layers.
static func set_mask(instance: VisualInstance3D, mask: int) -> void:
	if instance.layers == mask:
		return
	var was_visible := instance.visible
	if was_visible:
		instance.visible = false
	instance.layers = mask
	if was_visible:
		instance.visible = true
