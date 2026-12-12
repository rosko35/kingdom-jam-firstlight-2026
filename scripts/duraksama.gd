class_name Duraksama extends Node
# Vurus aninda kisa duraksama (hit-stop). Plan olay saymaz (varsayim): odun tutustugunda ve
# bir takim lavda yandiginda. Engine.time_scale kisa sure dusurulur, sonra kendiliginden 1 olur.
# Sure gercek zamandir (olcekten bagimsiz); duraklatma ya da sahne kapanisi hemen eski haline doner.

signal basladi
signal bitti

const DENGE: Denge = preload("res://denge.tres")

@onready var tur: AlevDiyari = get_parent()

var kalan := 0.0  # gercek sn; 0 iken duraksama yok
var _son_ms := 0  # onceki karenin gercek zamani (olcekten etkilenmez)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatmada da eski haline donebilsin
	_baglan.call_deferred()  # alt dugumler ana dugumden once hazir olur


func _baglan() -> void:
	for s in tur.sovalyeler:
		s.odun.tutustu.connect(duraksat)
	tur.takim_yandi.connect(func(_takim: int) -> void: duraksat())


func duraksat() -> void:
	if get_tree().paused:
		return
	if kalan <= 0.0:
		basladi.emit()
	kalan = maxf(kalan, DENGE.duraksama_suresi)
	_son_ms = Time.get_ticks_msec()
	Engine.time_scale = DENGE.duraksama_olcegi


func _process(_delta: float) -> void:
	if kalan <= 0.0:
		return
	if get_tree().paused:
		_bitir()
		return
	# Duvar saati: delta time_scale ile degisebilir, bu degismez
	var simdi := Time.get_ticks_msec()
	kalan -= (simdi - _son_ms) * 0.001
	_son_ms = simdi
	if kalan <= 0.0:
		_bitir()


func _bitir() -> void:
	kalan = 0.0
	Engine.time_scale = 1.0
	bitti.emit()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
