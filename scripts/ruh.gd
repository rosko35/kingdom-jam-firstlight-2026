class_name Ruh extends Area3D

const DENGE: Denge = preload("res://denge.tres")

@export var sovalye_yolu: NodePath
@export var takim := 1
@export var cihaz := 1

@onready var girdi: OyuncuGirdisi = $OyuncuGirdisi
@onready var kure: MeshInstance3D = $Kure
@onready var sovalye: Node3D = get_node(sovalye_yolu)


func _ready() -> void:
	girdi.cihaz = cihaz
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.75, 1.0) if takim == 1 else Color(1.0, 0.6, 0.6)
	kure.material_override = m


func _physics_process(delta: float) -> void:
	var p := global_position + girdi.dunya_yonu() * DENGE.ruh_ucus_hizi * delta
	p.y = DENGE.ruh_yuksekligi
	# Bag siniri: yatay uzaklik asilirsa geri cek
	var fark := p - sovalye.global_position
	fark.y = 0.0
	if fark.length() > DENGE.ruh_bag_siniri:
		fark = fark.normalized() * DENGE.ruh_bag_siniri
		p = Vector3(sovalye.global_position.x + fark.x, p.y, sovalye.global_position.z + fark.z)
	global_position = p
	if girdi.carpi_basildi():
		_sondur()


func _sondur() -> void:
	var en_yakin: AlevTemel = null
	var en_kisa := DENGE.sondurme_menzili
	for n in get_tree().get_nodes_in_group("sondurulebilir"):
		var alev := n as AlevTemel
		if alev == null or alev.sonuk:
			continue
		var d := alev.mesafe(global_position)
		if d <= en_kisa:
			en_kisa = d
			en_yakin = alev
	if en_yakin != null:
		en_yakin.sondur(DENGE.sondurme_suresi)
