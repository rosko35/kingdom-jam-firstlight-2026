class_name Girdi
extends RefCounted

# Plan 5.2: Giris Haritasi oyunculari ayirmaz; her oyuncuya bir cihaz numarasi verilir.
# Klavye duzenleri PLANDA YOK, yalnizca tek basina test icin.

# 13 Aralik (Emre): `yuva` oyuncu yuvasidir (0..3); gercek kol KolAyari'ndan gelir (taraf secimi).
# Secim yapilmadiysa cihaz = yuva (eski davranis).
var yuva := 0
var cihaz: int:
	get:
		return KolAyari.cihaz(yuva)
	set(v):
		yuva = v
var klavye := -1          # -1 yok, 0..3 duzen
var titresim_acik := true   # titresim.gd kapatir: yanan / bitiren takim, duraklatma
var _basili := {}
var _onceki := {}

# Olum Dansi (5. minigame) icin ek tuslar: ucgen, daire, l1, r1, l2 (eski oyunlar okumaz; geri uyumlu).
const DUZEN := [
	{"ust": KEY_W, "sol": KEY_A, "alt": KEY_S, "sag": KEY_D, "a": KEY_SPACE, "b": KEY_Q, "r2": KEY_E,
		"ucgen": KEY_Z, "daire": KEY_X, "l1": KEY_1, "r1": KEY_2, "l2": KEY_C},
	{"ust": KEY_T, "sol": KEY_F, "alt": KEY_G, "sag": KEY_H, "a": KEY_R, "b": KEY_Y, "r2": KEY_5,
		"ucgen": KEY_V, "daire": KEY_B, "l1": KEY_6, "r1": KEY_7, "l2": KEY_N},
	{"ust": KEY_I, "sol": KEY_J, "alt": KEY_K, "sag": KEY_L, "a": KEY_U, "b": KEY_O, "r2": KEY_P,
		"ucgen": KEY_M, "daire": KEY_COMMA, "l1": KEY_8, "r1": KEY_9, "l2": KEY_PERIOD},
	{"ust": KEY_UP, "sol": KEY_LEFT, "alt": KEY_DOWN, "sag": KEY_RIGHT, "a": KEY_ENTER, "b": KEY_SHIFT, "r2": KEY_CTRL,
		"ucgen": KEY_KP_8, "daire": KEY_KP_6, "l1": KEY_KP_7, "r1": KEY_KP_9, "l2": KEY_KP_1},
]

func _init(p_cihaz: int, p_klavye := -1) -> void:
	yuva = p_cihaz
	klavye = p_klavye

func guncelle() -> void:
	_onceki = _basili.duplicate()
	_basili = {"a": _a(), "b": _b(), "r2": _r2(), "options": _options(),
		"ucgen": _dugme(JOY_BUTTON_Y, "ucgen"), "daire": _dugme(JOY_BUTTON_B, "daire"),
		"l1": _dugme(JOY_BUTTON_LEFT_SHOULDER, "l1"), "r1": _dugme(JOY_BUTTON_RIGHT_SHOULDER, "r1"),
		"l2": Input.get_joy_axis(cihaz, JOY_AXIS_TRIGGER_LEFT) > 0.5 or _tus("l2")}

func _tus(ad: String) -> bool:
	if klavye < 0:
		return false
	return Input.is_physical_key_pressed(DUZEN[klavye][ad])

func yon() -> Vector2:
	var v := Vector2(Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_Y))
	if v.length() <= 0.2:
		v = Vector2.ZERO
	if klavye >= 0:
		var k := Vector2(
			(1.0 if _tus("sag") else 0.0) - (1.0 if _tus("sol") else 0.0),
			(1.0 if _tus("alt") else 0.0) - (1.0 if _tus("ust") else 0.0))
		if k.length() > 0.0:
			v = k.normalized()
	if v.length() > 1.0:
		v = v.normalized()
	return v

func _a() -> bool:   # DualSense: Carpi
	return Input.is_joy_button_pressed(cihaz, JOY_BUTTON_A) or _tus("a")

func _b() -> bool:   # DualSense: Kare
	return Input.is_joy_button_pressed(cihaz, JOY_BUTTON_X) or _tus("b")

# R2: Alev Diyari kullanmaz (12 Aralik Ali karari); Golge Mahzeni kullanir.
func _r2() -> bool:
	return Input.get_joy_axis(cihaz, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or _tus("r2")

# Olum Dansi: Ucgen (Y), Daire (B), L1, R1 dugmeleri ve klavye karsiligi
func _dugme(dugme: JoyButton, ad: String) -> bool:
	return Input.is_joy_button_pressed(cihaz, dugme) or _tus(ad)

func _options() -> bool:
	return Input.is_joy_button_pressed(cihaz, JOY_BUTTON_START)

func basili(ad: String) -> bool:
	return _basili.get(ad, false)

func yeni_basildi(ad: String) -> bool:
	return _basili.get(ad, false) and not _onceki.get(ad, false)

func titret(zayif: float, guclu: float, sure: float) -> void:
	if not titresim_acik or not Ayarlar.titresim:
		return
	Input.start_joy_vibration(cihaz, zayif, guclu, sure)

# Olum vurusu gibi desenler: titresim_acik kapaliyken de (yanan takim) bir kez gonderir.
func titret_zorla(zayif: float, guclu: float, sure: float) -> void:
	var a := titresim_acik
	titresim_acik = true
	titret(zayif, guclu, sure)
	titresim_acik = a

func titresimi_durdur() -> void:
	Input.stop_joy_vibration(cihaz)

func bagli() -> bool:
	return Input.get_connected_joypads().has(cihaz)
