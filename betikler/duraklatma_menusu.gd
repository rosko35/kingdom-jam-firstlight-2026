class_name DuraklatmaMenusu
extends CanvasLayer

# Genel duraklatma menusu (13 Aralik, Emre istegi). Oyundan bagimsiz: ust dugumun (oyunun)
# `duraklatildi_degisti(durum)` sinyaline baglanir; duraklayinca gorunur, devam edince gizlenir.
# Secenekler: DEVAM, AYARLAR, TARAF SEC, ANA MENU. Options / Esc'i OYUN okur (duraklat / devam); burada
# okunmaz. Girdi: herhangi bir bagli kolun sol cubugu / D-pad'i, alt dugme = sec, sag dugme = devam;
# klavyede ok tuslari + Enter.
# Hata ayiklama: `-- --duraklat-test [--duraklat-ekran <png>] [--duraklat-devam]`

const Stil = preload("res://betikler/arayuz_stil.gd")

const AYARLAR_YOLU := "res://sahneler/ayarlar_paneli.tscn"
const KOL_MENUSU_SAHNE := "res://sahneler/kol_menusu.tscn"
const KOL_MENUSU_BETIK := "res://betikler/kol_menusu.gd"
const SECENEKLER := ["Devam", "Ayarlar", "Taraf Seç", "Ana Menü"]
const DEVAM := 0
const AYARLAR := 1
const TARAF := 2
const ANA_MENU := 3
const CUBUK_ESIGI := 0.5
const ACILIS_KILIDI := 0.2

var oyun: Node = null
var secili := 0
var acik := false
var ayarlar_var := false
var _panel: Node = null            # acik ayarlar paneli (acikken menu girdi okumaz)
var _cizim: Control = null
var _kilit_t := 0.0                # acilistan sonra girdi almama suresi
var _birakma_bekle := false        # sec / geri dugmesi birakilana kadar girdi alma
var _onceki := {"yukari": false, "asagi": false, "sec": false, "geri": false}
var _devam_bekliyor := false       # DEVAM secildi: dugme birakilinca oyunu surdur
var _devam_t := 0.0
var _t := 0.0

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	ayarlar_var = ResourceLoader.exists(AYARLAR_YOLU)
	_cizim = Control.new()
	_cizim.name = "Cizim"
	_cizim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.draw.connect(_ciz)
	add_child(_cizim)
	visible = false
	oyun = get_parent()
	if oyun != null and oyun.has_signal("duraklatildi_degisti"):
		oyun.connect("duraklatildi_degisti", _duraklatma_degisti)
	_hata_ayiklama()

func _duraklatma_degisti(durum: bool) -> void:
	if durum:
		_ac()
	else:
		_kapat()

func _ac() -> void:
	acik = true
	visible = true
	secili = DEVAM
	_kilit_t = ACILIS_KILIDI
	_birakma_bekle = true
	_devam_bekliyor = false
	_onceki = _oku()
	_cizim.queue_redraw()

func _kapat() -> void:
	acik = false
	visible = false
	_devam_bekliyor = false
	_panel_kapat()

# --- girdi (yoklama; oyunun kendi girdisine dokunmaz) ---

func _oku() -> Dictionary:
	var d := {"yukari": false, "asagi": false, "sec": false, "geri": false}
	for c in Input.get_connected_joypads():
		var y := Input.get_joy_axis(c, JOY_AXIS_LEFT_Y)
		if y < -CUBUK_ESIGI or Input.is_joy_button_pressed(c, JOY_BUTTON_DPAD_UP):
			d["yukari"] = true
		if y > CUBUK_ESIGI or Input.is_joy_button_pressed(c, JOY_BUTTON_DPAD_DOWN):
			d["asagi"] = true
		if Input.is_joy_button_pressed(c, JOY_BUTTON_A):
			d["sec"] = true
		if Input.is_joy_button_pressed(c, JOY_BUTTON_B):
			d["geri"] = true
	if Input.is_physical_key_pressed(KEY_UP):
		d["yukari"] = true
	if Input.is_physical_key_pressed(KEY_DOWN):
		d["asagi"] = true
	if Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER):
		d["sec"] = true
	return d

func _process(dt: float) -> void:
	if not acik:
		return
	_t += dt
	_cizim.queue_redraw()
	if _panel != null:
		return
	var s := _oku()
	if _devam_bekliyor:
		# secen dugme birakilinca (en gec 0,4 sn) surdur: basis oyuna ziplama / vurus olarak gecmesin
		_devam_t += dt
		if (not s["sec"] and not s["geri"]) or _devam_t > 0.4:
			_devam_et()
		return
	_kilit_t = maxf(0.0, _kilit_t - dt)
	if _birakma_bekle and not s["sec"] and not s["geri"]:
		_birakma_bekle = false
	if _kilit_t > 0.0 or _birakma_bekle:
		_onceki = s
		return
	if s["yukari"] and not _onceki["yukari"]:
		_kaydir(-1)
	elif s["asagi"] and not _onceki["asagi"]:
		_kaydir(1)
	if s["sec"] and not _onceki["sec"]:
		_sec(secili)
	elif s["geri"] and not _onceki["geri"]:
		_sec(DEVAM)
	_onceki = s

func _etkin(i: int) -> bool:
	return i != AYARLAR or ayarlar_var

func _kaydir(yon: int) -> void:
	var n := SECENEKLER.size()
	var i := secili
	for k in n:
		i = (i + yon + n) % n
		if _etkin(i):
			break
	secili = i

func _sec(i: int) -> void:
	match i:
		DEVAM:
			_devam_bekliyor = true
			_devam_t = 0.0
		AYARLAR:
			_ayarlari_ac()
		TARAF:
			_kol_menusune_git("taraf", true)
		ANA_MENU:
			_kol_menusune_git("", false)

func _devam_et() -> void:
	_devam_bekliyor = false
	if oyun != null and oyun.has_method("duraklat"):
		oyun.call("duraklat", false)
	elif oyun != null:
		oyun.set("duraklatildi", false)
		_kapat()
	if get_tree().paused:
		get_tree().paused = false

# --- ayarlar paneli (baska sahne; sozlesme: kok Control, signal kapandi, func ac()) ---

func _ayarlari_ac() -> void:
	if _panel != null or not ayarlar_var:
		return
	var sahne = load(AYARLAR_YOLU)
	if not (sahne is PackedScene):
		ayarlar_var = false
		return
	var p: Node = sahne.instantiate()
	if p == null:
		return
	_panel = p
	add_child(p)
	if p.has_signal("kapandi"):
		p.connect("kapandi", _panel_kapandi)
	if p.has_method("ac"):
		p.call("ac")

func _panel_kapandi() -> void:
	_panel_kapat()
	# paneli kapatan basis menude secim yapmasin
	_kilit_t = ACILIS_KILIDI
	_birakma_bekle = true
	_onceki = _oku()

func _panel_kapat() -> void:
	if _panel != null:
		if is_instance_valid(_panel):
			_panel.queue_free()
		_panel = null

# --- sahne degistirme ---

func _kol_menusune_git(ekran: String, donus: bool) -> void:
	if not ResourceLoader.exists(KOL_MENUSU_SAHNE):
		return
	var agac := get_tree()
	var simdiki := ""
	if agac.current_scene != null:
		simdiki = agac.current_scene.scene_file_path
	if ResourceLoader.exists(KOL_MENUSU_BETIK):
		var b = load(KOL_MENUSU_BETIK)
		if b != null:
			# statik degiskenler yoksa set sessizce gecer
			b.set("acilis_ekrani", ekran)
			if donus:
				b.set("donus_sahnesi", simdiki)
	acik = false
	visible = false
	agac.paused = false
	Engine.time_scale = 1.0
	for c in Input.get_connected_joypads():
		Input.stop_joy_vibration(c)
	# Akis (Emirhan) icindeyken zinciri Akis kapatir; taraf seciminden sonra akis bastan baslar.
	var akis := agac.root.get_node_or_null("Akis")
	if akis != null and str(akis.get("mod")) != "":
		if ResourceLoader.exists(KOL_MENUSU_BETIK):
			load(KOL_MENUSU_BETIK).set("donus_sahnesi", "")
		akis.call("lobiye_don")
		return
	agac.change_scene_to_file(KOL_MENUSU_SAHNE)

# --- cizim ---

func _ciz() -> void:
	if not acik or _panel != null:
		if acik:
			_cizim.draw_rect(Rect2(Vector2.ZERO, _cizim.size), Color(0, 0, 0, 0.55))
		return
	var ci := _cizim
	var boyut := ci.size
	ci.draw_rect(Rect2(Vector2.ZERO, boyut), Color(0, 0, 0, 0.55))
	var m := (boyut * 0.5).round()
	var kutu := Rect2(m.x - 330.0, m.y - 330.0, 660.0, 640.0)
	Stil.panel(ci, kutu, Stil.ALTIN, 18, Color(0.035, 0.028, 0.045, 0.93))
	Stil.ust_susleme(ci, kutu, Stil.ALTIN, 18, "†")
	Stil.gotik_orta(ci, "DURAKLATILDI", m.x, kutu.position.y + 112.0, Stil.ALTIN, 78, 10)
	Stil.susleme(ci, m.x, kutu.position.y + 158.0, Color(Stil.ALTIN, 0.75), 6, 18)
	var f := Stil.gotik_yazi()
	var y := kutu.position.y + 252.0
	for i in SECENEKLER.size():
		var ad: String = SECENEKLER[i]
		var boy := 46
		var renk := Color(Stil.KEMIK, 0.72)
		if not _etkin(i):
			renk = Color(Stil.SOLUK, 0.6)
		if i == secili:
			boy = 56
			var nabiz := 0.5 + 0.5 * sin(_t * 5.0)
			renk = Stil.ALTIN.lerp(Color.WHITE, 0.25 + 0.3 * nabiz)
			var en := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			ci.draw_rect(Rect2(kutu.position.x + 40.0, y - 48.0, kutu.size.x - 80.0, 66.0), Color(Stil.ALTIN, 0.10 + 0.05 * nabiz))
			var kay := 4.0 * nabiz
			_ok(ci, Vector2(m.x - en * 0.5 - 44.0 + kay, y - 17.0), 1.0, renk)
			_ok(ci, Vector2(m.x + en * 0.5 + 44.0 - kay, y - 17.0), -1.0, renk)
		var en2 := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		var yer := Vector2(roundf(m.x - en2 * 0.5), y)
		ci.draw_string_outline(f, yer, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 8, Stil.GOLGE)
		ci.draw_string(f, yer, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
		y += 84.0
	_ipucu(ci, m.x, kutu.end.y - 34.0)

# Dolu ucgen ok (yon 1 = saga bakar)
func _ok(ci: CanvasItem, uc: Vector2, yon: float, renk: Color) -> void:
	var p := PackedVector2Array([uc + Vector2(14.0 * yon, 0.0), uc + Vector2(-10.0 * yon, -13.0), uc + Vector2(-10.0 * yon, 13.0)])
	ci.draw_colored_polygon(p, renk)

func _ipucu(ci: CanvasItem, x: float, y: float) -> void:
	var tip := "ps"
	var kollar := Input.get_connected_joypads()
	if not kollar.is_empty():
		tip = KolAyari.cihaz_tipi(kollar[0])
	var f := Stil.gotik_yazi()
	var boy := 24
	var parcalar := [["carpi", "Seç"], ["daire", "Devam"], ["options", "Devam"]]
	var ik := 30.0
	var toplam := 0.0
	for p in parcalar:
		toplam += ik + 8.0 + f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 30.0
	toplam -= 30.0
	var cx := roundf(x - toplam * 0.5)
	for p in parcalar:
		var doku: Texture2D = KolAyari.ikon_tip(tip, p[0])
		if doku != null:
			ci.draw_texture_rect(doku, Rect2(cx, y - ik * 0.72, ik, ik), false, Stil.ALTIN)
		else:
			ci.draw_string(f, Vector2(cx, y), "[" + KolAyari.tus_yazisi_tip(tip, p[0]).left(1) + "]", HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Stil.ALTIN)
		cx += ik + 8.0
		ci.draw_string(f, Vector2(cx, y), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Color(Stil.KEMIK, 0.85))
		cx += f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 30.0

# --- hata ayiklama: -- --duraklat-test [--duraklat-ekran <png>] [--duraklat-devam] ---

func _hata_ayiklama() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.has("--duraklat-test"):
		return
	var yol := ""
	var i := a.find("--duraklat-ekran")
	if i >= 0 and i + 1 < a.size():
		yol = a[i + 1]
	_test_akisi(yol, a.has("--duraklat-devam"))

func _test_akisi(yol: String, devam: bool) -> void:
	await get_tree().create_timer(1.5, true, false, true).timeout
	if oyun != null and oyun.has_method("duraklat"):
		oyun.call("duraklat", true)
	await get_tree().create_timer(0.5, true, false, true).timeout
	print("DURAKLAT-TEST acik=", acik, " oyun.duraklatildi=", oyun.get("duraklatildi"))
	if yol != "":
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		var hata := g.save_png(yol)
		print("DURAKLAT-TEST ekran ", yol, " hata=", hata)
	if devam:
		# sahte girdi: asagi + yukari (secim DEVAM'a doner), sonra Enter
		await _sahte_tus(KEY_DOWN)
		print("DURAKLAT-TEST asagi sonrasi secili=", secili)
		await _sahte_tus(KEY_UP)
		print("DURAKLAT-TEST yukari sonrasi secili=", secili)
		await _sahte_tus(KEY_ENTER)
		await get_tree().create_timer(0.2, true, false, true).timeout
		print("DURAKLAT-TEST devam sonrasi acik=", acik, " oyun.duraklatildi=", oyun.get("duraklatildi"))
	get_tree().quit()

func _sahte_tus(kod: Key) -> void:
	for basili in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = kod
		e.keycode = kod
		e.pressed = basili
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1, true, false, true).timeout
