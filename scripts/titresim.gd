class_name Titresim extends Node
# Kol titresimi (CLAUDE.md 9.7). Olaylari sinyallerden ve durumdan okur, OyuncuGirdisi.titret ile calar.
# Ayni cihazda birden cok kaynak varsa en guclusu calinir. Tur disinda, elenen/bitiren takimda
# ve duraklatilmisken titresim yoktur.

signal titresti(cihaz: int, zayif: float, guclu: float, sure: float)

const DENGE: Denge = preload("res://denge.tres")
const YENILEME_PAYI := 0.05  # surekli titresimin bitmesine bu kadar kala yeniden istenir

@onready var tur: AlevDiyari = get_parent()

# Su an istenen titresim (sorgulanabilir): cihaz -> {zayif, guclu, kaynak}
var son_istek := {}

var _darbeler: Array[Dictionary] = []  # {takim, cihaz, girdi, zayif, guclu, kalan, kaynak}
var _gonderilen := {}  # cihaz -> {zayif, guclu, bitis}
var _t := 0.0


func _ready() -> void:
	_baglan.call_deferred()  # alt dugumler ana dugumden once hazir olur


func _baglan() -> void:
	for i in 2:
		var s: Sovalye = tur.sovalyeler[i]
		var r: Ruh = tur.ruhlar[i]
		s.atildi.connect(_darbe_ekle.bind(i, s.cihaz, s.girdi, DENGE.titresim_atilma,
				DENGE.titresim_atilma_suresi, "atilma"))
		s.indi.connect(_darbe_ekle.bind(i, s.cihaz, s.girdi, DENGE.titresim_inis,
				DENGE.titresim_inis_suresi, "inis"))
		r.sondurdu.connect(_sondurdu.bind(i))
	tur.tur_bitti.connect(func(_p: Dictionary) -> void: hepsini_durdur())
	_engellere_baglan()


# Gayzer ve kopru sahne hazir olunca baglanir
func _engellere_baglan() -> void:
	for n in get_tree().get_nodes_in_group("tur_dinleyen"):
		var g := n as Gayzer
		if g != null:
			g.puskurdu.connect(_yakinda.bind(g, "gayzer"))
	for k in get_tree().get_nodes_in_group("yanan_kopru"):
		k.coktu.connect(_yakinda.bind(k, "kopru"))
	var dur := get_node_or_null("../Duraklatma") as Duraklatma
	if dur != null:
		dur.duraklatma_degisti.connect(func(d: bool) -> void:
			if d:
				hepsini_durdur())


# Bu cihaza su an hangi titresim isteniyor: {zayif, guclu, kaynak} ya da bos
func istek(cihaz: int) -> Dictionary:
	return son_istek.get(cihaz, {})


func _darbe_ekle(takim: int, cihaz: int, girdi: OyuncuGirdisi, siddet: Vector2, sure: float,
		kaynak: String) -> void:
	_darbeler.append({"takim": takim, "cihaz": cihaz, "girdi": girdi, "zayif": siddet.x,
			"guclu": siddet.y, "kalan": sure, "kaynak": kaynak})


func _sondurdu(_alev: AlevTemel, takim: int) -> void:
	var r: Ruh = tur.ruhlar[takim]
	_darbe_ekle(takim, r.cihaz, r.girdi, DENGE.titresim_sondurme,
			DENGE.titresim_sondurme_suresi, "sondurme")


# Gayzer puskurmesi / kopru cokusu: yakindaki sovalyeye orta, 0,3 sn
func _yakinda(engel: Node3D, kaynak: String) -> void:
	for i in 2:
		var s: Sovalye = tur.sovalyeler[i]
		var fark := s.global_position - engel.global_position
		fark.y = 0.0
		if fark.length() <= DENGE.titresim_yakin_mesafe:
			_darbe_ekle(i, s.cihaz, s.girdi, DENGE.titresim_orta, DENGE.titresim_orta_suresi, kaynak)


func hepsini_durdur() -> void:
	_darbeler.clear()
	son_istek.clear()
	for c: int in _gonderilen.keys():
		Input.stop_joy_vibration(c)
	_gonderilen.clear()


func _physics_process(delta: float) -> void:
	if tur.asama != AlevDiyari.Asama.OYUN:
		if not son_istek.is_empty() or not _gonderilen.is_empty():
			hepsini_durdur()
		return
	_t += delta
	# cihaz -> en guclu aday {zayif, guclu, kaynak, darbe, kalan, girdi}
	var adaylar := {}
	for i in 2:
		if tur.durumlar[i] != AlevDiyari.TakimDurumu.YARISTA:
			continue
		var s: Sovalye = tur.sovalyeler[i]
		var r: Ruh = tur.ruhlar[i]
		_odun(s, r, adaylar)
		_lav(s, adaylar)
	for d in _darbeler:
		d["kalan"] -= delta
	_darbeler = _darbeler.filter(func(d: Dictionary) -> bool:
		return d["kalan"] > 0.0 and tur.durumlar[d["takim"]] == AlevDiyari.TakimDurumu.YARISTA)
	for d in _darbeler:
		_aday(adaylar, d["cihaz"], d["girdi"], d["zayif"], d["guclu"], d["kaynak"], true, d["kalan"])
	_gonder(adaylar)


func _odun(s: Sovalye, r: Ruh, adaylar: Dictionary) -> void:
	var odun := s.odun
	if odun.durum == Odun.Durum.SAGLAM and odun.isi > DENGE.titresim_odun_esigi:
		var t := (odun.isi - DENGE.titresim_odun_esigi) / (Odun.ISI_UST - DENGE.titresim_odun_esigi)
		var v := DENGE.titresim_odun_az.lerp(DENGE.titresim_odun_cok, clampf(t, 0.0, 1.0))
		_aday(adaylar, s.cihaz, s.girdi, v.x, v.y, "isinma", false, 0.0)
	elif odun.durum == Odun.Durum.TUTUSTU:
		# Sovalye ve ruh: guclu, kesik kesik (acik / kapali)
		var gecen := DENGE.tutusma_suresi - odun.kalan
		if int(floorf(gecen / DENGE.titresim_tutusma_aralik)) % 2 == 0:
			var v := DENGE.titresim_tutusma
			_aday(adaylar, s.cihaz, s.girdi, v.x, v.y, "tutusma", false, 0.0)
			_aday(adaylar, r.cihaz, r.girdi, v.x, v.y, "tutusma", false, 0.0)


func _lav(s: Sovalye, adaylar: Dictionary) -> void:
	if not tur.lav.akiyor:
		return
	var d := maxf(tur.lav.uzaklik(s), 0.0)
	if d >= DENGE.titresim_lav_mesafesi:
		return
	var t := 1.0 - d / DENGE.titresim_lav_mesafesi
	var v := DENGE.titresim_lav_az.lerp(DENGE.titresim_lav_cok, t)
	_aday(adaylar, s.cihaz, s.girdi, v.x, v.y, "lav", false, 0.0)


func _aday(adaylar: Dictionary, cihaz: int, girdi: OyuncuGirdisi, z: float, g: float,
		kaynak: String, darbe: bool, kalan: float) -> void:
	var yeni := {"zayif": z, "guclu": g, "kaynak": kaynak, "darbe": darbe, "kalan": kalan,
			"girdi": girdi}
	if adaylar.has(cihaz):
		var eski: Dictionary = adaylar[cihaz]
		var a := maxf(z, g)
		var b := maxf(eski["zayif"], eski["guclu"])
		if a < b or (is_equal_approx(a, b) and z + g <= eski["zayif"] + eski["guclu"]):
			return
	adaylar[cihaz] = yeni


func _gonder(adaylar: Dictionary) -> void:
	son_istek.clear()
	for c: int in adaylar:
		var a: Dictionary = adaylar[c]
		son_istek[c] = {"zayif": a["zayif"], "guclu": a["guclu"], "kaynak": a["kaynak"]}
		var g: Variant = _gonderilen.get(c)
		var sure: float = a["kalan"] if a["darbe"] else DENGE.titresim_yenileme
		var yeniden := g == null or not (is_equal_approx(g["zayif"], a["zayif"])
				and is_equal_approx(g["guclu"], a["guclu"]))
		if not yeniden and a["darbe"] and g["bitis"] < _t:
			yeniden = true
		if not yeniden and not a["darbe"] and g["bitis"] - _t < YENILEME_PAYI:
			yeniden = true
		if not yeniden:
			continue
		(a["girdi"] as OyuncuGirdisi).titret(a["zayif"], a["guclu"], sure)
		_gonderilen[c] = {"zayif": a["zayif"], "guclu": a["guclu"], "bitis": _t + sure}
		titresti.emit(c, a["zayif"], a["guclu"], sure)
	# Artik istenmeyen cihazlar susar
	for c: int in _gonderilen.keys():
		if not adaylar.has(c):
			Input.stop_joy_vibration(c)
			_gonderilen.erase(c)
