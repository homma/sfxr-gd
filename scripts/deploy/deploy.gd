@tool
extends EditorScript

const utils = preload("res://scripts/lib/utils.gd")

func _run():
    set_project()
    var scene = create_main_scene()
    EditorInterface.save_all_scenes()
    utils.set_main_scene(scene)

func set_project():
    utils.set_project_name("sfxr")

func create_main_scene():

    # root node
    var root = Sfxr.new()
    root.set_name("sfxr")

    # child node
    var child = AudioStreamPlayer.new()
    child.set_name("AudioStreamPlayer")
    utils.add_child(root, child)

    return utils.create_scene_from_node(root, "sfxr")
