class_name KolMenusu
extends Control

# Ana menu + taraf secimi + oyun secimi (13 Aralik, Emre istegi; yerlesim yer tutucu, sheet'ler takimin:
# arayuz/menu/). Tek Control, _draw ile. Ayarlar ayri sahne (sahneler/ayarlar_paneli.tscn).
# Taraf secimi sonucu KolAyari.ata([c0, c1, c2, c3]) ile yazilir (yuva -> cihaz, -1 = kol yok);
# butun oyunlar kolu Girdi -> KolAyari uzerinden okur.
#
# Disaridan (duraklatma menusu):
#   KolMenusu.acilis_ekrani = "taraf" / "oyun"  -> sahne o ekranda acilir, degisken bosaltilir.
#   KolMenusu.donus_sahnesi = "res://..."        -> taraf secimi bitince oyun listesi yerine o sahne acilir.
#   KolMenusu.son_oyun                           -> menuden en son baslatilan oyunun sahne yolu.
#
# Calistirma: Godot --path . res://sahneler/kol_menusu.tscn
# Ekran goruntusu: ... -- --ekran yol.png --ekran_adi ana|taraf|oyun|ayar_ses|ayar_goruntu|
#                        ayar_kontrol_ps|ayar_kontrol_xbox  [--sahte] [--oyun_no N]
#   --sahte: gercek kol yerine 4 sahte kol (2 PS, 2 Xbox); ekran goruntusu olmadan da calisir,
#            o zaman klavye (oklar, Enter, Y, Esc) 1. sahte kolu surer (kural denemesi icin).

const Stil = preload("res://betikler/arayuz_stil.gd")
const Sheet = preload("res://betikler/menu_sheet.gd")
const IkonIpucu = preload("res://betikler/ikon_ipucu.gd")

const EN := 1920.0
const BOY := 1080.0
const MAVI := Color("#4f8dff")
const KIRMIZI := Color("#ff4f5e")
const YESIL := Color("#5ee08a")
const ALTIN := Color("#e8c46e")
const ARKA := Color("#0b0810")
const PANEL_ZEMIN := Color(0.085, 0.085, 0.10, 0.90)
const BASLAMA_SURESI := 1.0
const ESIK := 0.6            # cubuk: yon sayilma esigi
const BIRAK := 0.35          # cubuk: yeniden yon icin birakma esigi
const GECIS_EN_AZ := 0.25    # sahne degistirmeden once en az bekleme (onay dugmesi oyuna sizmasin)
const GECIS_EN_COK := 1.5    # dugme hic birakilmazsa bu kadar sonra yine gecilir

const VIDEO := "res://arayuz/menu/menu_arkaplan_oyundaki_video.ogv"
const SABIT := "res://arayuz/menu/menu_arkaplan_sabit.png"
const AYARLAR_SAHNE := "res://sahneler/ayarlar_paneli.tscn"
const BUTONLAR := ["menu_buton_oyuna_basla", "menu_buton_ayarlar", "menu_buton_cikis"]
const BUTON_Y := 560.0
const BUTON_ARA := 132.0

# Oyun secimi. "grup" basliklari listede secilemez.
const OYUNLAR := [
	{"grup": "KLASIK MOD"},
	{"ad": "Hayat Koşusu", "yol": "res://sahneler/hayat_kosusu.tscn"},
	{"ad": "Ölüm Dansı", "yol": "res://sahneler/olum_dansi.tscn"},
	{"ad": "Düello", "yol": "res://sahneler/duello.tscn"},
	{"ad": "Vice City Tatili", "yol": "res://sahneler/vice_city_tatili.tscn"},
	{"grup": "HIKAYE"},
	{"ad": "Alev Diyarı", "yol": "res://sahneler/alev_diyari.tscn"},
	{"ad": "Gölge Mahzeni", "yol": "res://sahneler/golge_mahzeni.tscn"},
	{"ad": "Son Savaş", "yol": "res://sahneler/son_savas_sesli.tscn"},
]

static var acilis_ekrani := ""       # "taraf" / "oyun": sahne o ekranda acilir, sonra bosaltilir
static var son_oyun := ""            # menuden en son baslatilan oyunun sahne yolu
static var donus_sahnesi := ""       # doluysa taraf secimi bitince bu sahne acilir, sonra bosaltilir

var ekran := "ana"
var ana_sec := 0
var oyun_sec := 1                # OYUNLAR dizini (grup olmayan)
var uyari := ""                  # oyun seciminde kisa hata yazisi

# Ana menu butonlari (sheet animasyonu)
var _b_durum := ["parilti_giris", "normal", "normal"]
var _b_t := [0.0, 0.0, 0.0]
var _ana_kilit := false          # basilma animasyonu surerken girdi alinmaz

# Taraf secimi
var kollar: Array = []           # bagli cihaz numaralari
var konum := {}                  # cihaz -> yuva (0..3) ya da -1 (ortada)
var hazir := {}                  # cihaz -> bool
var _baslayabilir := false       # takima giren butun kollar hazir (Options ile baslatilabilir)
var sayac := 0.0                 # herkes hazir olali gecen sure

var _ayar: Control = null        # ayarlar paneli (ayri sahne)
var _gecis := ""                 # acilacak sahne (onay dugmesi birakilinca)
var _gecis_t := 0.0
var _sahte := false
var _sahte_tip := {}             # sahte cihaz -> "ps" / "xbox"
var _ekran_kipi := false
var _cubuk := {}                 # cihaz -> son cubuk yonu (Vector2i)
var _t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_arka_plan_kur()
	if ResourceLoader.exists(AYARLAR_SAHNE):
		var s = load(AYARLAR_SAHNE)
		if s is PackedScene:
			_ayar = s.instantiate()
			_ayar.set("deneysel_acik", true)
			add_child(_ayar)
	Input.joy_connection_changed.connect(_kol_degisti)
	var argv := OS.get_cmdline_user_args()
	_sahte = argv.has("--sahte")
	if _sahte:
		_sahte_tip = {0: "ps", 1: "xbox", 2: "ps", 3: "xbox"}
	_kollari_yenile()
	var ilk := acilis_ekrani
	acilis_ekrani = ""
	if ilk == "taraf":
		_taraf_ac()
	elif ilk == "oyun":
		ekran = "oyun"
	var yol := _arg(argv, "--ekran")
	if yol != "":
		_ekran_kipi = true
		_ekran_hazirla(_arg(argv, "--ekran_adi"), _arg(argv, "--oyun_no"))
		_ekran_al(yol)

# Arka plan: sabit PNG + ustunde dongulu video (video yuklenemezse PNG kalir). Ikisi de bu Control'un
# cizdiklerinin ARKASINDA (show_behind_parent).
func _arka_plan_kur() -> void:
	if ResourceLoader.exists(SABIT):
		var d = load(SABIT)
		if d is Texture2D:
			var r := TextureRect.new()
			r.texture = d
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_SCALE
			r.size = Vector2(EN, BOY)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.show_behind_parent = true
			add_child(r)
	if ResourceLoader.exists(VIDEO):
		var a = load(VIDEO)
		if a is VideoStream:
			var v := VideoStreamPlayer.new()
			v.stream = a
			v.loop = true
			v.expand = true
			v.volume_db = -80.0
			v.size = Vector2(EN, BOY)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.show_behind_parent = true
			add_child(v)
			v.play()

func _arg(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return argv[i + 1]
	return ""

func _ekran_hazirla(ad: String, oyun_no: String) -> void:
	match ad:
		"taraf":
			ekran = "taraf"
			if _sahte:
				konum = {0: 0, 1: 3, 2: -1, 3: 1}
				hazir = {0: true, 1: false, 2: false, 3: true}
		"oyun":
			ekran = "oyun"
			if _sahte:
				KolAyari.ata([0, 3, -1, 1])
		"ayar_ses", "ayar_goruntu", "ayar_kontrol_ps", "ayar_kontrol_xbox":
			ekran = "ana"
			_b_durum = ["normal", "parilti_dongu", "normal"]
			ana_sec = 1
			if _ayar != null:
				_ayar.call("ac")
				_ayar.set("sekme", 0 if ad == "ayar_ses" else (1 if ad == "ayar_goruntu" else 2))
				_ayar.set("kol_tipi", 1 if ad == "ayar_kontrol_xbox" else 0)
				if oyun_no != "":
					_ayar.set("oyun", int(oyun_no))
		_:
			ekran = "ana"
			_b_durum = ["parilti_dongu", "normal", "normal"]

func _ekran_al(yol: String) -> void:
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var doku := get_viewport().get_texture()
	var img: Image = doku.get_image() if doku != null else null
	if img != null:
		img.save_png(yol)
	get_tree().quit()

func _ayar_acik() -> bool:
	return _ayar != null and _ayar.visible

# ---------------------------------------------------------------- kollar

func _kol_degisti(_cihaz: int, _bagli: bool) -> void:
	_kollari_yenile()
	queue_redraw()

func _kollari_yenile() -> void:
	if _sahte:
		kollar = [0, 1, 2, 3]
	else:
		kollar = Array(Input.get_connected_joypads())
		kollar.sort()
	for c in konum.keys():
		if not kollar.has(c):
			konum.erase(c)
			hazir.erase(c)
			_cubuk.erase(c)
	for c in kollar:
		if not konum.has(c):
			konum[c] = -1
			hazir[c] = false
	sayac = 0.0

func _tip(c: int) -> String:
	if _sahte_tip.has(c):
		return _sahte_tip[c]
	return KolAyari.cihaz_tipi(c)

func _tip_degistir(c: int) -> void:
	if _sahte_tip.has(c):
		_sahte_tip[c] = "xbox" if _sahte_tip[c] == "ps" else "ps"
	else:
		KolAyari.tip_degistir(c)

func _yuva_sahibi(y: int) -> int:
	for c in kollar:
		if int(konum.get(c, -1)) == y:
			return c
	return -1

# ---------------------------------------------------------------- girdi

func _onay_basili() -> bool:
	if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER):
		return true
	for c in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(c, JOY_BUTTON_A):
			return true
	return false

func _sahneye_gec(yol: String) -> void:
	_gecis = yol
	_gecis_t = 0.0

func _process(dt: float) -> void:
	_t += dt
	# Sahne gecisi: onay dugmesi birakilana kadar bekle (basis oyuna sizmasin).
	if _gecis != "":
		_gecis_t += dt
		if (_gecis_t >= GECIS_EN_AZ and not _onay_basili()) or _gecis_t >= GECIS_EN_COK:
			var yol := _gecis
			_gecis = ""
			set_process(false)
			get_tree().change_scene_to_file(yol)
		return
	_butonlari_ilerlet(dt)
	if not _ekran_kipi and not _sahte:
		var engel := _ayar_acik()
		for c in Input.get_connected_joypads():
			var v := Vector2(Input.get_joy_axis(c, JOY_AXIS_LEFT_X), Input.get_joy_axis(c, JOY_AXIS_LEFT_Y))
			var eski: Vector2i = _cubuk.get(c, Vector2i.ZERO)
			var yeni := eski
			if absf(v.x) < BIRAK:
				yeni.x = 0
			if absf(v.y) < BIRAK:
				yeni.y = 0
			if absf(v.x) > ESIK and absf(v.x) >= absf(v.y):
				yeni.x = int(signf(v.x))
			if absf(v.y) > ESIK and absf(v.y) > absf(v.x):
				yeni.y = int(signf(v.y))
			_cubuk[c] = yeni
			if engel:
				continue
			if yeni.x != 0 and yeni.x != eski.x:
				_komut(c, "sag" if yeni.x > 0 else "sol")
			if yeni.y != 0 and yeni.y != eski.y:
				_komut(c, "asagi" if yeni.y > 0 else "yukari")
	if ekran == "taraf" and not _ekran_kipi and _gecis == "":
		var yuvada := 0
		var hepsi := true
		for c in kollar:
			if int(konum.get(c, -1)) >= 0:
				yuvada += 1
				if not bool(hazir.get(c, false)):
					hepsi = false
		# 13 Aralik (Emre karari): OTOMATIK BASLAMA YOK. Takima giren butun kollar hazirken Options / Menu ile baslatilir.
		_baslayabilir = yuvada > 0 and hepsi
	queue_redraw()

func _input(olay: InputEvent) -> void:
	if _ekran_kipi or _gecis != "" or _ayar_acik():
		return
	if olay is InputEventJoypadButton and olay.pressed:
		if _sahte:
			return
		var k := ""
		match olay.button_index:
			JOY_BUTTON_A: k = "onay"
			JOY_BUTTON_START: k = "basla"
			JOY_BUTTON_B: k = "geri"
			JOY_BUTTON_Y: k = "ust"
			JOY_BUTTON_DPAD_LEFT: k = "sol"
			JOY_BUTTON_DPAD_RIGHT: k = "sag"
			JOY_BUTTON_DPAD_UP: k = "yukari"
			JOY_BUTTON_DPAD_DOWN: k = "asagi"
		if k != "":
			_komut(olay.device, k)
	elif olay is InputEventKey and olay.pressed and not olay.echo:
		var k := ""
		match olay.keycode:
			KEY_LEFT: k = "sol"
			KEY_RIGHT: k = "sag"
			KEY_UP: k = "yukari"
			KEY_DOWN: k = "asagi"
			KEY_ENTER, KEY_KP_ENTER: k = "onay"
			KEY_ESCAPE: k = "geri"
			KEY_SPACE: k = "basla"
			KEY_Y: k = "ust"
		if k != "":
			_komut(-1, k)

# c: cihaz numarasi; -1 = klavye
func _komut(c: int, k: String) -> void:
	if _gecis != "" or _ayar_acik():
		return
	uyari = ""
	match ekran:
		"ana":
			if _ana_kilit:
				return
			match k:
				"yukari": _ana_sec_degis(posmod(ana_sec - 1, BUTONLAR.size()))
				"asagi": _ana_sec_degis(posmod(ana_sec + 1, BUTONLAR.size()))
				"onay":
					_b_durum[ana_sec] = "basilma"
					_b_t[ana_sec] = 0.0
					_ana_kilit = true
		"taraf":
			_taraf_komut(c, k)
		"oyun":
			match k:
				"yukari": _oyun_kaydir(-1)
				"asagi": _oyun_kaydir(1)
				"geri": _taraf_ac()
				"onay": _oyun_baslat()
	queue_redraw()

# ---------------------------------------------------------------- ana menu butonlari

func _ana_sec_degis(yeni: int) -> void:
	if yeni == ana_sec:
		return
	_b_durum[ana_sec] = "parilti_cikis"
	_b_t[ana_sec] = 0.0
	ana_sec = yeni
	_b_durum[ana_sec] = "parilti_giris"
	_b_t[ana_sec] = 0.0

func _butonlari_ilerlet(dt: float) -> void:
	for i in BUTONLAR.size():
		var d: String = _b_durum[i]
		if d == "normal":
			continue
		_b_t[i] = float(_b_t[i]) + dt
		if d == "parilti_dongu" or float(_b_t[i]) < Sheet.sure(BUTONLAR[i], d):
			continue
		_b_t[i] = 0.0
		match d:
			"parilti_giris":
				_b_durum[i] = "parilti_dongu"
			"parilti_cikis":
				_b_durum[i] = "normal"
			"basilma":
				_b_durum[i] = "parilti_dongu"
				_ana_kilit = false
				_ana_eylem(i)

func _ana_eylem(i: int) -> void:
	match i:
		0: _taraf_ac()
		1:
			if _ayar != null:
				_ayar.call("ac")
		2: get_tree().quit()

# ---------------------------------------------------------------- taraf secimi

func _taraf_ac() -> void:
	ekran = "taraf"
	_kollari_yenile()
	for c in kollar:
		hazir[c] = false
	sayac = 0.0

func _taraf_komut(c: int, k: String) -> void:
	if k == "basla":
		if _baslayabilir:
			_taraf_bitir()
		return
	if c == -1:
		# Klavye: geri her zaman; kol yokken Enter = secim yapmadan devam; --sahte'de 1. sahte kolu surer.
		if k == "geri":
			ekran = "ana"
			return
		if _sahte:
			c = 0
		elif kollar.is_empty():
			if k == "onay":
				KolAyari.sifirla()
				_taraftan_cik()
			return
		else:
			return
	if not kollar.has(c):
		return
	var y := int(konum.get(c, -1))
	match k:
		"geri":
			# 13 Aralik (Emre): hazir olan kol geri tusuyla once HAZIR DEGIL olur; hazir degilse ana menuye doner
			if bool(hazir.get(c, false)):
				hazir[c] = false
				sayac = 0.0
			else:
				ekran = "ana"
		"ust":
			_tip_degistir(c)
		"onay":
			if y >= 0:
				hazir[c] = not bool(hazir.get(c, false))
				sayac = 0.0
		"sol":
			if y == -1:
				_takima_gir(c, 0)
			elif y >= 2:
				_tasi(c, -1)
		"sag":
			if y == -1:
				_takima_gir(c, 2)
			elif y <= 1:
				_tasi(c, -1)
		"yukari":
			if y >= 0 and y % 2 == 1 and _yuva_sahibi(y - 1) == -1:
				_tasi(c, y - 1)
		"asagi":
			if y >= 0 and y % 2 == 0 and _yuva_sahibi(y + 1) == -1:
				_tasi(c, y + 1)

# Takimin ilk bos yuvasina (once sovalye, sonra ruh); ikisi de doluysa gecemez.
func _takima_gir(c: int, ilk: int) -> void:
	for y in [ilk, ilk + 1]:
		if _yuva_sahibi(y) == -1:
			_tasi(c, y)
			return

func _tasi(c: int, y: int) -> void:
	konum[c] = y
	hazir[c] = false
	sayac = 0.0

func _taraf_bitir() -> void:
	var a := [-1, -1, -1, -1]
	for c in kollar:
		var y := int(konum.get(c, -1))
		if y >= 0:
			a[y] = c
	if not _sahte:
		KolAyari.ata(a)
	sayac = 0.0
	for c in kollar:
		hazir[c] = false
	_taraftan_cik()

# Taraf secimi bitti: oyundan gelindiyse (donus_sahnesi) o oyuna, degilse oyun listesine.
func _taraftan_cik() -> void:
	var donus := donus_sahnesi
	donus_sahnesi = ""
	if donus != "" and ResourceLoader.exists(donus):
		_sahneye_gec(donus)
	else:
		# 13 Aralik (Emre karari): Oyuna Basla, Emirhan'in akisini baslatir (jam sirasi). Oyun listesi (ekran "oyun") menuden acilmaz.
		Akis.jam_baslat()

func _oyun_kaydir(yon: int) -> void:
	var i := oyun_sec
	for n in OYUNLAR.size():
		i = posmod(i + yon, OYUNLAR.size())
		if OYUNLAR[i].has("yol"):
			oyun_sec = i
			return

func _oyun_baslat() -> void:
	var yol: String = OYUNLAR[oyun_sec]["yol"]
	if not ResourceLoader.exists(yol):
		uyari = "Sahne bulunamadı: " + yol
		return
	son_oyun = yol
	_sahneye_gec(yol)

# ---------------------------------------------------------------- cizim yardimcilari

# 13 Aralik (Emre: tek yazi tipi): govde yazilari da Grenze Gotisch; yalniz ok glifi (►) mono kalir.
func _yf(metin: String) -> Font:
	return Stil.mono() if metin in ["►", "◄"] else Stil.gotik_yazi()

func _en(metin: String, boy: int) -> float:
	return _yf(metin).get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _yaz(metin: String, yer: Vector2, boy: int, renk: Color) -> float:
	draw_string(_yf(metin), yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
	return _en(metin, boy)

func _yaz_orta(metin: String, x: float, y: float, boy: int, renk: Color) -> void:
	_yaz(metin, Vector2(roundf(x - _en(metin, boy) * 0.5), y), boy, renk)

func _gotik(metin: String, yer: Vector2, boy: int, renk: Color) -> void:
	draw_string(Stil.gotik_yazi(), yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

func _ikon(tip: String, ad: String, merkez: Vector2, boy: float) -> void:
	var doku := KolAyari.ikon_tip(tip, ad)
	var renk: Color = KolAyari.XBOX_RENK.get(ad, Color.WHITE) if tip == "xbox" else Color("#5aa9ff")
	if doku != null:
		draw_texture_rect(doku, Rect2(merkez - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)
	else:
		_yaz_orta(KolAyari.tus_yazisi_tip(tip, ad), merkez.x, merkez.y + 7.0, 20, renk)

# Altin cerceveli koyu kutu (ayarlar paneliyle ayni dil).
func _kutu(r: Rect2, renk: Color, zemin := PANEL_ZEMIN) -> void:
	draw_rect(r, zemin)
	draw_rect(r, renk, false, 2.0)
	draw_rect(r.grow(-6.0), Color(renk, renk.a * 0.35), false, 1.0)

func _baslik(metin: String) -> void:
	Stil.gotik_orta(self, metin, EN * 0.5, 100.0, ALTIN, 72)
	Stil.susleme(self, EN * 0.5, 136.0, Color(ALTIN, 0.6), 8, 16)

func _alt_ipucu(metin: String) -> void:
	_yaz_orta(metin, EN * 0.5, BOY - 40.0, 26, Stil.SOLUK.lerp(Stil.KEMIK, 0.6))

func _draw() -> void:
	if ekran != "ana":
		draw_rect(Rect2(0, 0, EN, BOY), Color(0.02, 0.015, 0.03, 0.72))
	match ekran:
		"ana": _ciz_ana()
		"taraf": _ciz_taraf()
		"oyun": _ciz_oyun()
	if _gecis != "":
		draw_rect(Rect2(0, 0, EN, BOY), Color(0, 0, 0, clampf(_gecis_t / GECIS_EN_AZ, 0.0, 1.0) * 0.85))

# ---------------------------------------------------------------- ANA

func _ciz_ana() -> void:
	draw_rect(Rect2(0, 0, EN, BOY), Color(0.02, 0.015, 0.03, 0.25))
	var ab := Sheet.boyut("oyun_adi")
	Sheet.ciz(self, "oyun_adi", Sheet.kare("oyun_adi", "nabiz", _t), Vector2(roundf((EN - ab.x) * 0.5), 330.0))
	var bb := Sheet.boyut(BUTONLAR[0])
	for i in BUTONLAR.size():
		var ad: String = BUTONLAR[i]
		var d: String = _b_durum[i]
		var k := Sheet.kare(ad, d, float(_b_t[i]), d == "parilti_dongu")
		Sheet.ciz(self, ad, k, Vector2(roundf((EN - bb.x) * 0.5), BUTON_Y + i * BUTON_ARA))
	var lb := Sheet.boyut("first_light_logo")
	Sheet.ciz(self, "first_light_logo", Sheet.kare("first_light_logo", "titreme", _t),
			Vector2(EN - lb.x - 36.0, BOY - lb.y - 24.0))
	IkonIpucu.ciz(self, 40.0, BOY - 36.0, [["sol_cubuk", "Gezin"], ["carpi", "Seç"]], IkonIpucu.menu_tipi(),
			false, 24, Color(Stil.KEMIK, 0.6))

# ---------------------------------------------------------------- TARAF

const SUTUN_Y := 230.0
const YUVA_BOY := 250.0
const YUVA_ARA := 30.0
const SUTUN_EN := 540.0
const KART := Vector2(470.0, 96.0)

func _sutun_x(i: int) -> float:      # 0 mavi, 1 orta, 2 kirmizi
	return 110.0 + i * (SUTUN_EN + 40.0)

func _yuva_kutu(y: int) -> Rect2:
	var sx := _sutun_x(0 if y < 2 else 2)
	return Rect2(sx, SUTUN_Y + (y % 2) * (YUVA_BOY + YUVA_ARA), SUTUN_EN, YUVA_BOY)

func _ciz_taraf() -> void:
	_baslik("Taraf Seçimi")
	Stil.gotik_orta(self, "MAVI TAKIM", _sutun_x(0) + SUTUN_EN * 0.5, SUTUN_Y - 22.0, MAVI, 40, 6)
	Stil.gotik_orta(self, "KIRMIZI TAKIM", _sutun_x(2) + SUTUN_EN * 0.5, SUTUN_Y - 22.0, KIRMIZI, 40, 6)
	Stil.gotik_orta(self, "Bağlı Kollar", _sutun_x(1) + SUTUN_EN * 0.5, SUTUN_Y - 22.0, ALTIN, 34, 6)
	for y in 4:
		var r := _yuva_kutu(y)
		var renk := MAVI if y < 2 else KIRMIZI
		var c := _yuva_sahibi(y)
		_kutu(r, renk if c != -1 else Color(renk, 0.55))
		_gotik("Şövalye" if y % 2 == 0 else "Ruh", r.position + Vector2(28.0, 52.0), 34, renk)
		if c == -1:
			_yaz_orta("Boş", r.get_center().x, r.get_center().y + 30.0, 28, Color(Stil.SOLUK, 0.9))
		else:
			_ciz_kart(c, Vector2(r.get_center().x - KART.x * 0.5, r.position.y + 96.0), y)
	# Orta sutun
	var orta := Rect2(_sutun_x(1), SUTUN_Y, SUTUN_EN, YUVA_BOY * 2.0 + YUVA_ARA)
	_kutu(orta, Color(ALTIN, 0.7))
	var bekleyen: Array = []
	for c in kollar:
		if int(konum.get(c, -1)) == -1:
			bekleyen.append(c)
	if kollar.is_empty():
		_yaz_orta("Kol bağlı değil", orta.get_center().x, orta.get_center().y - 10.0, 34, Stil.KEMIK)
		_yaz_orta("Klavye Enter: seçim yapmadan devam", orta.get_center().x, orta.get_center().y + 34.0,
				24, Stil.SOLUK.lerp(Stil.KEMIK, 0.5))
	elif bekleyen.is_empty():
		_yaz_orta("Bütün kollar bir takımda", orta.get_center().x, orta.get_center().y, 26, Stil.SOLUK)
	else:
		var adim := minf(KART.y + 22.0, (orta.size.y - 40.0) / bekleyen.size())
		for i in bekleyen.size():
			_ciz_kart(bekleyen[i], Vector2(orta.get_center().x - KART.x * 0.5,
					orta.position.y + 28.0 + i * adim), -1, minf(KART.y, adim - 6.0))
	# Durum ve ipuclari
	var yuvada := 0
	var hazir_sayi := 0
	for c in kollar:
		if int(konum.get(c, -1)) >= 0:
			yuvada += 1
			if bool(hazir.get(c, false)):
				hazir_sayi += 1
	var dy := 820.0
	if yuvada > 0 and hazir_sayi == yuvada:
		IkonIpucu.ciz(self, EN * 0.5, dy - 8.0, [["options", "Herkes hazır: başlatmak için bas"]], IkonIpucu.menu_tipi(), true, 32, YESIL)
	elif yuvada > 0:
		_yaz_orta("Hazır: %d / %d   (herkes hazır olunca Options / Menu ile başlatılır)" % [hazir_sayi, yuvada],
				EN * 0.5, dy, 30, Stil.KEMIK)
	elif not kollar.is_empty():
		_yaz_orta("Sol / sağ ile bir takıma geç", EN * 0.5, dy, 30, Stil.KEMIK)
	var ir := Stil.SOLUK.lerp(Stil.KEMIK, 0.7)
	_yaz_orta("Sol / sağ: takıma geç, geri dön      Yukarı / aşağı: rol değiştir (Şövalye / Ruh)",
			EN * 0.5, 900.0, 26, ir)
	IkonIpucu.ciz(self, EN * 0.5, 938.0, [["carpi", "Hazır"], ["ucgen", "PS / Xbox değiştir"], ["daire", "Hazırı geri al / Ana menü"]],
			IkonIpucu.menu_tipi(), true, 26, ir)
	_alt_ipucu("Herkes takımını seçip hazır olunca Options / Menu ile başlatılır")

# Kol karti: tip ikonu (alt dugme), "KOL N", tip etiketi, durum. y = yuva (-1 ortada).
func _ciz_kart(c: int, yer: Vector2, y: int, boy := 96.0) -> void:
	var tip := _tip(c)
	var h := bool(hazir.get(c, false))
	var kenar := Stil.KEMIK
	if y >= 0:
		kenar = YESIL if h else (MAVI if y < 2 else KIRMIZI)
	var r := Rect2(yer, Vector2(KART.x, boy))
	Stil.ince_kutu(self, r, kenar, Color(0.13, 0.135, 0.15, 0.97))
	var my := r.get_center().y
	var ib := minf(56.0, boy - 16.0)
	_ikon(tip, "carpi", Vector2(r.position.x + 48.0, my), ib)
	_yaz("Kol %d" % (c + 1), Vector2(r.position.x + 92.0, my + 12.0), 34, Stil.KEMIK)
	var etiket := "PS" if tip == "ps" else "Xbox"
	var er := Color("#5aa9ff") if tip == "ps" else Color("#6cc24a")
	_yaz(etiket, Vector2(r.position.x + 212.0, my + 10.0), 28, er)
	var sag := r.end.x - 18.0
	if y == -1:
		var m := "<  takım seç  >"
		_yaz(m, Vector2(sag - _en(m, 22), my + 7.0), 22, Stil.SOLUK.lerp(Stil.KEMIK, 0.4))
	elif h:
		_yaz("Hazır", Vector2(sag - _en("Hazır", 32), my + 11.0), 32, YESIL)
	else:
		var m := "hazır değil"
		_yaz(m, Vector2(sag - _en(m, 24), my + 8.0), 24, Stil.SOLUK.lerp(Stil.KEMIK, 0.4))

# ---------------------------------------------------------------- OYUN SECIMI

func _ciz_oyun() -> void:
	_baslik("Oyun Seçimi")
	var kutu := Rect2(EN * 0.5 - 400.0, 190.0, 800.0, 600.0)
	_kutu(kutu, ALTIN)
	var y := kutu.position.y + 62.0
	for i in OYUNLAR.size():
		var o: Dictionary = OYUNLAR[i]
		if o.has("grup"):
			if i > 0:
				y += 14.0
			_yaz(Stil.gotik(o["grup"]), Vector2(kutu.position.x + 50.0, y), 28, ALTIN)
			draw_line(Vector2(kutu.position.x + 50.0 + _en(Stil.gotik(o["grup"]), 28) + 16.0, y - 8.0),
					Vector2(kutu.end.x - 50.0, y - 8.0), Color(ALTIN, 0.4), 2.0)
			y += 58.0
			continue
		var secili := i == oyun_sec
		if secili:
			draw_rect(Rect2(kutu.position.x + 40.0, y - 40.0, kutu.size.x - 80.0, 56.0), Color(ALTIN, 0.16))
			draw_rect(Rect2(kutu.position.x + 40.0, y - 40.0, kutu.size.x - 80.0, 56.0), Color(ALTIN, 0.7), false, 1.0)
			_yaz("►", Vector2(kutu.position.x + 60.0, y - 2.0), 30, ALTIN)
		_gotik(o["ad"], Vector2(kutu.position.x + 110.0, y), 40,
				Color.WHITE if secili else Stil.SOLUK.lerp(Stil.KEMIK, 0.5))
		y += 62.0
	# Kol atamasi ozeti
	var oy := 850.0
	if KolAyari.secim_yapildi or _sahte:
		for yv in 4:
			var c := int(KolAyari.atama[yv])
			var renk := MAVI if yv < 2 else KIRMIZI
			var x := 130.0 + yv * 420.0
			var r := Rect2(x, oy - 34.0, 400.0, 84.0)
			Stil.ince_kutu(self, r, Color(renk, 0.8), PANEL_ZEMIN)
			_yaz(Stil.gotik(KolAyari.YUVA_ADI[yv]).replace("Sovalye", "Şövalye"), Vector2(x + 16.0, oy - 4.0), 24, renk)
			if c < 0:
				_yaz("Kol yok", Vector2(x + 16.0, oy + 32.0), 26, Stil.SOLUK)
			else:
				_yaz("Kol %d  %s" % [c + 1, "PS" if _tip(c) == "ps" else "Xbox"], Vector2(x + 16.0, oy + 32.0), 26, Stil.KEMIK)
	else:
		_yaz_orta("Taraf seçimi yapılmadı: yuva N = kol N (varsayılan)", EN * 0.5, oy + 10.0, 26, Stil.SOLUK.lerp(Stil.KEMIK, 0.6))
	if uyari != "":
		_yaz_orta(uyari, EN * 0.5, 815.0, 26, KIRMIZI)
	IkonIpucu.ciz(self, EN * 0.5, BOY - 40.0, [["", "Yukarı / aşağı: seç"], ["carpi", "Başla"], ["daire", "Taraf seçimine dön"]],
			IkonIpucu.menu_tipi(), true, 26, Stil.SOLUK.lerp(Stil.KEMIK, 0.6))
