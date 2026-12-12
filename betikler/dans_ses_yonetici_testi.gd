extends SceneTree

# DansSesYonetici testi (gercek sahne, sahte sinyaller). Calistirma:
#   Godot --headless --path . --script res://betikler/dans_ses_yonetici_testi.gd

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
	var o: Node = load("res://sahneler/olum_dansi.tscn").instantiate()
	o.tohum = 5
	root.add_child(o)
	o.set_process(false)
	var y := DansSesYonetici.new()
	o.add_child(y)
	y.set_process(false)
	y.caldi.connect(func(ad, t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici bagli", y._bagli)
	for ad in [&"dans_mukemmel", &"dans_iyi", &"dans_kacti", &"dans_yanlis", &"dans_tutma", &"dans_carpan", &"dans_bag_basladi", &"dans_figur", &"dans_asama", &"dans_figur_bozuldu", &"dans_final_bozuldu", &"dans_muzik", &"geri_sayim", &"basla", &"muhur_kapanma", &"bitise_varis", &"zafer_ezgisi", &"duraklat"]:
		_dogrula("bankada: %s" % ad, SesBankasi.SESLER.has(ad))
	# geri sayim, tur basi
	o.geri_sayim_degisti.emit(3); o.tur_basladi.emit()
	_dogrula("geri sayim", calan.get(&"geri_sayim", 0) == 1)
	_dogrula("tur basi: basla", calan.get(&"basla", 0) == 1)
	_dogrula("muzik caliyor", y._muzik != null)
	_dogrula("muzik perdesi 1.0 (hiz bozulmaz)", y._muzik != null and is_equal_approx(y._muzik.pitch_scale, 1.0))
	_dogrula("muzik Muzik bus'inda", y._muzik != null and y._muzik.bus == &"Muzik", str(y._muzik.bus if y._muzik else ""))
	_dogrula("muzik dosyasi 60 sn'den uzun", y._muzik != null and y._muzik.stream.get_length() > 64.0)
	var mz = y._muzik
	o.duraklatildi_degisti.emit(true)
	_dogrula("duraklatinca muzik durur", mz.stream_paused)
	o.duraklatildi_degisti.emit(false)
	_dogrula("devam edince muzik surer", not mz.stream_paused)
	# notalar
	calan.clear()
	o.nota_isabet.emit(0, 0, "a", "mukemmel"); o.nota_isabet.emit(1, 1, "daire", "iyi")
	_dogrula("mukemmel", calan.get(&"dans_mukemmel", 0) == 1)
	_dogrula("iyi", calan.get(&"dans_iyi", 0) == 1)
	calan.clear()
	o.nota_kacti.emit(0, 0); o.yanlis_tus.emit(1, 1)
	_dogrula("kacti", calan.get(&"dans_kacti", 0) == 1)
	_dogrula("yanlis", calan.get(&"dans_yanlis", 0) == 1)
	calan.clear()
	o.tutma_basladi.emit(0, 0); o.tutma_bitti.emit(0, 0, true); o.tutma_bitti.emit(1, 0, false)
	_dogrula("tutma basladi", calan.get(&"dans_tutma", 0) == 1)
	_dogrula("tutma basarili iyi, erken birakma kacti", calan.get(&"dans_iyi", 0) == 1 and calan.get(&"dans_kacti", 0) == 1, str(calan))
	# carpan: yalniz artista; ayni karede bag acilirsa carpan sesi calmaz
	calan.clear()
	o.carpan_degisti.emit(0, 0, 2); y.guncelle(DT)
	_dogrula("carpan artti", calan.get(&"dans_carpan", 0) == 1)
	calan.clear()
	o.carpan_degisti.emit(0, 0, 1); y.guncelle(DT)
	_dogrula("carpan dusunce ses yok", calan.is_empty(), str(calan))
	calan.clear()
	o.carpan_degisti.emit(0, 0, 2); o.carpan_degisti.emit(0, 1, 2); y.guncelle(DT)
	_dogrula("iki es ayni karede artarsa tek ses", calan.get(&"dans_carpan", 0) == 1, str(calan))
	calan.clear()
	o.carpan_degisti.emit(0, 0, 4); o.bag_bonusu_basladi.emit(0); y.guncelle(DT)
	_dogrula("bag acilis karesinde yalniz bag sesi", calan.get(&"dans_bag_basladi", 0) == 1 and calan.get(&"dans_carpan", 0) == 0, str(calan))
	calan.clear()
	o.bag_bonusu_bitti.emit(0)
	_dogrula("bag bitti", calan.get(&"muhur_kapanma", 0) == 1)
	# asama, figur, final, seyirci
	calan.clear()
	o.asama_degisti.emit(1); o.asama_degisti.emit(2)
	_dogrula("asama 2 sesi (1. asamada yok)", calan.get(&"dans_asama", 0) == 1)
	calan.clear()
	o.esli_figur.emit(0, true, 0); o.esli_figur.emit(1, false, 1)
	_dogrula("figur basarili / bozuldu", calan.get(&"dans_figur", 0) == 1 and calan.get(&"dans_figur_bozuldu", 0) == 1)
	calan.clear()
	o.final_pozu.emit(0, true); o.final_pozu.emit(1, false)
	_dogrula("final basarili / bozuldu", calan.get(&"bitise_varis", 0) == 1 and calan.get(&"dans_final_bozuldu", 0) == 1)
	# duraklat, sonuc
	calan.clear()
	o.duraklatildi_degisti.emit(true); o.duraklatildi_degisti.emit(false)
	_dogrula("duraklat", calan.get(&"duraklat", 0) == 2)
	calan.clear()
	o.tur_bitti.emit({"kazanan": 0}); o.tur_bitti.emit({"kazanan": 2})
	_dogrula("sonuc ezgisi", calan.get(&"zafer_ezgisi", 0) == 2)
	_dogrula("tur bitince muzik birakilir", y._muzik == null)
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true
