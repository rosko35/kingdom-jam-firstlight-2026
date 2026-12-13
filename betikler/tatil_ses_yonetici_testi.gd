extends SceneTree

# TatilSesYonetici testi (gercek sahne, sahte sinyaller). Calistirma:
#   Godot --headless --path . --script res://betikler/tatil_ses_yonetici_testi.gd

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
	var o: Node = load("res://sahneler/vice_city_tatili.tscn").instantiate()
	o.sahte_kollar = []
	root.add_child(o)
	o.set_process(false)
	var y := TatilSesYonetici.new()
	o.add_child(y)
	y.set_process(false)
	y.en_kisa_aralik = 0.0
	y.caldi.connect(func(ad, _t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici bagli", y._bagli)
	for ad in [&"geri_sayim", &"basla", &"kosu_checkpoint", &"zafer_ezgisi", &"duraklat"]:
		_dogrula("bankada: %s" % ad, SesBankasi.SESLER.has(ad))
	o.geri_sayim_degisti.emit(3)
	_dogrula("giriste geri sayim + muzik + deniz istendi", calan.get(&"geri_sayim", 0) == 1
			and calan.get(&"tatil_muzik", 0) == 1 and calan.get(&"tatil_dalga", 0) == 1, str(calan))
	calan.clear()
	o.geri_sayim_degisti.emit(2)
	_dogrula("dongu sesleri tekrar baslatilmaz (dosya varsa)", calan.get(&"geri_sayim", 0) == 1
			and (calan.get(&"tatil_muzik", 0) == 0 or not SesBankasi.SESLER.has(&"tatil_muzik")))
	calan.clear()
	o.tur_basladi.emit(); o.gorev_basladi.emit(0, 1)
	_dogrula("basla; gorev basinda ses yok", calan.get(&"basla", 0) == 1 and calan.size() == 1, str(calan))
	calan.clear()
	o.altin_toplandi.emit(0); o.altin_verildi.emit(1, 2); o.satin_alindi.emit(0, "cicek")
	o.altin_yetmedi.emit(1, "kolye"); o.hediye_verildi.emit(0, "cicek"); o.gorev_tamam.emit(0, 1)
	_dogrula("altin, aktarma, satis, yetmedi, hediye, gorev tamam", calan.get(&"tatil_altin", 0) == 1
			and calan.get(&"tatil_altin_ver", 0) == 1 and calan.get(&"tatil_satis", 0) == 1
			and calan.get(&"tatil_yetmedi", 0) == 1 and calan.get(&"tatil_hediye", 0) == 1
			and calan.get(&"kosu_checkpoint", 0) == 1, str(calan))
	calan.clear()
	o.maskot_tepki.emit(0, "selam"); o.maskot_tepki.emit(1, "selam"); o.maskot_tepki.emit(0, "red")
	_dogrula("maskot selami: Kanzi maymun, Indy kedi; red sessiz", calan.get(&"tatil_maymun", 0) == 1
			and calan.get(&"tatil_kedi", 0) == 1 and calan.size() == 2, str(calan))
	calan.clear()
	o.maskot_tepki.emit(0, "selam")
	_dogrula("ayni maskotun selami 3 sn icinde tekrar calmaz", calan.is_empty(), str(calan))
	o.maskot_tepki.emit(0, "satis")
	_dogrula("satis tepkisi bekleme tanimaz", calan.get(&"tatil_maymun", 0) == 1)
	calan.clear()
	o.bolum_tamam.emit()
	_dogrula("bolum tamam: galibiyet sesi", calan.get(&"zafer_ezgisi", 0) == 1)
	o.duraklatildi_degisti.emit(true)
	_dogrula("duraklat", calan.get(&"duraklat", 0) == 1)
	o.tur_bitti.emit({})
	_dogrula("sonucta muzik ve deniz kapanir", y._muzik == null and y._dalga == null)
	print("  eksik dosyalar (indirilecek): ", y.eksik.keys())
	print("")
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true
