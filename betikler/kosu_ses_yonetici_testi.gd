extends SceneTree

# KosuSesYonetici testi (gercek sahne, sahte sinyaller). Calistirma:
#   Godot --headless --path . --script res://betikler/kosu_ses_yonetici_testi.gd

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
	var o: Node = load("res://sahneler/hayat_kosusu.tscn").instantiate()
	root.add_child(o)
	o.set_process(false)
	var y := KosuSesYonetici.new()
	o.add_child(y)
	y.set_process(false)
	y.caldi.connect(func(ad, _t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici bagli", y._bagli)
	for ad in [&"kosu_adim", &"kosu_ziplama", &"kosu_atilma", &"kosu_uyari", &"kosu_kaya", &"kosu_kutuk", &"kosu_alev", &"kosu_ruzgar", &"kosu_isabet", &"kosu_olum", &"kosu_dogma", &"kosu_checkpoint", &"kosu_hamle", &"kosu_yardim", &"kosu_kapi", &"kosu_muzik", &"geri_sayim", &"basla", &"bitise_varis", &"zafer_ezgisi", &"duraklat"]:
		_dogrula("bankada: %s" % ad, SesBankasi.SESLER.has(ad))
	o.geri_sayim_degisti.emit(3); o.tur_basladi.emit()
	_dogrula("geri sayim + basla", calan.get(&"geri_sayim", 0) == 1 and calan.get(&"basla", 0) == 1)
	_dogrula("muzik caliyor, Muzik bus'inda, perde 1", y._muzik != null and y._muzik.bus == &"Muzik" and is_equal_approx(y._muzik.pitch_scale, 1.0))
	_dogrula("muzik dongulu", y._muzik != null and y._muzik.stream.loop)
	var mz = y._muzik
	o.duraklatildi_degisti.emit(true)
	_dogrula("duraklatinca muzik durur", mz.stream_paused)
	o.duraklatildi_degisti.emit(false)
	_dogrula("devam edince surer", not mz.stream_paused)
	calan.clear()
	o.zipladi.emit(0); o.atildi.emit(1)
	_dogrula("ziplama ve atilma", calan.get(&"kosu_ziplama", 0) == 1 and calan.get(&"kosu_atilma", 0) == 1)
	calan.clear()
	o.tuzak_uyari.emit(0, "dusen_kaya")
	_dogrula("tuzak uyarisi", calan.get(&"kosu_uyari", 0) == 1)
	calan.clear()
	for tur in ["dusen_kaya", "kutuk", "ruh_alevi", "ruzgar"]:
		o.tuzak_calisti.emit(0, tur, 1)
	_dogrula("dort tuzak dort ayri ses", calan.size() == 4 and calan.has(&"kosu_kaya") and calan.has(&"kosu_kutuk") and calan.has(&"kosu_alev") and calan.has(&"kosu_ruzgar"), str(calan))
	calan.clear()
	o.tuzak_bosa_gitti.emit(0, "kutuk"); o.tuzak_hazir.emit(0, 1); o.kil_payi.emit(0); o.atilma_kenarda.emit(0); o.catal_secildi.emit(0, 1)
	_dogrula("bosa gitme, hazir, kil payi, kenar, catal: ses yok", calan.is_empty(), str(calan))
	calan.clear()
	o.tuzak_isabet.emit(1, "kutuk", 1); o.kosucu_oldu.emit(1, "kutuk"); o.yeniden_dogdu.emit(1); o.checkpoint.emit(0, 1)
	_dogrula("isabet, olum, dogma, checkpoint", calan.get(&"kosu_isabet", 0) == 1 and calan.get(&"kosu_olum", 0) == 1 and calan.get(&"kosu_dogma", 0) == 1 and calan.get(&"kosu_checkpoint", 0) == 1, str(calan))
	calan.clear()
	calan.clear()
	o.kandirma_odulu.emit(0)
	_dogrula("kandirma odulu: hiz sesi", calan.get(&"kosu_atilma", 0) == 1, str(calan))
	calan.clear()
	o.ruh_hamlesi.emit(0); o.yardim_kilit.emit(0); o.yardim_yakaladi.emit(1)
	_dogrula("hamle ve yardim", calan.get(&"kosu_hamle", 0) == 1 and calan.get(&"kosu_yardim", 0) == 2, str(calan))
	# kosu adimi: yarista, kosuyorken adim PI gecince bir ses
	calan.clear()
	o.faz = "yaris"
	var k = o.kosucular[0]
	k.durum = "kosu"; k.adim = 0.1
	y.guncelle(0.0)
	calan.clear()
	k.adim += PI * 0.9; y.guncelle(0.0)
	_dogrula("yarim adimda ses yok", calan.is_empty(), str(calan))
	k.adim += PI * 0.3; y.guncelle(0.0)
	_dogrula("adim PI'yi gecince 1 ses", calan.get(&"kosu_adim", 0) == 1, str(calan))
	calan.clear()
	k.durum = "bekle"; k.adim += PI * 3.0; y.guncelle(0.0)
	_dogrula("beklerken adim sesi yok", calan.is_empty(), str(calan))
	o.faz = "sonuc"; k.durum = "kosu"; k.adim += PI * 3.0; y.guncelle(0.0)
	_dogrula("yaris disinda adim sesi yok", calan.is_empty(), str(calan))
	calan.clear()
	o.kosucu_bitirdi.emit(0, 40.0); o.tur_bitti.emit({"kazanan": 0}); o.duraklatildi_degisti.emit(true)
	_dogrula("bitis, sonuc, duraklat", calan.get(&"kosu_kapi", 0) == 1 and calan.get(&"zafer_ezgisi", 0) == 1 and calan.get(&"duraklat", 0) == 1, str(calan))
	_dogrula("tur bitince muzik birakilir", y._muzik == null)
	_dogrula("eksik ses yok", y.eksik.is_empty(), str(y.eksik))
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true
