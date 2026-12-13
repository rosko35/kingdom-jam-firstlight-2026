extends Node
# Duello'yu ses yoneticisiyle birlikte acar (deneme sahnesi). duello.tscn'ye dokunmaz.
# Calistirma: Godot --path . res://sahneler/duello_sesli.tscn  (komut satiri bayraklari aynen gecer: -- --botlar 2,3)

func _ready() -> void:
	var oyun: Node = load("res://sahneler/duello.tscn").instantiate()
	add_child(oyun)
	if oyun.has_node("SesYonetici"):
		return      # 13 Aralik: ses yoneticisi artik ana sahnede bagli
	var y := DuelloSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
