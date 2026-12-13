extends Node
# Hayat Kosusu'nu ses yoneticisiyle birlikte acar (deneme sahnesi). hayat_kosusu.tscn'ye dokunmaz.
# Calistirma: Godot --path . res://sahneler/hayat_kosusu_sesli.tscn

func _ready() -> void:
	var oyun: Node = load("res://sahneler/hayat_kosusu.tscn").instantiate()
	add_child(oyun)
	if oyun.has_node("SesYonetici"):
		return      # 13 Aralik: ses yoneticisi artik ana sahnede bagli
	var y := KosuSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
