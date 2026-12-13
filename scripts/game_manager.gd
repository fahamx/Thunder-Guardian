extends Node
var current_level := 1
var hammer_throw_unlocked := false
var lightning_unlocked := false
var bonus_damage := 0
var gold := 0
var shield := false
var boots := false
func next_level():
    if current_level == 3:
        get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/Victory.tscn")
        return
    current_level += 1
    hammer_throw_unlocked = true
    lightning_unlocked = current_level >= 3
    get_tree().call_deferred("change_scene_to_file", "res://scenes/levels/Level%d.tscn" % current_level)
func restart_game():
    current_level = 1
    hammer_throw_unlocked = false
    lightning_unlocked = false
    bonus_damage = 0
    gold = 0
    shield = false
    boots = false
    get_tree().call_deferred("change_scene_to_file", "res://scenes/levels/Level1.tscn")
