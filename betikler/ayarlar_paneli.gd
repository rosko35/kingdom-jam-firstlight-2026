extends Control

# Ayarlar paneli (13 Aralik, Emre istegi; yer tutucu yerlesim, sheet'ler takimin). Ana menu ve duraklatma
# menusu ayni sahneyi kullanir (oyunun USTUNDE acilir; process_mode = ALWAYS).
# SOZLESME: signal kapandi; func ac() -> gorunur yapar ve girdiyi almaya baslar; kapaninca gizlenir ve
# `kapandi` yayar. Acikken girdiyi kendisi okur (herhangi bir kol: sol cubuk / D-pad, alt dugme onay,
# sag dugme geri, L1 / R1 sekme; klavye oklar + Enter + Esc + Q / E). Kapaliyken hicbir girdi okumaz.
# Sekmeler: SES (Ayarlar.genel_ses / muzik_ses / efekt_ses), GORUNTU (Ayarlar.tam_ekran),
# KONTROLLER (PlayStation / Xbox ikonlariyla oyun oyun tus tablosu, yalniz gosterim; Ayarlar.titresim).
# Sahne tek basina calistirilirsa (ana sahne olarak) kendiliginden acilir (deneme icin).

signal kapandi

const Stil = preload("res://betikler/arayuz_stil.gd")
const Sheet = preload("res://betikler/menu_sheet.gd")
const IkonIpucu = preload("res://betikler/ikon_ipucu.gd")

const EN := 1920.0
const BOY := 1080.0
const PANEL := Rect2(260.0, 90.0, 1400.0, 900.0)
const ZEMIN := Color(0.105, 0.108, 0.12, 1.0)
const ALTIN := Color("#e8c46e")
const KEMIK := Color("#e6dcc6")
const SOLUK := Color("#8a8076")
const PS_RENK := {"carpi": Color("#5aa9ff"), "kare": Color("#ff7ac8"), "daire": Color("#ff5a5a"),
	"ucgen": Color("#5ee08a")}
const SEKMELER := ["sekme_ses", "sekme_goruntu", "sekme_kontroller"]
const SATIR_SAYISI := [4, 2, 4]          # sekme basina odaklanabilir satir (sonuncusu Geri)
const ADIM := 0.05
const ESIK := 0.6
const BIRAK := 0.35

# Kontrol tablolari: CLAUDE.md 2.8, G8, V6, H9, D7, S11, DU5. Yalniz gosterim; tus atamasi degismez.
# Satir: [tuslar, sovalye, ruh]. Tus adi KolAyari ikon adi; "+" ve "yazi:..." duz yazi olarak cizilir.
const KONTROLLER := [
	{"ad": "Hayat Koşusu", "s": "Şövalye (hayalet, tuzakçı)", "r": "Ruh (kadın, koşucu)", "satirlar": [
		[["sol_cubuk"], "Uçuş (iç kenardan öbür yarıya geçer)", "Koşu"],
		[["carpi"], "En yakın düğmeye bas (rakip köprü, 3 m)", "Zıplama"],
		[["kare"], "Rakip köprüde: ruh hamlesi. Eşinin köprüsünde: yardım (yakala / kilitle)",
			"Atılma (yerde kenarda durur)"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Ölüm Dansı", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["carpi", "kare", "daire"], "Notaya bas (1. aşamadan)", "Notaya bas"],
		[["ucgen"], "Notaya bas (2. aşamadan)", "Notaya bas"],
		[["yazi:İki komşu tuş"], "Kombo (3. aşama)", "Kombo"],
		[["yazi:Basılı tutma"], "Tutma notası", "Tutma notası"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Düello", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["sol_cubuk"], "Koşu", "Uçuş"],
		[["kare"], "Kombo (3 vuruş); basılı tut: ağır vuruş; havada dalış; dash sonrası dash vuruşu",
			"Alev topu"],
		[["carpi"], "Zıplama", "Işınlanma"],
		[["daire"], "Dash", "Heal (kendine)"],
		[["ucgen"], "Tekme; 2 vuruştan sonra havaya kaldıran tekme", "Heal (eşine, 8 m)"],
		[["l2"], "Bond Ulti (bar dolunca)", "Bond Ulti (bar dolunca)"],
		[["r1"], "Blok / parry", "-"],
		[["l1"], "Kılıç dalgası", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Vice City Tatili", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["sol_cubuk"], "Yürü", "Uç (altına dokununca alır)"],
		[["carpi"], "Tezgâh önünde: satın al. Hediye eldeyken eşinin yanında: ver", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Alev Diyarı", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["sol_cubuk"], "Koşu", "Uçuş"],
		[["carpi"], "Sıçrama", "Söndürme / odunu kurtarma"],
		[["kare"], "Atılma", "Ruh rüzgârı"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Gölge Mahzeni", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["sol_cubuk"], "Koşu", "Uçuş"],
		[["carpi"], "Kılıç (ışıktaki kendi mührü)", "Sahte kıvılcım (rakip odada)"],
		[["kare"], "Kalkan darbesi", "-"],
		[["r2"], "-", "Işığı büyüt (basılı)"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Son Savaş", "s": "Şövalye", "r": "Ruh", "satirlar": [
		[["sol_cubuk"], "İksir: - (sunak başında). Düello: koşu", "Uçuş"],
		[["carpi"], "İksir: mühürle (ritim). Düello: kılıç (kısa: hafif; basılı tut: yüklü ağır vuruş)",
			"İksir: ot al / kendi sunağına bırak. Düello: arena nesnesini tetikle"],
		[["kare"], "Düello: parry", "Düello: seçili iksiri kullan"],
		[["r2"], "Düello: atılma", "Düello: iksir seç"],
		[["kare", "+", "carpi"], "Düello: bağ hamlesi (gösterge dolu, ruh 3 m içinde)", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
]

var sekme := 0               # 0 ses, 1 goruntu, 2 kontroller
var odak := 0                # sekme icindeki satir
var kol_tipi := 0            # kontroller: 0 PlayStation, 1 Xbox
var oyun := 0                # kontroller: KONTROLLER dizini

# Deneysel bolumler (13 Aralik, Emre karari): yapim asamasindaki uc oyun; yalniz ana menuden acilan panelde
# (kol_menusu `deneysel_acik = true` yapar), Goruntu sekmesinin altinda. Duraklatmadan acilan panelde yok.
const DENEYSEL := [["alev_diyari", "Alev Diyarı"], ["golge_mahzeni", "Gölge Mahzeni"], ["son_savas", "Son Savaş"]]
var deneysel_acik := false
var deneysel := 0

var _acik := false
var _ac_kare := -1
var _sekme_t := 10.0         # sekme secileli gecen sure (parilti icin)
var _odak_t := 10.0
var _cubuk := {}
var _hazirla := true         # ilk karede cubuk durumunu komut uretmeden oku

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false
	_tek_basina.call_deferred()

func _tek_basina() -> void:
	if get_tree().current_scene == self and not _acik:
		ac()

func ac() -> void:
	Ayarlar.ekran_oku()
	odak = 0
	_sekme_t = 0.0
	_odak_t = 0.0
	_hazirla = true
	_ac_kare = Engine.get_process_frames()
	_acik = true
	visible = true
	queue_redraw()

func acik_mi() -> bool:
	return _acik

func kapat() -> void:
	if not _acik:
		return
	_acik = false
	visible = false
	kapandi.emit()

# ---------------------------------------------------------------- girdi

func _process(dt: float) -> void:
	if not _acik:
		return
	_sekme_t += dt
	_odak_t += dt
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
		if _hazirla or not _acik:
			continue
		if yeni.x != 0 and yeni.x != eski.x:
			_komut("sag" if yeni.x > 0 else "sol")
		if yeni.y != 0 and yeni.y != eski.y:
			_komut("asagi" if yeni.y > 0 else "yukari")
	_hazirla = false
	queue_redraw()

func _input(olay: InputEvent) -> void:
	if not _acik:
		return
	var k := ""
	if olay is InputEventJoypadButton:
		if olay.pressed:
			match olay.button_index:
				JOY_BUTTON_A: k = "onay"
				JOY_BUTTON_B: k = "geri"
				JOY_BUTTON_DPAD_LEFT: k = "sol"
				JOY_BUTTON_DPAD_RIGHT: k = "sag"
				JOY_BUTTON_DPAD_UP: k = "yukari"
				JOY_BUTTON_DPAD_DOWN: k = "asagi"
				JOY_BUTTON_LEFT_SHOULDER: k = "l1"
				JOY_BUTTON_RIGHT_SHOULDER: k = "r1"
	elif olay is InputEventKey:
		if olay.pressed and not olay.echo:
			match olay.keycode:
				KEY_LEFT: k = "sol"
				KEY_RIGHT: k = "sag"
				KEY_UP: k = "yukari"
				KEY_DOWN: k = "asagi"
				KEY_ENTER, KEY_KP_ENTER: k = "onay"
				KEY_ESCAPE: k = "geri"
				KEY_Q: k = "l1"
				KEY_E: k = "r1"
	else:
		return
	# Acikken kol dugmesi / klavye olaylari alttaki menuye ya da oyuna gecmesin.
	get_viewport().set_input_as_handled()
	if k == "" or Engine.get_process_frames() == _ac_kare:
		return
	_komut(k)

func _sekme_sec(yeni: int) -> void:
	sekme = posmod(yeni, SEKMELER.size())
	odak = 0
	_sekme_t = 0.0
	_odak_t = 0.0

func _komut(k: String) -> void:
	var son := int(SATIR_SAYISI[sekme]) - 1
	if sekme == 1 and deneysel_acik:
		son += 1
	match k:
		"geri":
			kapat()
			return
		"l1": _sekme_sec(sekme - 1)
		"r1": _sekme_sec(sekme + 1)
		"yukari":
			odak = posmod(odak - 1, son + 1)
			_odak_t = 0.0
		"asagi":
			odak = posmod(odak + 1, son + 1)
			_odak_t = 0.0
		"sol", "sag", "onay":
			if odak == son:
				if k == "onay":
					kapat()
					return
			else:
				_ayarla(k)
	queue_redraw()

func _ayarla(k: String) -> void:
	var yon := 0
	if k == "sol":
		yon = -1
	elif k == "sag":
		yon = 1
	match sekme:
		0:
			if yon == 0:
				return
			match odak:
				0: Ayarlar.genel_ses = _adim(Ayarlar.genel_ses, yon)
				1: Ayarlar.muzik_ses = _adim(Ayarlar.muzik_ses, yon)
				2: Ayarlar.efekt_ses = _adim(Ayarlar.efekt_ses, yon)
			Ayarlar.uygula_ses()
		1:
			if odak == 1:
				if yon != 0:
					deneysel = posmod(deneysel + yon, DENEYSEL.size())
				else:
					var akis := get_tree().root.get_node_or_null("Akis")
					if akis != null:
						kapat()
						akis.call("tek_oyun", DENEYSEL[deneysel][0])
				return
			Ayarlar.tam_ekran = not Ayarlar.tam_ekran
			Ayarlar.uygula_ekran()
		2:
			match odak:
				0:
					kol_tipi = (1 - kol_tipi) if yon == 0 else (0 if yon < 0 else 1)
				1:
					Ayarlar.titresim = not Ayarlar.titresim
				2:
					oyun = posmod(oyun + (1 if yon == 0 else yon), KONTROLLER.size())

func _adim(v: float, yon: int) -> float:
	return clampf(roundf((v + yon * ADIM) / ADIM) * ADIM, 0.0, 1.0)

# ---------------------------------------------------------------- cizim

# 13 Aralik (Emre: tek yazi tipi): govde yazilari da Grenze Gotisch; yalniz ok glifleri (► ◄) mono kalir.
func _yf(metin: String) -> Font:
	return Stil.mono() if metin in ["►", "◄"] else Stil.gotik_yazi()

func _mono_en(metin: String, boy: int) -> float:
	return _yf(metin).get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _mono(metin: String, yer: Vector2, boy: int, renk: Color) -> void:
	draw_string(_yf(metin), yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

func _gotik(metin: String, yer: Vector2, boy: int, renk: Color) -> void:
	draw_string(Stil.gotik_yazi(), yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

func _gotik_en(metin: String, boy: int) -> float:
	return Stil.gotik_yazi().get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _gotik_orta(metin: String, x: float, y: float, boy: int, renk: Color) -> void:
	_gotik(metin, Vector2(roundf(x - _gotik_en(metin, boy) * 0.5), y), boy, renk)

func _odak_cerceve(r: Rect2) -> void:
	var a := 0.65 + 0.35 * sin(_odak_t * 6.0)
	draw_rect(r.grow(7.0), Color(ALTIN, a), false, 2.0)
	_mono("►", Vector2(r.position.x - 44.0, r.get_center().y + 9.0), 24, ALTIN)

func _tus_renk(tip: String, ad: String) -> Color:
	if tip == "xbox":
		return KolAyari.XBOX_RENK.get(ad, Color.WHITE)
	return PS_RENK.get(ad, Color.WHITE)

func _ikon(tip: String, ad: String, merkez: Vector2, boy: float) -> void:
	var d := KolAyari.ikon_tip(tip, ad)
	var renk := _tus_renk(tip, ad)
	if d != null:
		draw_texture_rect(d, Rect2(merkez - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)
	else:
		var m := KolAyari.tus_yazisi_tip(tip, ad)
		_mono(m, Vector2(merkez.x - _mono_en(m, 16) * 0.5, merkez.y + 6.0), 16, renk)

func _draw() -> void:
	if not _acik:
		return
	draw_rect(Rect2(0, 0, EN, BOY), Color(0, 0, 0, 0.55))
	var p := PANEL
	draw_rect(p, ZEMIN)
	draw_rect(p, ALTIN, false, 3.0)
	draw_rect(p.grow(-8.0), Color(ALTIN, 0.35), false, 1.0)
	var ox := p.get_center().x
	_gotik_orta("Ayarlar", ox, p.position.y + 64.0, 58, ALTIN)
	# Sekmeler (sheet): secili sekme once parilti_giris oynar, sonra "secili" karesinde kalir.
	var sb := Sheet.boyut("sekme_ses")
	var ara := 24.0
	var sx := ox - (sb.x * 3.0 + ara * 2.0) * 0.5
	var sy := p.position.y + 84.0
	for i in SEKMELER.size():
		var ad: String = SEKMELER[i]
		var k := 0
		if i == sekme:
			k = 1
			if _sekme_t < Sheet.sure(ad, "parilti_giris"):
				k = Sheet.kare(ad, "parilti_giris", _sekme_t, false)
		Sheet.ciz(self, ad, k, Vector2(sx + i * (sb.x + ara), sy))
	var mt := IkonIpucu.menu_tipi()
	var sol_ip := [["l1", "Q"]]
	IkonIpucu.ciz(self, sx - 28.0 - IkonIpucu.genislik(sol_ip, 22), sy + 50.0, sol_ip, mt, false, 22, SOLUK)
	IkonIpucu.ciz(self, sx + sb.x * 3.0 + ara * 2.0 + 28.0, sy + 50.0, [["r1", "E"]], mt, false, 22, SOLUK)
	draw_line(Vector2(p.position.x + 40.0, sy + 100.0), Vector2(p.end.x - 40.0, sy + 100.0), Color(ALTIN, 0.45), 2.0)
	match sekme:
		0: _ciz_ses(p)
		1: _ciz_goruntu(p)
		2: _ciz_kontroller(p)
	# Geri butonu
	var gb := Sheet.boyut("buton_geri")
	var gy := Vector2(roundf(ox - gb.x * 0.5), p.end.y - gb.y - 14.0)
	var gk := 0
	if odak == int(SATIR_SAYISI[sekme]) - 1 + (1 if sekme == 1 and deneysel_acik else 0):
		gk = Sheet.kare("buton_geri", "parilti_giris", _odak_t, false)
	Sheet.ciz(self, "buton_geri", gk, gy)
	IkonIpucu.ciz(self, p.position.x + 30.0, p.end.y - 26.0, [["daire", "Geri (Esc)"]], mt, false, 20, SOLUK, 36.0)

func _ciz_ses(p: Rect2) -> void:
	var adlar := ["Genel Ses", "Müzik", "Efekt Sesleri"]
	var degerler := [Ayarlar.genel_ses, Ayarlar.muzik_ses, Ayarlar.efekt_ses]
	var kb := Sheet.boyut("kaydirici_ses")
	for i in 3:
		var y := p.position.y + 290.0 + i * 120.0
		var secili := odak == i
		_gotik(adlar[i], Vector2(p.position.x + 230.0, y + 12.0), 38, KEMIK if secili else SOLUK.lerp(KEMIK, 0.5))
		var v: float = degerler[i]
		var k := 1 + clampi(int(round(v * 20.0)), 0, 20)
		var yer := Vector2(p.position.x + 560.0, y - kb.y * 0.5)
		Sheet.ciz(self, "kaydirici_ses", k, yer, Color.WHITE if secili else Color(1, 1, 1, 0.75))
		_mono("%d%%" % int(round(v * 100.0)), Vector2(yer.x + kb.x + 30.0, y + 9.0), 26, ALTIN)
		if secili:
			_odak_cerceve(Rect2(yer, kb))
	_mono("Yukarı / aşağı: satır      Sol / sağ: %5 adım", Vector2(p.position.x + 230.0, p.position.y + 660.0), 22, SOLUK)

func _ciz_goruntu(p: Rect2) -> void:
	var y := p.position.y + 330.0
	var secili := odak == 0
	_gotik("Ekran", Vector2(p.position.x + 330.0, y + 12.0), 38, KEMIK if secili else SOLUK.lerp(KEMIK, 0.5))
	var b := Sheet.boyut("secici_ekran")
	var yer := Vector2(p.position.x + 620.0, y - b.y * 0.5)
	Sheet.ciz(self, "secici_ekran", 0 if Ayarlar.tam_ekran else 1, yer)
	if secili:
		_odak_cerceve(Rect2(yer, b))
	IkonIpucu.ciz(self, p.position.x + 330.0, y + 90.0, [["", "Sol / sağ ya da"], ["carpi", "Tam Ekran / Pencere"]],
			IkonIpucu.menu_tipi(), false, 22, SOLUK)
	if deneysel_acik:
		var dy := y + 230.0
		var ds := odak == 1
		_gotik("Deneysel", Vector2(p.position.x + 330.0, dy + 10.0), 30, KEMIK if ds else SOLUK)
		var dr := Rect2(p.position.x + 620.0, dy - 26.0, 420.0, 52.0)
		draw_rect(dr, Color(0, 0, 0, 0.35))
		draw_rect(dr, Color(ALTIN, 0.5 if ds else 0.2), false, 1.0)
		_gotik_orta(str(DENEYSEL[deneysel][1]), dr.get_center().x, dy + 10.0, 28, KEMIK if ds else SOLUK)
		_mono("<", Vector2(dr.position.x + 14.0, dy + 6.0), 20, SOLUK)
		_mono(">", Vector2(dr.end.x - 26.0, dy + 6.0), 20, SOLUK)
		if ds:
			_odak_cerceve(dr)
		IkonIpucu.ciz(self, p.position.x + 330.0, dy + 62.0,
				[["", "Yapım aşamasında (beta): eksik ve dengesiz olabilir.   Sol / sağ: seç"], ["carpi", "Aç"]],
				IkonIpucu.menu_tipi(), false, 20, SOLUK, 36.0)

func _ciz_kontroller(p: Rect2) -> void:
	var tip := "ps" if kol_tipi == 0 else "xbox"
	var x0 := p.position.x + 50.0
	var x1 := p.end.x - 50.0
	# 1. satir: kol tipi alt sekmeleri (solda), titresim secicisi (sagda)
	var y1 := p.position.y + 200.0
	var adlar := ["PlayStation", "Xbox"]
	for i in 2:
		var r := Rect2(x0 + 50.0 + i * 250.0, y1, 236.0, 52.0)
		var sec := i == kol_tipi
		draw_rect(r, Color(ALTIN, 0.2) if sec else Color(0.14, 0.145, 0.16))
		draw_rect(r, ALTIN if sec else Color(ALTIN, 0.4), false, 2.0)
		_gotik_orta(adlar[i], r.get_center().x, r.get_center().y + 10.0, 28, Color.WHITE if sec else SOLUK)
	if odak == 0:
		_odak_cerceve(Rect2(x0 + 50.0, y1, 486.0, 52.0))
	var tb := Sheet.boyut("secici_titresim")
	var tyer := Vector2(x1 - tb.x - 10.0, y1 + 1.0)
	_gotik("Titreşim", Vector2(tyer.x - 170.0, y1 + 37.0), 30, KEMIK if odak == 1 else SOLUK.lerp(KEMIK, 0.5))
	Sheet.ciz(self, "secici_titresim", 0 if Ayarlar.titresim else 1, tyer)
	if odak == 1:
		draw_rect(Rect2(tyer, tb).grow(7.0), Color(ALTIN, 0.65 + 0.35 * sin(_odak_t * 6.0)), false, 2.0)
	# 2. satir: oyun secici
	var y2 := p.position.y + 270.0
	var k: Dictionary = KONTROLLER[oyun]
	var sr := Rect2(p.get_center().x - 280.0, y2, 560.0, 50.0)
	draw_rect(sr, Color(0.14, 0.145, 0.16))
	draw_rect(sr, Color(ALTIN, 0.9 if odak == 2 else 0.4), false, 2.0)
	_mono("◄", Vector2(sr.position.x + 16.0, sr.get_center().y + 8.0), 22, ALTIN if odak == 2 else SOLUK)
	_mono("►", Vector2(sr.end.x - 34.0, sr.get_center().y + 8.0), 22, ALTIN if odak == 2 else SOLUK)
	_gotik_orta(k["ad"], sr.get_center().x, sr.get_center().y + 11.0, 32, KEMIK)
	_mono("%d / %d" % [oyun + 1, KONTROLLER.size()], Vector2(sr.end.x + 20.0, sr.get_center().y + 7.0), 18, SOLUK)
	if odak == 2:
		_odak_cerceve(sr)
	# Tablo
	var tus_en := 210.0
	var hucre_en := (x1 - x0 - tus_en) * 0.5
	var xs := x0 + tus_en
	var xr := xs + hucre_en
	var by := p.position.y + 356.0
	_mono("Tuş", Vector2(x0 + 10.0, by), 26, ALTIN)
	_mono(k["s"], Vector2(xs, by), 26, ALTIN)
	_mono(k["r"], Vector2(xr, by), 26, ALTIN)
	draw_line(Vector2(x0, by + 12.0), Vector2(x1, by + 12.0), Color(ALTIN, 0.5), 2.0)
	var satirlar: Array = k["satirlar"]
	var ust := by + 16.0
	var alt := p.end.y - 106.0
	var sb := minf(72.0, (alt - ust) / satirlar.size())
	var f := Stil.gotik_yazi()
	var ib := minf(44.0, sb - 6.0)
	for i in satirlar.size():
		var s: Array = satirlar[i]
		var sy := ust + i * sb
		if i % 2 == 1:
			draw_rect(Rect2(x0, sy, x1 - x0, sb), Color(1, 1, 1, 0.04))
		var my := sy + sb * 0.5
		var x := x0 + 30.0
		for ad in s[0]:
			var a: String = ad
			if a.begins_with("yazi:"):
				_mono(a.substr(5), Vector2(x0 + 10.0, my + 7.0), 21, KEMIK)
			elif a == "+":
				_mono("+", Vector2(x - 6.0, my + 8.0), 22, KEMIK)
				x += 34.0
			else:
				_ikon(tip, a, Vector2(x, my), ib)
				x += ib + 6.0
		if s[0].size() == 1 and not String(s[0][0]).begins_with("yazi:"):
			_mono(KolAyari.tus_yazisi_tip(tip, s[0][0]), Vector2(x0 + 66.0, my + 7.0), 21, SOLUK.lerp(KEMIK, 0.6))
		for j in 2:
			var metin: String = s[1 + j]
			var cx := xs if j == 0 else xr
			var en := hucre_en - 20.0
			var fb := 21 if sb >= 52.0 else 19
			var boyut := f.get_multiline_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, en, fb, 2)
			var renk := KEMIK if metin != "-" else Color(SOLUK, 0.7)
			draw_multiline_string(f, Vector2(cx, my - boyut.y * 0.5 + f.get_ascent(fb)), metin,
					HORIZONTAL_ALIGNMENT_LEFT, en, fb, 2, renk)
