class_name AlevDiyari extends Node
# Tur akisi (CLAUDE.md 2.7): geri sayim -> oyun -> sonuc -> puan.

signal geri_sayim_degisti(sayi: int)
signal tur_basladi
signal takim_bitirdi(takim: int, sira: int)
signal takim_yandi(takim: int)
signal tur_bitti(puanlar: Dictionary)

enum Asama { GERI_SAYIM, OYUN, SONUC }
enum TakimDurumu { YARISTA, BITIRDI, YANDI }

const DENGE: Denge = preload("res://denge.tres")

@onready var lav: Lav = $Dunya/Lav
@onready var kamera: Node = $Dunya/Kamera
@onready var sovalyeler: Array[Sovalye] = [$Dunya/Sovalye1, $Dunya/Sovalye2]
@onready var ruhlar: Array[Ruh] = [$Dunya/Ruh1, $Dunya/Ruh2]
@onready var bitisler: Array[Bitis] = [$Dunya/Serit1/Bitis, $Dunya/Serit2/Bitis]

var asama := Asama.GERI_SAYIM
var sure := 0.0          # oyun basladiktan sonra gecen sure
var geri_sayim := 0.0
# Indeks 0 = takim 1 (mavi), 1 = takim 2 (kirmizi)
var durumlar: Array[TakimDurumu] = [TakimDurumu.YARISTA, TakimDurumu.YARISTA]
var bitis_sureleri: Array[float] = [0.0, 0.0]
var bitis_kareleri: Array[int] = [-1, -1]   # ayni kare karsilastirmasi icin
var yanma_mesafeleri: Array[float] = [0.0, 0.0]
var yanma_kareleri: Array[int] = [-1, -1]
var puanlar := {1: 0, 2: 0}

var _son_sayi := 0


func _ready() -> void:
	for i in 2:
		_takimi_dondur(i, true)
	lav.takip.assign(sovalyeler)
	lav.sovalye_degdi.connect(_lav_degdi)
	for b in bitisler:
		b.sovalye_vardi.connect(_bitise_vardi)
	# Kopru altindaki lav, parkur lavi ile ayni yoldan takimi eler
	for k in get_tree().get_nodes_in_group("yanan_kopru"):
		k.sovalye_dustu.connect(_lav_degdi)
	geri_sayim = DENGE.geri_sayim_suresi
	_son_sayi = ceili(geri_sayim)
	call_deferred("emit_signal", "geri_sayim_degisti", _son_sayi)


func _physics_process(delta: float) -> void:
	match asama:
		Asama.GERI_SAYIM:
			geri_sayim -= delta
			var sayi := ceili(geri_sayim)
			if geri_sayim <= 0.0:
				_oyunu_baslat()
			elif sayi != _son_sayi:
				_son_sayi = sayi
				geri_sayim_degisti.emit(sayi)
		Asama.OYUN:
			sure += delta


func _oyunu_baslat() -> void:
	asama = Asama.OYUN
	sure = 0.0
	for i in 2:
		_takimi_dondur(i, false)
	lav.baslat()
	# Dongulu engeller (gayzer, ates topu, kor yagmuru) iki seritte ayni fazdan baslar
	get_tree().call_group("tur_dinleyen", "tur_basla")
	tur_basladi.emit()


func _takimi_dondur(i: int, dondur: bool) -> void:
	sovalyeler[i].aktif = not dondur
	ruhlar[i].aktif = not dondur


func _bitise_vardi(s: Sovalye) -> void:
	var i := sovalyeler.find(s)
	if i < 0 or asama != Asama.OYUN or durumlar[i] != TakimDurumu.YARISTA:
		return
	durumlar[i] = TakimDurumu.BITIRDI
	bitis_sureleri[i] = sure
	bitis_kareleri[i] = Engine.get_physics_frames()
	var sira := 1
	for k in 2:
		if k != i and durumlar[k] == TakimDurumu.BITIRDI and bitis_kareleri[k] < bitis_kareleri[i]:
			sira += 1
	_yaristan_cikar(i)
	takim_bitirdi.emit(i + 1, sira)
	_bitti_mi()


func _lav_degdi(s: Sovalye) -> void:
	var i := sovalyeler.find(s)
	if i < 0 or asama != Asama.OYUN or durumlar[i] != TakimDurumu.YARISTA:
		return
	durumlar[i] = TakimDurumu.YANDI
	yanma_mesafeleri[i] = s.ilerleme()
	yanma_kareleri[i] = Engine.get_physics_frames()
	_yaristan_cikar(i)
	takim_yandi.emit(i + 1)
	_bitti_mi()


func _yaristan_cikar(i: int) -> void:
	_takimi_dondur(i, true)
	lav.takip.erase(sovalyeler[i])
	if kamera.has_method("takipten_cikar"):
		kamera.takipten_cikar(sovalyeler[i])


func _bitti_mi() -> void:
	if durumlar.has(TakimDurumu.YARISTA):
		return
	asama = Asama.SONUC
	lav.durdur()
	puanlar = _puanla()
	tur_bitti.emit(puanlar)


# 2.7 tablosu
func _puanla() -> Dictionary:
	var p := {1: 0, 2: 0}
	var bitiren := []
	for i in 2:
		if durumlar[i] == TakimDurumu.BITIRDI:
			bitiren.append(i)
	if bitiren.size() == 2:
		var a: int = bitiren[0]
		var b: int = bitiren[1]
		if bitis_kareleri[a] == bitis_kareleri[b]:
			# Ayni karede varis: ikisi de ilk sayilir (varsayim)
			p[a + 1] = 3
			p[b + 1] = 3
		else:
			var ilk := a if bitis_kareleri[a] < bitis_kareleri[b] else b
			p[ilk + 1] = 3
			p[(1 - ilk) + 1] = 1
	elif bitiren.size() == 1:
		p[bitiren[0] + 1] = 3
	else:
		# Ikisi de yandi: daha uzaga giden 2, diger 0; esitse ikisi de 2 (varsayim)
		var m1 := yanma_mesafeleri[0]
		var m2 := yanma_mesafeleri[1]
		if is_equal_approx(m1, m2):
			p[1] = 2
			p[2] = 2
		elif m1 > m2:
			p[1] = 2
		else:
			p[2] = 2
	return p


func takim_durumu(takim: int) -> TakimDurumu:
	return durumlar[takim - 1]
