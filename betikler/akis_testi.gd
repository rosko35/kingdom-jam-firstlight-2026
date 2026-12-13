extends SceneTree

# Akis (autoload) testi: gercek sahnelerle jam akisi (menu -> yukleme -> oyun -> sonuc -> sonraki ... -> gizli kart ->
# Vice City -> final -> lobi) ve tam versiyon. Oyun sonuclari sahte `tur_bitti` ile verilir (oyunlar bu testte
# oynanmaz). Calistirma:
#   Godot --headless --path . --script res://betikler/akis_testi.gd

var hata := 0
var akis: Node
var olaylar: Array = []

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _initialize() -> void:
	_kos()

func _bekle(sn: float) -> void:
	await create_timer(sn).timeout

# Yukleme ekrani -> oyun sahnesine gec (cadi girisini atla), oyun sahnesini dondurur.
func _yukleme_gec(beklenen: String) -> Node:
	var y := current_scene
	_dogrula("yukleme ekrani acildi: %s" % beklenen, y != null and y.get("oyun") == beklenen,
			str(y.get("oyun")) if y != null else "sahne yok")
	y._gec()
	await _bekle(0.3)
	for n in root.get_children():
		if n is CadiGirisi:
			n.queue_free()
	paused = false
	await _bekle(0.2)
	return current_scene

func _kos() -> void:
	await process_frame
	akis = root.get_node_or_null("Akis")
	if akis == null:
		akis = load("res://betikler/akis.gd").new()
		akis.name = "Akis"
		root.add_child(akis)
	akis.oyun_basladi.connect(func(a, _s): olaylar.append("basladi:" + a))
	akis.oyun_bitti.connect(func(a, _s): olaylar.append("bitti:" + a))
	akis.gizli_bolum.connect(func(): olaylar.append("gizli"))
	print("-- mantik")
	var s: Array[String] = ["hayat_kosusu", "olum_dansi", "duello", "vice_city_tatili"]
	_dogrula("jam sirasi Hayat Kosusu, Olum Dansi, Duello, Vice City", akis.JAM_SIRASI == s, str(akis.JAM_SIRASI))
	_dogrula("hedef(0..2) oyun", akis.hedef(0)["tur"] == "oyun" and akis.hedef(1)["anahtar"] == "olum_dansi"
			and akis.hedef(2)["anahtar"] == "duello")
	_dogrula("hedef(3) gizli bolum karti, hedef(4) final", akis.hedef(3)["tur"] == "gizli" and akis.hedef(4)["tur"] == "final")
	_dogrula("akis disinda zincir kapali", not AkisDurum.zincir and akis.mod == "")

	print("-- menu")
	var menu: Node = load("res://sahneler/kol_menusu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	_dogrula("ana menu uc secenek", menu.ANA_SECENEK == ["OYNA", "TAM VERSIYON", "KONTROLLER"], str(menu.ANA_SECENEK))
	menu.ana_sec = 1
	menu._komut(-1, "onay")
	_dogrula("TAM VERSIYON taraf secimini acar, mod tam", menu.ekran == "taraf" and menu.mod == "tam")
	menu._komut(-1, "onay")        # kol yok: secim yapmadan devam
	_dogrula("tam versiyon oyun listesine gecer (Alev Diyari, Golge Mahzeni)", menu.ekran == "oyun"
			and menu.OYUNLAR.size() == 3 and menu.OYUNLAR[1]["anahtar"] == "alev_diyari"
			and menu.OYUNLAR[2]["anahtar"] == "golge_mahzeni")
	menu.ekran = "ana"
	menu.ana_sec = 0
	menu._komut(-1, "onay")
	_dogrula("OYNA taraf secimini acar, mod jam", menu.ekran == "taraf" and menu.mod == "jam")
	print("-- jam akisi")
	menu._komut(-1, "onay")        # taraf sonrasi: Akis.jam_baslat()
	await _bekle(0.3)
	_dogrula("OYNA Akis'i baslatti (mod jam, zincir acik)", akis.mod == "jam" and AkisDurum.zincir)

	var sonuc_ornek := [
		{"kazanan": 0, "puanlar": [5, 2]},
		{"kazanan": 1, "puanlar": [2, 5]},
		{"kazanan": 0, "puanlar": [5, 2], "rauntlar": [2, 1]},
		{"puan": false, "metin": "MOLA BITTI", "sureler": [10.0, 12.0]},
	]
	var anahtarlar := ["hayat_kosusu", "olum_dansi", "duello"]
	for i in 3:
		var oyun := await _yukleme_gec(anahtarlar[i])
		_dogrula("oyun sahnesi acildi (%s), Akis izliyor" % anahtarlar[i], oyun != null and oyun.has_signal("tur_bitti")
				and olaylar.has("basladi:" + anahtarlar[i]), str(olaylar))
		oyun.tur_bitti.emit(sonuc_ornek[i])
		_dogrula("sonuc kaydedildi", akis.sonuclar.size() == i + 1 and akis.sonuclar[i]["oyun"] == anahtarlar[i])
		akis.devam_et()
		_dogrula("oyun donduruldu (kendini yeniden baslatamaz)", oyun.process_mode == Node.PROCESS_MODE_DISABLED)
		await _bekle(1.3)
		if i < 2:
			_dogrula("sirada bir sonraki oyunun yukleme ekrani", current_scene.get("oyun") == anahtarlar[i + 1])
	_dogrula("Duello'dan sonra GIZLI BOLUM karti", current_scene.get("tur") == "gizli" and olaylar.has("gizli"),
			str(current_scene.get("tur")))
	current_scene.bitti.emit()
	await _bekle(1.3)
	var vice := await _yukleme_gec("vice_city_tatili")
	_dogrula("Vice City acildi", vice != null and vice.has_signal("tur_bitti"))
	vice.tur_bitti.emit(sonuc_ornek[3])
	akis.devam_et()
	await _bekle(1.3)
	_dogrula("Vice City'den sonra final ekrani", current_scene.get("tur") == "final", str(current_scene.get("tur")))
	_dogrula("dort oyunun sonucu final'de", akis.sonuclar.size() == 4 and akis.sonuclar[3]["oyun"] == "vice_city_tatili")
	current_scene.bitti.emit()
	await _bekle(1.3)
	_dogrula("final lobiye doner, akis kapanir", current_scene.scene_file_path == akis.LOBI and akis.mod == "" and not AkisDurum.zincir,
			current_scene.scene_file_path)

	print("-- tam versiyon")
	olaylar.clear()
	akis.tek_oyun("alev_diyari")
	await _bekle(0.3)
	_dogrula("tam versiyon: zincir kapali, mod tek", akis.mod == "tek" and not AkisDurum.zincir)
	var alev := await _yukleme_gec("alev_diyari")
	alev.tur_bitti.emit([5, 2])      # Alev Diyari puanlar dizisi yollar
	_dogrula("dizi sonuc sozluge sarilir", olaylar.has("bitti:alev_diyari"), str(olaylar))
	akis.lobiye_don()
	await _bekle(1.3)
	_dogrula("tam versiyon bitince lobi", current_scene.scene_file_path == akis.LOBI and akis.mod == "")

	print("")
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
