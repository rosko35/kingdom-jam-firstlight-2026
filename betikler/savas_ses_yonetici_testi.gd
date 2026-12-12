extends SceneTree

# SavasSesYonetici testi (gercek sahne, sahte sinyaller). Calistirma:
#   Godot --headless --path . --script res://betikler/savas_ses_yonetici_testi.gd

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

func _sifirla() -> void:
	calan.clear()

func _process(_d: float) -> bool:
	if _bitti:
		return true
	_bitti = true
	var o: Node = load("res://sahneler/son_savas.tscn").instantiate()
	o.denge = load("res://betikler/savas_denge.tres").duplicate()
	o.denge.olay_baslangici = 99999.0
	o.tohum = 5
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	var y := SavasSesYonetici.new()
	o.add_child(y)
	y.set_process(false)
	y.caldi.connect(func(ad, t): calan[ad] = calan.get(ad, 0) + 1)
	_dogrula("yonetici bagli", y._bagli)
	# her sesin dosyasi bankada
	for ad in [&"savas_hafif_isabet", &"savas_agir_isabet", &"savas_yukleniyor", &"savas_mukemmel_parry",
			&"savas_parry_kirildi", &"savas_dusus", &"savas_geri_getirme", &"savas_son_vurus",
			&"savas_duello_basladi", &"savas_ruzgar_borusu", &"savas_can_tokmagi", &"savas_buz_dikeni",
			&"savas_olay_uyari", &"savas_ruzgar", &"savas_yildirim", &"savas_kaya", &"savas_buzlanma",
			&"savas_bag_hamlesi"]:
		_dogrula("bankada: %s" % ad, SesBankasi.SESLER.has(ad))
	# geri sayim, faz, duello
	o.geri_sayim_degisti.emit(3); o.faz_degisti.emit("iksir"); o.duello_basladi.emit()
	_dogrula("geri_sayim calar", calan.get(&"geri_sayim", 0) == 1)
	_dogrula("iksir fazi basinda basla", calan.get(&"basla", 0) == 1)
	_dogrula("duello basladi gong", calan.get(&"savas_duello_basladi", 0) == 1)
	# hafif isabet: tek ses
	_sifirla()
	o.kilic_isabet.emit(0, 4.0); y.guncelle(DT)
	_dogrula("hafif isabet: tek ses", calan.get(&"savas_hafif_isabet", 0) == 1 and calan.size() == 1, str(calan))
	# agir isabet: kilic_isabet + agir_vurus ayni karede tek ses (hafif calmaz), aci da calar
	_sifirla()
	o.kilic_isabet.emit(0, 9.0); o.agir_vurus.emit(0, true); y.guncelle(DT)
	_dogrula("agir isabet: yalniz agir", calan.get(&"savas_agir_isabet", 0) == 1 and calan.get(&"savas_hafif_isabet", 0) == 0, str(calan))
	_dogrula("agir isabet: aci", calan.get(&"aci", 0) == 1)
	# parry kirildi: yalniz parry_kirildi
	_sifirla()
	o.parry_kirildi.emit(1); o.agir_vurus.emit(0, true); o.kilic_isabet.emit(0, 5.0); y.guncelle(DT)
	_dogrula("parry kirildi: tek isabet sesi", calan.get(&"savas_parry_kirildi", 0) == 1
			and calan.get(&"savas_agir_isabet", 0) == 0 and calan.get(&"savas_hafif_isabet", 0) == 0, str(calan))
	# bag hamlesi
	_sifirla()
	o.kilic_isabet.emit(1, 12.0); o.bag_hamlesi.emit(1, true); y.guncelle(DT)
	_dogrula("bag hamlesi isabet", calan.get(&"savas_bag_hamlesi", 0) == 1 and calan.get(&"savas_hafif_isabet", 0) == 0, str(calan))
	# parry
	_sifirla()
	o.parry.emit(0, true); o.parry.emit(1, false)
	_dogrula("mukemmel parry", calan.get(&"savas_mukemmel_parry", 0) == 1)
	_dogrula("normal parry", calan.get(&"kalkan_isabet", 0) == 1)
	# savurma, atilma, bag doldu
	_sifirla()
	o.kilic_savruldu.emit(0); o.atilma.emit(1); o.bag_doldu.emit(0)
	_dogrula("savurma", calan.get(&"kilic_savurma", 0) == 1)
	_dogrula("atilma", calan.get(&"atilma", 0) == 1)
	_dogrula("bag doldu", calan.get(&"enerji_doldu", 0) == 1)
	# agir yukleme: erken birakilirsa kesilir
	_sifirla()
	o.agir_yukleniyor.emit(0)
	var p = y._yukleme[0]
	_dogrula("yukleme sesi calar", calan.get(&"savas_yukleniyor", 0) == 1 and p != null)
	o.agir_vurus.emit(0, false)
	_dogrula("yukleme birakilinca kesilir", y._yukleme[0] == null and (p == null or p.is_queued_for_deletion()))
	# ucurum
	_sifirla()
	o.ucurumdan_dustu.emit(0); o.geri_getirildi.emit(0)
	_dogrula("dusus", calan.get(&"savas_dusus", 0) == 1)
	_dogrula("geri getirme", calan.get(&"savas_geri_getirme", 0) == 1)
	# nesneler
	_sifirla()
	o.nesne_uyari.emit("ruzgar_borusu"); o.nesne_uyari.emit("can_sarkaci")
	o.nesne_tetiklendi.emit(0, "buz_dikeni"); o.nesne_tetiklendi.emit(0, "ruzgar_borusu")
	o.nesne_isabet.emit(1, "can_sarkaci")
	_dogrula("ruzgar borusu", calan.get(&"savas_ruzgar_borusu", 0) == 1)
	_dogrula("can tokmagi", calan.get(&"savas_can_tokmagi", 0) == 1)
	_dogrula("buz dikeni yalniz tetiklenince (borusu tetiklenince ek ses yok)", calan.get(&"savas_buz_dikeni", 0) == 1)
	_dogrula("nesne isabeti aci", calan.get(&"aci", 0) == 1)
	# dag olaylari
	_sifirla()
	o.dag_olayi_uyari.emit("ruzgar")
	for tur in ["ruzgar", "yildirim", "kaya", "buz"]:
		o.dag_olayi.emit(tur)
	o.dag_olayi_isabet.emit(0, "yildirim")
	_dogrula("olay uyarisi", calan.get(&"savas_olay_uyari", 0) == 1)
	for ad in [&"savas_ruzgar", &"savas_yildirim", &"savas_kaya", &"savas_buzlanma"]:
		_dogrula("olay sesi: %s" % ad, calan.get(ad, 0) == 1)
	_dogrula("olay isabeti aci", calan.get(&"aci", 0) == 1)
	# iksir (gecici sesler)
	_sifirla()
	o.iksir_hazir.emit(0, "can"); o.karistirma.emit(0, true); o.karistirma.emit(0, false)
	o.iksir_kullanildi.emit(0, "can"); o.iksir_kullanildi.emit(0, "hiz"); o.iksir_kullanildi.emit(0, "dondurma"); o.iksir_bos.emit(1)
	_dogrula("iksir hazir = sunak", calan.get(&"sunak_yandi", 0) == 1)
	_dogrula("muhurleme: yalniz iyi vurus", calan.get(&"muhur_vurus", 0) == 1)
	_dogrula("iksir kullanildi (3 tur)", calan.get(&"odun_kurtarildi", 0) == 1 and calan.get(&"atilma", 0) == 1 and calan.get(&"savas_buzlanma", 0) == 1, str(calan))
	_dogrula("iksir bos", calan.get(&"enerji_yetersiz", 0) == 1)
	# kosu adimi: yalniz duelloda ve hizli_kosu durumunda
	_sifirla()
	o.faz = "duello"
	o.sovalyeler[0].durum = "hizli_kosu"
	for i in 90:
		o.sovalyeler[0].adim += DT * 9.0
		y.guncelle(DT)
	_dogrula("kosarken adim sesi", calan.get(&"adim", 0) >= 3, str(calan.get(&"adim", 0)))
	var onceki: int = calan.get(&"adim", 0)
	o.sovalyeler[0].durum = "dovus"
	for i in 60:
		o.sovalyeler[0].adim += DT * 9.0
		y.guncelle(DT)
	_dogrula("kosmayinca adim yok", calan.get(&"adim", 0) == onceki)
	o.faz = "iksir"
	o.sovalyeler[0].durum = "hizli_kosu"
	for i in 60:
		o.sovalyeler[0].adim += DT * 9.0
		y.guncelle(DT)
	_dogrula("duello disinda adim yok", calan.get(&"adim", 0) == onceki)
	# bitis
	_sifirla()
	o.son_vurus.emit(0)
	o.tur_bitti.emit({"kazanan": 0, "metin": "", "can": [100.0, 0.0]})
	_dogrula("son vurus", calan.get(&"savas_son_vurus", 0) == 1)
	_dogrula("zafer ezgisi", calan.get(&"zafer_ezgisi", 0) == 1)
	o.tur_bitti.emit({"kazanan": 2, "metin": "", "can": [0.0, 0.0]})
	_dogrula("berabere: yenilgi ezgisi", calan.get(&"yenilgi_ezgisi", 0) == 1)
	o.duraklatildi_degisti.emit(true)
	_dogrula("duraklat", calan.get(&"duraklat", 0) == 1)
	_dogrula("eksik ses yok", y.eksik.is_empty(), str(y.eksik))
	# gercek oyunu bir sure calistir: hata cikmasin
	var o2: Node = load("res://sahneler/son_savas.tscn").instantiate()
	o2.denge = load("res://betikler/savas_denge.tres").duplicate()
	o2.tohum = 3
	root.add_child(o2)
	var y2 := SavasSesYonetici.new()
	o2.add_child(y2)
	_dogrula("ikinci sahnede de bagli", y2._bagli)
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
	return true
