extends SceneTree

# MenuSesYonetici testi (gercek lobi ve yukleme sahnesiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/menu_ses_yonetici_testi.gd

var hata := 0
func _d(ad: String, k: bool, ek := "") -> void:
	if k: print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _initialize() -> void:
	_kos()

func _kos() -> void:
	await process_frame
	var y := MenuSesYonetici.new()
	root.add_child(y)
	var ses: Array = []
	y.caldi.connect(func(a): ses.append(a))
	for a in [&"menu_lobi_muzik", &"menu_yukleme_muzik", &"menu_gezinme", &"menu_onay", &"menu_geri"]:
		_d("ses bankasinda: %s" % a, SesBankasi.SESLER.has(a))
	var m = load("res://sahneler/kol_menusu.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await create_timer(0.3).timeout
	_d("lobide lobi muzigi baslar", y.muzik_adi == &"menu_lobi_muzik" and y._muzik != null and y._muzik.playing)
	_d("muzik Muzik veriyolunda dongulu", y._muzik.bus == &"Muzik" and y._muzik.stream.loop, str(y._muzik.bus))
	ses.clear()
	m.ana_sec = 1
	await create_timer(0.2).timeout
	_d("ana menude secim degisince gezinme", ses == [&"menu_gezinme"], str(ses))
	ses.clear()
	m.ekran = "taraf"
	await create_timer(0.2).timeout
	_d("ana -> taraf: onay", ses == [&"menu_onay"], str(ses))
	ses.clear()
	m.hazir = {0: true}
	await create_timer(0.2).timeout
	_d("taraf: hazir olunca onay", ses == [&"menu_onay"], str(ses))
	ses.clear()
	m.hazir = {0: false}
	await create_timer(0.2).timeout
	_d("taraf: hazirdan cikinca geri", ses == [&"menu_geri"], str(ses))
	ses.clear()
	m.ekran = "oyun"
	await create_timer(0.2).timeout
	m.oyun_sec += 1
	await create_timer(0.2).timeout
	_d("taraf -> oyun onay, oyun listesinde gezinme", ses == [&"menu_onay", &"menu_gezinme"], str(ses))
	ses.clear()
	m.ekran = "ana"
	await create_timer(0.2).timeout
	_d("oyun -> ana: geri", ses == [&"menu_geri"], str(ses))
	ses.clear()
	m.ekran = "ana"
	m._ana_kilit = true
	await create_timer(0.2).timeout
	_d("ana menu butonuna basilinca onay", ses == [&"menu_onay"], str(ses))

	var yk = load("res://sahneler/yukleme_ekrani.tscn").instantiate()
	m.queue_free()
	root.add_child(yk)
	current_scene = yk
	await create_timer(0.3).timeout
	_d("yukleme ekraninda yukleme muzigi", y.muzik_adi == &"menu_yukleme_muzik" and y._muzik != null and y._muzik.playing)
	yk.queue_free()
	var bos := Node.new()
	root.add_child(bos)
	current_scene = bos
	await create_timer(0.3).timeout
	_d("baska sahnede muzik kapanir", y.muzik_adi == &"")
	_d("eksik ses yok", y.eksik.is_empty(), str(y.eksik))
	print("")
	print("SONUC: %d hata" % hata)
	quit(1 if hata > 0 else 0)
