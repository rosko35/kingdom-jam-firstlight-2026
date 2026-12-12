class_name Duraklatma extends Node
# Duraklatma (CLAUDE.md 2.8, bolum 11): herhangi bir oyuncunun Options tusu oyunu duraklatir /
# devam ettirir (yalniz oyun asamasinda). Tur basladiginda bagli olan bir kol koparsa oyun duraklar.

signal duraklatma_degisti(duraklatildi: bool)

@onready var tur: AlevDiyari = get_parent()

# Tur basladiginda bagli olan, tur kolu (cihaz numarasi); hic bagli olmayan kollar izlenmez
var izlenen_kollar: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatilmisken de calissin
	tur.tur_basladi.connect(_tur_basladi)
	Input.joy_connection_changed.connect(_kol_degisti)


func _tur_basladi() -> void:
	izlenen_kollar.clear()
	var bagli := Input.get_connected_joypads()
	for c in _cihazlar():
		if bagli.has(c):
			izlenen_kollar.append(c)


func _cihazlar() -> Array[int]:
	var l: Array[int] = []
	for i in 2:
		l.append(tur.sovalyeler[i].cihaz)
		l.append(tur.ruhlar[i].cihaz)
	return l


func _physics_process(_delta: float) -> void:
	if tur.asama != AlevDiyari.Asama.OYUN:
		return
	for i in 2:
		if tur.sovalyeler[i].girdi.options_basildi() or tur.ruhlar[i].girdi.options_basildi():
			ayarla(not get_tree().paused)
			return


func ayarla(duraklat: bool) -> void:
	if get_tree().paused == duraklat:
		return
	get_tree().paused = duraklat
	duraklatma_degisti.emit(duraklat)


func _kol_degisti(cihaz: int, bagli: bool) -> void:
	if not bagli and tur.asama == AlevDiyari.Asama.OYUN and izlenen_kollar.has(cihaz):
		ayarla(true)
