extends Node
# Hayat Kosusu'nu ses yoneticisiyle birlikte acar (deneme sahnesi). hayat_kosusu.tscn'ye dokunmaz.
# Calistirma: Godot --path . res://sahneler/hayat_kosusu_sesli.tscn

func _ready() -> void:
	var oyun: Node = load("res://sahneler/hayat_kosusu.tscn").instantiate()
	add_child(oyun)
	var y := KosuSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
