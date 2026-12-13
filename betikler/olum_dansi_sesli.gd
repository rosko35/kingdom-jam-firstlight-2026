extends Node
# Olum Dansi'ni ses yoneticisiyle birlikte acar (deneme sahnesi). Emre'nin olum_dansi.tscn'sine dokunmaz.
# Calistirma: Godot --path . res://sahneler/olum_dansi_sesli.tscn

func _ready() -> void:
	var oyun: Node = load("res://sahneler/olum_dansi.tscn").instantiate()
	add_child(oyun)
	if oyun.has_node("SesYonetici"):
		return      # 13 Aralik: ses yoneticisi artik ana sahnede bagli
	var y := DansSesYonetici.new()
	y.name = "SesYonetici"
	oyun.add_child(y)
