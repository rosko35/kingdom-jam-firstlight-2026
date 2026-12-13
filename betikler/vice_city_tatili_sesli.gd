extends Node
# Vice City Tatili'ni ses yoneticisiyle birlikte acar (deneme sahnesi). vice_city_tatili.tscn'ye dokunmaz.
# Calistirma: Godot --path . res://sahneler/vice_city_tatili_sesli.tscn

func _ready() -> void:
	var oyun: Node = load("res://sahneler/vice_city_tatili.tscn").instantiate()
	add_child(oyun)
	var y := TatilSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
