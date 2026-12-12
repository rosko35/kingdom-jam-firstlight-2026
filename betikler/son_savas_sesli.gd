extends Node
# Son Savas'i ses yoneticisiyle birlikte acar (deneme sahnesi). Emre'nin son_savas.tscn'sine dokunmaz.
# Calistirma: Godot --path . res://sahneler/son_savas_sesli.tscn

func _ready() -> void:
	var oyun: Node = load("res://sahneler/son_savas.tscn").instantiate()
	add_child(oyun)
	var y := SavasSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
