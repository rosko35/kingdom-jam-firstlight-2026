extends SceneTree

# DuelloSesYonetici testi (gercek sahne, sahte sinyaller + botlu kisa mac). Calistirma:
#   Godot --headless --path . --script res://betikler/duello_ses_yonetici_testi.gd

var hata := 0
var calan := {}
var _adim := 0
var o: Node
var y: DuelloSesYonetici

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _process(_d: float) -> bool:
	_adim += 1
	if _adim == 1:
		_sinyaller()
		return false
	if _adim < 900:          # botlu mac: ~15 sn
		return false
	_mac_sonu()
	print("")
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true

func _sinyaller() -> void:
	print("-- sinyaller")
	o = load("res://sahneler/duello.tscn").instantiate()
	o.sahte_kollar = []
	root.add_child(o)
	o.set_process(false)
	y = DuelloSesYonetici.new()
	o.add_child(y)
	y.set_process(false)
	y.en_kisa_aralik = 0.0
	y.caldi.connect(func(ad, _t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici bagli", y._bagli)
	for ad in [&"kilic_savurma", &"savas_hafif_isabet", &"savas_agir_isabet", &"atilma", &"sicrama", &"inis",
			&"kosu_hamle", &"savas_mukemmel_parry", &"sersem", &"geri_sayim", &"basla", &"savas_son_vurus",
			&"zafer_ezgisi", &"duraklat", &"savas_olay_uyari"]:
		_dogrula("bankada: %s" % ad, SesBankasi.SESLER.has(ad))
	o.geri_sayim_degisti.emit(3); o.raunt_basladi.emit(1)
	_dogrula("geri sayim + basla + muzik istendi", calan.get(&"geri_sayim", 0) == 1 and calan.get(&"basla", 0) == 1
			and calan.get(&"duello_muzik", 0) == 1, str(calan))
	calan.clear()
	o.raunt_basladi.emit(2)
	_dogrula("2. rauntta muzik yeniden baslatilmaz (dosya varsa)", calan.get(&"basla", 0) == 1
			and (calan.get(&"duello_muzik", 0) == 0 or not SesBankasi.SESLER.has(&"duello_muzik")))
	calan.clear()
	o.kombo_savruldu.emit(0, 1); o.kombo_isabet.emit(0, 1); o.kombo_isabet.emit(1, 3)
	_dogrula("kombo: savurus, hafif, bitirici agir", calan.get(&"kilic_savurma", 0) == 1
			and calan.get(&"savas_hafif_isabet", 0) == 1 and calan.get(&"savas_agir_isabet", 0) == 1, str(calan))
	calan.clear()
	o.dash.emit(0); o.zipladi.emit(1); o.dalis_vurusu.emit(0, true); o.dalis_vurusu.emit(1, false)
	_dogrula("dash, zipla, dalis (isabet agir, iska inis)", calan.get(&"atilma", 0) == 1 and calan.get(&"sicrama", 0) == 1
			and calan.get(&"savas_agir_isabet", 0) == 1 and calan.get(&"inis", 0) == 1, str(calan))
	calan.clear()
	o.tekme.emit(0, false)
	_dogrula("iska tekme sessiz", calan.is_empty(), str(calan))
	o.tekme.emit(0, true); o.duvara_carpti.emit(1, 0)
	_dogrula("tekme isabeti, duvar + sersem", calan.get(&"duello_tekme", 0) == 1 and calan.get(&"duello_duvar", 0) == 1
			and calan.get(&"sersem", 0) == 1, str(calan))
	calan.clear()
	o.top_atildi.emit(0); o.top_isabet.emit(0, 1); o.top_sektirildi.emit(1); o.parry.emit(0, true); o.toplar_carpisti.emit()
	_dogrula("top: atis, isabet, sektirme, deflect, patlama", calan.get(&"duello_top_at", 0) == 1
			and calan.get(&"duello_top_isabet", 0) == 1 and calan.get(&"savas_mukemmel_parry", 0) == 1
			and calan.get(&"duello_deflect", 0) == 1 and calan.get(&"duello_patlama", 0) == 1, str(calan))
	calan.clear()
	o.isinlandi.emit(1); o.parry.emit(0, false); o.nakavt.emit(1, 0); o.ani_olum_basladi.emit()
	_dogrula("isinlanma, kalkan, kirilma, nakavt, ani olum", calan.get(&"kosu_hamle", 0) == 1
			and calan.get(&"duello_kalkan", 0) == 1
			and calan.get(&"duello_nakavt", 0) == 1 and calan.get(&"savas_olay_uyari", 0) == 1, str(calan))
	calan.clear()
	o.hasar_aldi.emit(0, 0, 10.0); o.raunt_bitti.emit(1, 0); o.takim_kazandi.emit(0)
	_dogrula("hasar, raunt sonu, takim kazandi: ayri ses yok", calan.is_empty(), str(calan))
	calan.clear()
	o.blok.emit(0)
	_dogrula("blok tusu bilerek sessiz", calan.is_empty(), str(calan))
	o.agir_yukleniyor.emit(0); o.kombo_dal.emit(0, "kaldir"); o.kombo_dal.emit(1, "dalis"); o.dalga_isabet.emit(0, 1)
	_dogrula("agir yukleme, kombo dallari, dalga isabeti", calan.get(&"savas_yukleniyor", 0) == 1
			and calan.get(&"kilic_savurma", 0) == 1 and calan.get(&"sicrama", 0) == 1
			and calan.get(&"savas_hafif_isabet", 0) == 1, str(calan))
	calan.clear()
	o.heal_basladi.emit(0, 0); o.heal_kesildi.emit(0, 0); o.heal_bitti.emit(1, 0)
	_dogrula("heal basladi / kesildi / bitti", calan.get(&"duello_heal", 0) == 1
			and calan.get(&"enerji_yetersiz", 0) == 1 and calan.get(&"enerji_doldu", 0) == 1, str(calan))
	calan.clear()
	o.ulti_doldu.emit(0); o.ulti_basladi.emit(0); o.ulti_top_verildi.emit(0); o.ulti_bitti.emit(0)
	_dogrula("ulti hazir, basladi, top verildi; bitti sessiz", calan.get(&"duello_ulti_hazir", 0) == 1
			and calan.get(&"savas_bag_hamlesi", 0) == 1 and calan.get(&"kosu_yardim", 0) == 1 and calan.size() == 3, str(calan))
	calan.clear()
	o.kare_olaylari.clear()
	o.ulti_dalga.emit(0)
	o.kare_olaylari.append({"tur": "ulti_isabet", "takim": 0, "son": false})
	y.guncelle(0.016)
	o.kare_olaylari.clear()
	_dogrula("ulti atisi ve isabeti kendi adlariyla", calan.get(&"duello_ulti_at", 0) == 1
			and calan.get(&"duello_ulti_isabet", 0) == 1 and not calan.has(&"duello_top_at"), str(calan))
	calan.clear()
	o.kare_olaylari.append({"tur": "ulti_isabet", "takim": 0, "son": true})
	y.guncelle(0.016)
	o.kare_olaylari.clear()
	_dogrula("ultinin son topu buyuk patlama", calan.get(&"duello_ulti_patlama", 0) == 1, str(calan))
	calan.clear()
	for tur in ["hucum_isabet", "kaldir_isabet", "blok_kirildi"]:
		o.kare_olaylari.append({"tur": tur, "takim": 0})
	y.guncelle(0.016)
	o.kare_olaylari.clear()
	_dogrula("hucum, kaldirma tekmesi, blok kirildi isabetleri", calan.get(&"savas_agir_isabet", 0) == 1
			and calan.get(&"duello_tekme", 0) == 1 and calan.get(&"savas_parry_kirildi", 0) == 1, str(calan))
	calan.clear()
	o.faz = "son_vurus"
	y.guncelle(0.016)
	_dogrula("son vurus agir cekimi", calan.get(&"savas_son_vurus", 0) == 1)
	calan.clear()
	o.duraklatildi_degisti.emit(true)
	_dogrula("duraklat", calan.get(&"duraklat", 0) == 1)
	o.tur_bitti.emit({})
	_dogrula("mac sonu zafer ezgisi, muzik kapanir", calan.get(&"zafer_ezgisi", 0) == 1 and y._muzik == null)
	var en := DuelloSesYonetici.new()
	en.oyun = o
	o.gercek_t = 5.0
	en.efekt_db = 0.0
	_dogrula("ayni ses en_kisa_aralik icinde iki kez calmaz", en._cal(&"sicrama") != null and en._cal(&"sicrama") == null)
	en.free()
	o.queue_free()
	# botlu gercek mac (sesli sahne)
	print("-- botlu mac (duello_sesli.tscn)")
	calan.clear()
	var s: Node = load("res://sahneler/duello_sesli.tscn").instantiate()
	root.add_child(s)
	var oy: Node = s.get_child(0)
	oy.sahte_kollar = []
	BotT.new(7, 0.7).bagla(oy, [0, 1, 2, 3])
	var ys: DuelloSesYonetici = oy.get_node("SesYonetici")
	ys.caldi.connect(func(ad, _t): calan[ad] = calan.get(ad, 0) + 1)
	set_meta("ys", ys)

const BotT := preload("res://betikler/duello_bot.gd")

func _mac_sonu() -> void:
	var ys: DuelloSesYonetici = get_meta("ys")
	_dogrula("botlu macta sesler caldi", calan.get(&"kilic_savurma", 0) > 0 and calan.get(&"duello_top_at", 0) > 0
			and calan.get(&"basla", 0) >= 1, str(calan))
	print("  eksik dosyalar (indirilecek): ", ys.eksik.keys())
