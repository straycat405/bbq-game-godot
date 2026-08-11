extends Control


func _ready() -> void:
	# Phase 1 only trims secondary copy on narrow landscape windows for readability.
	# Portrait/mobile board rearrangement belongs to phase 5.
	get_viewport().size_changed.connect(_update_compact_copy_visibility)
	_update_compact_copy_visibility()


func _update_compact_copy_visibility() -> void:
	var compact := get_viewport_rect().size.x < 900.0
	$SafeArea/Layout/Header/Subtitle.visible = not compact
	$SafeArea/Layout/Footer/Hint.visible = not compact
