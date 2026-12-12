extends SceneTree

# MahzenSesYonetici testi (gercek sahne, sahte girdi). Calistirma:
#   Godot --headless --path . --script res://betikler/mahzen_ses_yonetici_testi.gd

const DT := 1.0 / 60.0
var hata := 0
var calan := {}
var _bitti := false

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _process(_d: float) -> bool:
	if _bitti:
		return true
	_bitti = true
	var o: Node = load("res://sahneler/golge_mahzeni.tscn").instantiate()
	o.denge = load("res://betikler/mahzen_denge.tres").duplicate()
	o.tohum = 7
	root.add_child(o)
	o.set_process(false)
	var y: MahzenSesYonetici = o.get_node("SesYonetici")
	y.set_process(false)
	y.caldi.connect(func(ad, t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici sahnede ve bagli", y._bagli)
	# geri sayim ve basla
	for i in int(round((o.denge.geri_sayim + 0.1) / DT)):
		o._process(DT)
		y.guncelle(DT)
	_dogrula("geri_sayim calar", calan.get(&"geri_sayim", 0) >= 1, str(calan.get(&"geri_sayim", 0)))
	_dogrula("basla calar", calan.get(&"basla", 0) == 1)
	# sinyaller
	o.muhur_vuruldu.emit(0, 0); o.muhur_kirildi.emit(1, 1); o.muhur_kapandi.emit(0, 0)
	o.muhur_gorundu.emit(1, 2); o.kilic_savruldu.emit(0)
	o.kalkan_vurdu.emit(0, true); o.kalkan_vurdu.emit(1, false)
	o.golem_fark_etti.emit(0); o.kivilcim_bos.emit(1); o.kivilcim_birakildi.emit(0)
	o.ruh_oda_degistirdi.emit(0, 1)
	for ad in [&"muhur_vurus", &"muhur_kirilma", &"muhur_kapanma", &"muhur_gorundu", &"kilic_savurma",
			&"kalkan_isabet", &"atilma", &"golem_fark_etti", &"enerji_yetersiz", &"kivilcim_birakma", &"perde_gecis"]:
		_dogrula("%s calar" % ad, calan.get(ad, 0) == 1, str(calan.get(ad, 0)))
	o.golem_yakaladi.emit(0)
	for ad in [&"golem_kukreme", &"aci", &"sersem"]:
		_dogrula("yakalanma: %s" % ad, calan.get(ad, 0) == 1)
	# golem yuruyus dongusu: devriyede acik, kukremede kapali
	for i in 30:
		o._process(DT); y.guncelle(DT)
	_dogrula("golem adim dongusu acik", y._dongu.has("golem_0") or y._dongu.has("golem_1"), str(y._dongu.keys()))
	o.golemler[0].durum = "kukreme"; o.golemler[1].durum = "kukreme"
	y.guncelle(DT)
	_dogrula("kukremede golem dongusu kapali", not y._dongu.has("golem_0") and not y._dongu.has("golem_1"))
	# kivilcim dongusu
	o.kivilcimlar.append({"takim": 0, "oda": 1, "u": 5.0, "v": 5.0, "kalan": 4.0})
	y.guncelle(DT)
	_dogrula("kivilcim dongusu acik (rakip odada)", y._dongu.has("kivilcim_0"))
	o.kivilcimlar.clear()
	y.guncelle(DT)
	_dogrula("kivilcim bitince dongu kapali", not y._dongu.has("kivilcim_0"))
	# tur sonu
	o.kazanan = 0; o.puan = [5, 2]
	o.tur_bitti.emit([5, 2])
	_dogrula("zafer ezgisi calar", calan.get(&"zafer_ezgisi", 0) == 1)
	_dogrula("eksik ses yok", y.eksik.is_empty(), str(y.eksik))
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true
