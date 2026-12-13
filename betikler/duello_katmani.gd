extends "res://betikler/karakter_katmani.gd"

# Duello karakter katmani (YER TUTUCU cizim; son sanat Kaan'in). ASCII: figurler (Kaan'in v2 sovalyesi ve
# PNG'den orneklenen ruh, DuelloFigur pozlariyla), golge, takim halkasi, kilic yayi, hayalet goruntuler,
# toz / kivilcim / tas kirigi parcaciklari, alev topunun isik izi, yildizlar, kisa dunya
# yazilari, karakter ustu can + stamina / mana cubugu. Piksel sprite efektler duello_efekt.gd'de.
# - Harf izgarasi DUNYAYA civili: katman dunya pikseline cizer, dugum kameranin tersine kaydirilir.
# - Derinlik: oyuncular (u - v)'ye gore siralanir; kolonun arkasinda kalan figur hucreleri cizilmez
#   (kolon golgelendiricide; on yuzu karakteri orter).
# - Sim'e dokunmaz: yalniz oyun.oyuncular / mermiler / kare_olaylari okunur.

const Malzeme := preload("res://betikler/duello_malzeme.gd")
const DFigur := preload("res://betikler/duello_figur.gd")
const _GOTIK := preload("res://betikler/arayuz_stil.gd")

const FO := 1.34                     # figur olcegi (sovalye ~1,8 m x FO)
var KOLON_BOY := 3.3                # kur()da denge.kolon_boyu ile guncellenir
const _HB := Vector2(3.6, 5.8)       # HUCRE + 0,4 (dolgu hucresi)
const ISIK_YONU := Vector2(-0.36, -0.93)

const KIV_R := [Color("#ff4a12"), Color("#ffb13c"), Color("#fff0b4")]
const BEYAZ_R := [Color("#5a7aa8"), Color("#cfe0ff"), Color("#ffffff")]
const TOZ_R := [Color("#3c3a40"), Color("#8a8690"), Color("#d8d4dc")]
const TAS_R := [Color("#2a2e36"), Color("#6c7480"), Color("#b0b8c4")]
const MAVI_R := [Color("#12408a"), Color("#4aa8ff"), Color("#d8f0ff")]
const KIRMIZI_R := [Color("#8a1c10"), Color("#ff5a4a"), Color("#ffe0c8")]
const ALTIN_R := [Color("#a06a10"), Color("#ffd23a"), Color("#fff8d0")]

var _anim: Array = [null, null, null, null]
var _anim_sahip: Array = [null, null, null, null]
var _gor_can: Array = [0.0, 0.0, 0.0, 0.0]      # cubukta geciken "hasar izi"
var _son_gercek := -1.0
var _t := 0.0                        # sunum saati (duraksama / duraklatmada durur)
var _adt := 0.0
var _pq: Array = []                  # ASCII parcaciklar
var _dalgalar: Array = []            # yer halkalari
var _yazilar2: Array = []            # kisa dunya yazilari
var _hayalet: Array = []             # {segs, u, v, z, yon, t0, takim}
var _son_hayalet: Array = [-9.0, -9.0, -9.0, -9.0]
var _iz: Array = [[], []]            # takim -> kilic yayi ornekleri {kok, uc, t, seri, guc}
var _iz_seri: Array = [0, 0]
var _iz_acik: Array = [false, false]
var _isin_iz: Array = []             # isinlanma izi {a, b, t0, takim}
var _kombo_say: Array = [0, 0]
var _kombo_t: Array = [-9.0, -9.0]
var _rp := PackedVector2Array()
var _rb := PackedVector2Array()
var _rc := PackedColorArray()
var _hp := PackedVector2Array()
var _hs := PackedStringArray()
var _hc := PackedColorArray()
var _renk_onb := {}
var _gorus := Rect2()
var _kolon_px: Array = []            # [cx, y_ust, y_alt, rx, derinlik]
var _dondu := false

func kur(o: Node) -> void:
	oyun = o
	z_index = 10

func _process(_dt: float) -> void:
	if oyun == null or oyun.arena == null:
		return
	var gr: Array = Malzeme.gorus(oyun)
	_ol = gr[0]
	_kp = Vector2.ZERO
	position = -(gr[1] as Vector2)
	_gorus = Rect2(gr[1], Vector2(1920.0, 1080.0))
	_adt = 0.0
	if oyun.gercek_t != _son_gercek:
		var fark: float = clampf(oyun.gercek_t - _son_gercek, 0.0, 0.05) if _son_gercek >= 0.0 else 0.0
		if oyun.gercek_t < _son_gercek:
			temizle()
		_son_gercek = oyun.gercek_t
		if not oyun.duraklatildi:
			_olaylar()
			if not oyun.duraksiyor():
				_adt = fark * (oyun.denge.son_vurus_olcek if oyun.faz == "son_vurus" else 1.0)
		_dondu = false
	elif oyun.ekran_dondur and not _dondu:
		# ekran araci: dondurulan karede yeni dogan parcaciklar okunur olsun diye bir kez ilerlet
		_dondu = true
		_parca_guncelle(0.05)
	_t += _adt
	for i in oyun.oyuncular.size():
		var o = oyun.oyuncular[i]
		if _anim_sahip[i] != o:
			_anim_sahip[i] = o
			_anim[i] = DFigur.Anim.new()
			_gor_can[i] = o.can
		DFigur.anim_guncelle(_anim[i], o, _adt)
		_gor_can[i] = maxf(o.can, _gor_can[i] - _adt * 38.0) if o.son_hasar_t > 0.35 else maxf(o.can, _gor_can[i])
	if _adt > 0.0:
		_parca_guncelle(_adt)
		_surekli(_adt)
	queue_redraw()

func temizle() -> void:
	_pq.clear()
	_dalgalar.clear()
	_yazilar2.clear()
	_hayalet.clear()
	_iz = [[], []]
	_isin_iz.clear()
	_kombo_say = [0, 0]

# ----------------------------------------------------------------------
# Parcaciklar
# ----------------------------------------------------------------------

func _pe(u: float, v: float, z: float, hiz: Vector3, omur: float, harfler: Array, renkler: Array,
		cekim := 0.0, buyuk := true) -> void:
	if _pq.size() >= 260:
		_pq.pop_front()
	_pq.append({"u": u, "v": v, "z": z, "h": hiz, "t": 0.0, "omur": omur, "g": harfler, "r": renkler,
			"c": cekim, "b": buyuk})

func _patla(u: float, v: float, z: float, n: int, hiz: float, omur: float, harfler: Array, renkler: Array,
		yukari := 2.0, cekim := 9.0, yon := Vector2.ZERO, yon_k := 0.0) -> void:
	for i in n:
		var a := TAU * (float(i) + _rng.randf()) / float(n)
		var h := hiz * (0.45 + 0.75 * _rng.randf())
		var hv := Vector2(cos(a), sin(a)) * h + yon * hiz * yon_k * (0.6 + 0.8 * _rng.randf())
		_pe(u, v, z, Vector3(hv.x, hv.y, yukari * (0.3 + _rng.randf())), omur * (0.6 + 0.6 * _rng.randf()),
				harfler, renkler, cekim)

# Vurus yonu cizgileri: isabet noktasindan vurus yonune firlayan kisa hizli cizgiler
func _cizgiler(u: float, v: float, z: float, yon: Vector2, n: int, renkler: Array) -> void:
	var es := Vector2((yon.x + yon.y) * IX, (yon.x - yon.y) * IY)
	var harf := "-"
	var eg := absf(es.y) / maxf(absf(es.x), 0.001)
	if eg > 2.2:
		harf = "|"
	elif eg > 0.45:
		harf = "/" if es.x * es.y < 0.0 else "\\"
	for i in n:
		var yay := yon.rotated(_rng.randfn(0.0, 0.28))
		var h := 9.0 + 9.0 * _rng.randf()
		_pe(u + yay.x * 0.2, v + yay.y * 0.2, z + _rng.randfn(0.0, 0.25), Vector3(yay.x * h, yay.y * h, _rng.randfn(0.0, 1.2)),
				0.10 + 0.08 * _rng.randf(), [harf, harf, "."], renkler, 0.0, false)

func _toz(u: float, v: float, n: int, hiz: float, yon := Vector2.ZERO) -> void:
	for i in n:
		var a := TAU * _rng.randf()
		var hv := Vector2(cos(a), sin(a)) * hiz * (0.4 + 0.6 * _rng.randf()) + yon
		_pe(u + cos(a) * 0.2, v + sin(a) * 0.2, 0.06 + _rng.randf() * 0.15, Vector3(hv.x, hv.y, 0.5 + _rng.randf() * 0.6),
				0.26 + 0.2 * _rng.randf(), ["%", "*", "~", ":", "."], TOZ_R)

func _parca_guncelle(dt: float) -> void:
	var kalan := []
	for q in _pq:
		q["t"] += dt
		if q["t"] >= q["omur"]:
			continue
		var h: Vector3 = q["h"]
		q["u"] += h.x * dt
		q["v"] += h.y * dt
		q["z"] = maxf(0.02, q["z"] + h.z * dt)
		if q["c"] > 0.0:
			h.z -= q["c"] * dt
			if q["z"] <= 0.03 and h.z < 0.0:
				h = Vector3(h.x * 0.5, h.y * 0.5, -h.z * 0.35)      # yerde seker
			q["h"] = h
		else:
			q["h"] = h * maxf(0.0, 1.0 - 4.0 * dt)
		kalan.append(q)
	_pq = kalan

func _dalga(u: float, v: float, r0: float, r1: float, omur: float, renk: Color, harf := "") -> void:
	_dalgalar.append({"u": u, "v": v, "t0": _t, "omur": omur, "r0": r0, "r1": r1, "renk": renk, "harf": harf})

func _yaz(metin: String, u: float, v: float, z: float, renk: Color, omur := 0.7, boy := 20) -> void:
	if _yazilar2.size() >= 5:
		_yazilar2.pop_front()
	_yazilar2.append({"m": metin, "u": u, "v": v, "z": z, "t0": _t, "omur": omur, "renk": renk, "boy": boy})

func _tr(t: int) -> Color:
	return Figur.TAKIM_RENGI[clampi(t, 0, 1)]

func _tramp(t: int) -> Array:
	return MAVI_R if t == 0 else KIRMIZI_R

# ----------------------------------------------------------------------
# Olaylar -> ASCII geri bildirim
# ----------------------------------------------------------------------

func _olaylar() -> void:
	for e in oyun.kare_olaylari:
		var u: float = e["u"]
		var v: float = e["v"]
		var z: float = e["z"]
		var t: int = e["takim"]
		var yon: Vector2 = e["yon"]
		match e["tur"]:
			"kombo_isabet":
				var adim: int = e.get("adim", 1)
				var bitirici := adim >= 3
				_patla(u, v, 1.0, 16 if bitirici else 8, 5.5 if bitirici else 4.0, 0.32, ["*", "+", "'", "."],
						BEYAZ_R if not bitirici else ALTIN_R, 3.0, 12.0, yon, 0.9)
				_cizgiler(u, v, 1.0, yon, 7 if bitirici else 4, BEYAZ_R)
				if bitirici:
					_dalga(u, v, 0.3, 1.9, 0.22, Color("#fff0c0"))
				if t >= 0:
					_kombo_say[t] = _kombo_say[t] + 1 if _t - _kombo_t[t] < 1.3 else 1
					_kombo_t[t] = _t
					if _kombo_say[t] >= 2:
						_yaz("x%d" % _kombo_say[t], u, v, 2.5, _tr(t).lerp(Color.WHITE, 0.45), 0.5, 22 + mini(_kombo_say[t], 6) * 2)
			"tekme_isabet":
				_cizgiler(u, v, 0.9, yon, 8, TOZ_R)
				_toz(u, v, 8, 2.0, yon * 3.0)
				_dalga(u, v, 0.2, 1.2, 0.16, Color("#e8e0d0"))
			"duvara_carpti":
				_patla(u + yon.x * 0.5, v + yon.y * 0.5, 0.9, 18, 4.5, 0.55, ["#", "%", "*", ":", "."], TAS_R, 3.4, 12.0, -yon, 0.6)
				_toz(u + yon.x * 0.5, v + yon.y * 0.5, 8, 2.2, -yon)
				_yaz("DUVAR!", u, v, 2.7, Color("#ffd27a"), 0.7, 24)
			"dash":
				_toz(u, v, 6, 1.6, -yon * 2.5)
			"zipla":
				for i in 10:
					var a := TAU * (float(i) + _rng.randf() * 0.4) / 10.0
					_pe(u + cos(a) * 0.25, v + sin(a) * 0.25, 0.04, Vector3(cos(a) * 2.2, sin(a) * 2.2, 0.3), 0.26,
							["o", "o", "."], TOZ_R)
			"inis":
				_toz(u, v, 8, 2.4)
			"dalis_inis":
				var r: float = e.get("yaricap", 2.2)
				_dalga(u, v, 0.3, r, 0.24, _tr(t).lerp(Color.WHITE, 0.6), "#")
				_dalga(u, v, 0.1, r * 0.7, 0.32, Color("#d8d4dc"))
				_patla(u, v, 0.1, 16, 5.0, 0.5, ["#", "%", "*", ":", "."], TAS_R, 4.2, 12.0)
				_toz(u, v, 12, 3.6)
			"blok":
				_dalga(u, v, 0.1, 0.9, 0.12, _tr(t).lerp(Color.WHITE, 0.5))
			"parry":
				if e.get("mukemmel", false):
					_yaz("PARRY!", u, v, 2.8, Color("#ffe890"), 0.7, 30)
					_patla(u + yon.x * 0.5, v + yon.y * 0.5, 1.1, 18, 6.5, 0.36, ["*", "+", "x", "'"], ALTIN_R, 3.0, 10.0, yon, 0.5)
					_dalga(u, v, 0.3, 2.2, 0.2, Color("#fff0c0"), "#")
				else:
					_yaz("BLOK", u, v, 2.6, _tr(t).lerp(Color.WHITE, 0.5), 0.45, 18)
					_patla(u + yon.x * 0.5, v + yon.y * 0.5, 1.1, 8, 4.0, 0.26, ["*", "+", "'"], BEYAZ_R, 2.0, 10.0, yon, 0.6)
				_cizgiler(u + yon.x * 0.5, v + yon.y * 0.5, 1.1, -yon, 5, BEYAZ_R)
			"hucum":
				_toz(u, v, 8, 2.0, -yon * 3.0)
				_cizgiler(u, v, 1.0, yon, 6, _tramp(t))
			"hucum_isabet":
				_patla(u, v, 1.0, 14, 5.5, 0.32, ["*", "+", "x", "."], ALTIN_R, 3.0, 12.0, yon, 0.8)
				_cizgiler(u, v, 1.0, yon, 7, BEYAZ_R)
				_yaz("HÜCUM!", u, v, 2.6, _tr(t).lerp(Color.WHITE, 0.45), 0.5, 22)
			"kaldir_isabet":
				_patla(u, v, 0.6, 12, 4.0, 0.4, ["^", "'", "*", "."], BEYAZ_R, 6.0, 12.0)
				_dalga(u, v, 0.1, 1.3, 0.18, Color("#fff0c0"))
				_toz(u, v, 8, 2.0)
				_yaz("HAVADA!", u, v, 3.2, Color("#ffd27a"), 0.6, 22)
			"dalga_hazir":
				_patla(u, v, 1.6, 10, 2.5, 0.24, ["*", "+", "."], _tramp(t), 3.0, 0.0)
			"dalga_savur":
				_cizgiler(u, v, 0.8, yon, 9, _tramp(t))
				_toz(u, v, 8, 2.4, yon * 3.0)
				_dalga(u, v, 0.1, 1.4, 0.16, Color("#d8b0ff"))
			"dalga_isabet":
				_patla(u, v, 1.0, 16, 5.5, 0.36, ["*", "+", "x", "."], BEYAZ_R, 3.0, 12.0, yon, 0.8)
				_cizgiler(u, v, 1.0, yon, 8, BEYAZ_R)
			"stamina_yok":
				_yaz("YORGUN", u, v, 2.6, Color("#b8b0a0"), 0.45, 15)
			"es_uzak":
				_yaz("EŞ UZAKTA", u, v, 2.6, Color("#a8a0d8"), 0.45, 15)
			"mana_yok":
				_yaz("MANA YOK", u, v, 2.6, Color("#a8a0d8"), 0.45, 15)
			"top_atildi":
				_patla(u, v, z, 5, 2.4, 0.2, ["*", "+", "."], KIV_R if t == 1 else MAVI_R, 0.6, 0.0, yon, 0.8)
			"top_isabet":
				_patla(u, v, z, 12, 4.6, 0.36, ["*", "+", "'", "."], KIV_R if t == 1 else MAVI_R, 2.6, 10.0, yon, 0.7)
				_cizgiler(u, v, z, yon, 4, KIV_R if t == 1 else MAVI_R)
			"top_kolon":
				_patla(u, v, z, 9, 3.6, 0.42, ["#", "*", ":", "."], TAS_R, 2.4, 12.0, -yon, 0.6)
				_patla(u, v, z, 6, 3.0, 0.26, ["*", "+", "."], KIV_R if t == 1 else MAVI_R, 1.8, 8.0, -yon, 0.5)
			"top_sondu":
				_patla(u, v, z, 4, 1.2, 0.3, ["~", "-", "."], TOZ_R, 1.0, 0.0)
			"top_sektirildi":
				_patla(u, v, z, 10, 5.0, 0.24, ["*", "+", "'"], BEYAZ_R, 1.6, 6.0, yon, 1.0)
				_cizgiler(u, v, z, yon, 5, BEYAZ_R)
				_yaz("SEKTI!", u, v, 2.4, Color("#e8f4ff"), 0.5, 20)
			"toplar_carpisti":
				var pr: float = e.get("yaricap", 3.4)
				_dalga(u, v, 0.4, pr, 0.30, Color("#fff0b4"), "#")
				_dalga(u, v, 0.2, pr * 0.8, 0.42, Color("#ff9a3c"), "*")
				_dalga(u, v, 0.1, pr * 1.25, 0.55, Color("#a8a2b2"))
				_patla(u, v, 0.8, 30, 9.0, 0.7, ["#", "%", "*", "+", "."], KIV_R, 5.5, 12.0)
				_patla(u, v, 0.2, 16, 5.0, 0.8, ["#", "%", ":", "."], TAS_R, 4.0, 12.0)
				_yaz("PATLAMA!", u, v, 3.2, Color("#ffd27a"), 0.9, 30)
			"heal_basladi":
				_dalga(u, v, 0.1, 1.2, 0.3, Color("#7dffa0"), "+")
				_yaz("+Heal", u, v, 2.7, Color("#8dffb0"), 0.6, 18)
			"heal_kesildi":
				_patla(u, v, 1.2, 6, 2.0, 0.3, ["x", "-", "."], TOZ_R, 1.0, 0.0)
				_yaz("HEAL KESILDI", u, v, 2.7, Color("#c0b0a0"), 0.5, 15)
			"heal_bitti":
				_patla(u, v, 1.2, 6, 1.6, 0.4, ["+", "'", "."], ALTIN_R, 2.0, -2.0)
			"ulti_doldu":
				_yaz("BOND ULTI HAZIR!", u, v, 3.3, _tr(t).lerp(Color.WHITE, 0.55), 1.2, 24)
				_dalga(u, v, 0.1, 2.2, 0.35, _tr(t).lerp(Color.WHITE, 0.5), "*")
			"ulti_basladi":
				_dalga(u, v, 0.1, 3.0, 0.4, _tr(t).lerp(Color.WHITE, 0.5), "#")
				_patla(u, v, 0.6, 18, 5.0, 0.6, ["*", "+", "'", "."], _tramp(t), 4.0, -3.0)
			"ulti_top_verildi":
				_patla(u, v, 1.2, 16, 4.0, 0.4, ["*", "+", "'"], KIV_R, 2.4, 0.0)
				_dalga(u, v, 0.2, 1.6, 0.2, Color("#ffd27a"), "o")
			"ulti_dalga":
				_dalga(u, v, 0.2, 3.4, 0.3, Color("#fff0b4"), "#")
				_dalga(u, v, 0.1, 4.6, 0.45, _tr(t).lerp(Color.WHITE, 0.4), "*")
				_patla(u, v, 1.0, 24, 9.0, 0.5, ["#", "*", "+", "."], KIV_R, 3.0, 8.0, yon, 0.9)
				_cizgiler(u, v, 1.0, yon, 7, BEYAZ_R)
			"ulti_isabet":
				_patla(u, v, z, 14, 6.0, 0.4, ["#", "*", "+", "."], KIV_R, 3.0, 9.0, yon, 0.6)
				_dalga(u, v, 0.2, 1.6, 0.22, Color("#ff9a3c"), "*")
			"ulti_top_sondu":
				_patla(u, v, z, 8, 3.0, 0.3, ["*", "+", "."], KIV_R, 1.8, 8.0, -yon, 0.5)
			"isinlan_cik":
				_patla(u, v, 1.0, 10, 1.6, 0.36, ["*", "+", ":", "."], _tramp(t), 3.2, -2.0)
				var rr = _ruh_bul(t)
				if rr != null:
					_isin_iz.append({"a": Vector2(u, v), "b": rr.isinlanma_nereye, "t0": _t, "takim": t})
			"isinlan_gel":
				_patla(u, v, 1.0, 12, 2.6, 0.32, ["*", "+", ":", "."], _tramp(t), 1.6, 0.0)
				_dalga(u, v, 0.2, 1.3, 0.2, _tr(t).lerp(Color.WHITE, 0.5))
			"nakavt":
				_patla(u, v, 1.0, 22, 6.5, 0.6, ["*", "+", "'", "."], ALTIN_R, 4.6, 9.0, yon, 0.6)
				_dalga(u, v, 0.3, 2.6, 0.34, Color("#fff8d0"), "*")
				_yaz("NAKAVT!", u, v, 3.0, Color("#ffe27a"), 1.0, 30)
			"raunt_basladi":
				_dalga(0.0, 0.0, 0.5, 6.0, 0.5, Color("#ffd9a0"))
				_kombo_say = [0, 0]
			"raunt_bitti":
				_hayalet.clear()

func _ruh_bul(t: int):
	if t < 0 or t >= oyun.ruhlar.size():
		return null
	return oyun.ruhlar[t]

# Surekli kaynaklar: dash / kosu tozu, hayalet goruntuler, kilic yayi ornekleri, zafer pariltisi
func _surekli(dt: float) -> void:
	for i in oyun.oyuncular.size():
		var o = oyun.oyuncular[i]
		var a = _anim[i]
		if o.rol == 0:
			var f := Vector2(cos(a.yon), sin(a.yon))
			if o.durum == "dash" or (o.durum == "hucum" and o.evre == "kayma"):
				if _rng.randf() < dt * 90.0:
					_toz(o.u - f.x * 0.4, o.v - f.y * 0.4, 1, 0.8, -f * 2.0)
				if _t - _son_hayalet[i] >= 0.022:
					_son_hayalet[i] = _t
					_hayalet_ek(o, a, i)
			elif o.durum == "dalis" and _t - _son_hayalet[i] >= 0.03:
				_son_hayalet[i] = _t
				_hayalet_ek(o, a, i)
			elif o.durum == "kos" and o.z <= 0.0 and _rng.randf() < dt * 9.0 * minf(a.hiz.length() / 7.5, 1.0):
				_pe(o.u - f.x * 0.3, o.v - f.y * 0.3, 0.05, Vector3(-f.x * 0.8, -f.y * 0.8, 0.5), 0.24, [":", ".", "."], TOZ_R, 0.0, false)
			elif o.durum == "zafer" and _rng.randf() < dt * 10.0:
				_pe(o.u + _rng.randfn(0.0, 0.4), o.v + _rng.randfn(0.0, 0.4), 2.2 + _rng.randf(), Vector3(0, 0, 1.2), 0.5,
						["*", "+", "."], ALTIN_R, 0.0, false)
			_iz_ornek(o, a)
		else:
			if o.durum == "uc" and a.hiz.length() > 4.0 and _rng.randf() < dt * 14.0:
				_pe(o.u + _rng.randfn(0.0, 0.15), o.v + _rng.randfn(0.0, 0.15), 0.5 + _rng.randf() * 0.5,
						Vector3(-a.hiz.x * 0.1, -a.hiz.y * 0.1, -0.3), 0.36, ["*", ":", "."], _tramp(o.takim), 0.0, false)
			elif o.durum == "zafer" and _rng.randf() < dt * 12.0:
				_pe(o.u + _rng.randfn(0.0, 0.4), o.v + _rng.randfn(0.0, 0.4), 1.6 + _rng.randf(), Vector3(0, 0, 1.4), 0.5,
						["*", "+", "."], _tramp(o.takim), 0.0, false)

func _hayalet_ek(o, a, i: int) -> void:
	var poz: Dictionary = a.son_poz
	if poz.is_empty() or not poz.has("ka"):
		return
	_hayalet.append({"segs": DFigur.sovalye_uzuvlar(poz, a), "u": o.u, "v": o.v, "z": o.z, "yon": a.yon, "t0": _t,
			"takim": o.takim, "sira": i})
	if _hayalet.size() > 14:
		_hayalet.pop_front()

# yerel uzuv noktasi -> dunya (u, v, z)
func _dunya(p: Vector3, wu: float, wv: float, yon: float) -> Vector3:
	var f := Vector2(cos(yon), sin(yon))
	var q := Vector2(-f.y, f.x)
	return Vector3(wu + FO * (p.y * f.x + p.x * q.x), wv + FO * (p.y * f.y + p.x * q.y), FO * p.z)

func _e3(w: Vector3) -> Vector2:
	return ekran(w.x, w.y, w.z)

# Kilic yayi: etkin evrede (ve hemen sonrasinda) namlunun koku ve ucu orneklenir
func _iz_ornek(s, a) -> void:
	var t: int = s.takim
	var acik: bool = (s.evre == "etkin" or (s.evre == "toparlanma" and s.evre_t < 0.05)) \
			and (s.durum.begins_with("kombo") or s.durum == "dash_vurus" or s.durum == "hucum")
	acik = acik or s.durum == "dalis" or s.durum == "dal_zipla" or (s.durum == "dalga" and s.evre == "toparlanma" and s.evre_t < 0.12)
	if not acik:
		_iz_acik[t] = false
		return
	if not _iz_acik[t]:
		_iz_acik[t] = true
		_iz_seri[t] += 1
	var poz: Dictionary = DFigur.sovalye_pozu(s, a, oyun.denge)
	var segs: Array = DFigur.sovalye_uzuvlar(poz, a)
	for uz in segs:
		if uz.get("kilic", false):
			var ka: Vector3 = uz["a"]
			var kb: Vector3 = uz["b"]
			var z0 := Vector3(0.0, 0.0, s.z)
			_iz[t].append({"kok": _dunya(ka.lerp(kb, 0.35), s.u, s.v, a.yon) + z0, "uc": _dunya(kb, s.u, s.v, a.yon) + z0,
					"t": _t, "seri": _iz_seri[t], "guc": 2 if s.kombo_adim >= 3 or s.durum == "dalis" else 1})
			break
	while _iz[t].size() > 28:
		_iz[t].pop_front()

# ----------------------------------------------------------------------
# Tamponlu hucre cizimi
# ----------------------------------------------------------------------

func _hucre(e: Vector2) -> Vector2:
	return Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE

func _harf(yer: Vector2, harf: String, c: Color, dolgu: Color) -> void:
	_rp.append(yer)
	_rb.append(_HB)
	_rc.append(dolgu)
	if harf != " ":
		_hp.append(yer + Vector2(0.2, _taban))
		_hs.append(harf)
		_hc.append(c)

func _ch(yer: Vector2, harf: String, c: Color) -> void:
	_hp.append(yer + Vector2(0.2, _taban))
	_hs.append(harf)
	_hc.append(c)

func _aktar() -> void:
	var n := _rp.size()
	for i in n:
		draw_rect(Rect2(_rp[i], _rb[i]), _rc[i])
	n = _hp.size()
	for i in n:
		draw_char(yazi, _hp[i], _hs[i], BOY, _hc[i])
	_rp.clear()
	_rb.clear()
	_rc.clear()
	_hp.clear()
	_hs.clear()
	_hc.clear()

# Yatay halka (z yuksekliginde, r yaricapinda): hucreler egime gore - / | \ harfiyle. adim > 1 seyrek.
var _md := INF           # halka / golge icin kolon maskesi derinligi (INF = maske yok)

func _halka(wu: float, wv: float, z: float, r: float, renk: Color, harf_zorla := "", seyrek := 1, dolgulu := true) -> void:
	var cizildi := {}
	var n := maxi(24, int(r * _ol * 2.2))
	for i in n:
		var a := TAU * float(i) / float(n)
		var e := ekran(wu + cos(a) * r, wv + sin(a) * r, z)
		var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
		if cizildi.has(h):
			continue
		cizildi[h] = true
		if _md < INF and _kolon_orter(Vector2(h) * HUCRE, _md):
			continue
		if seyrek > 1 and posmod(h.x + h.y * 3, seyrek) != 0:
			continue
		var harf := harf_zorla
		if harf == "":
			var tu := -sin(a)
			var tv := cos(a)
			var te := Vector2((tu + tv) * IX, (tu - tv) * IY)
			harf = "="
			var eg := absf(te.y) / maxf(absf(te.x), 0.001)
			if eg > 2.2:
				harf = "|"
			elif eg > 0.45:
				harf = "/" if te.x * te.y < 0.0 else "\\"
		if dolgulu:
			_harf(Vector2(h) * HUCRE, harf, renk, Color(renk.r * 0.3, renk.g * 0.3, renk.b * 0.3, renk.a * 0.8))
		else:
			_ch(Vector2(h) * HUCRE, harf, renk)

# Yerde elips golge (hucre hucre)
func _golge(wu: float, wv: float, r: float, a: float) -> void:
	var merkez := ekran(wu, wv, 0.0)
	var ye := Vector2(r, r * 0.5) * _ol
	var gx0 := floori((merkez.x - ye.x) / HUCRE.x)
	var gx1 := floori((merkez.x + ye.x) / HUCRE.x)
	var gy0 := floori((merkez.y - ye.y) / HUCRE.y)
	var gy1 := floori((merkez.y + ye.y) / HUCRE.y)
	var kara := Color(0, 0, 0, a)
	for gy in range(gy0, gy1 + 1):
		var dy := ((gy + 0.5) * HUCRE.y - merkez.y) / maxf(ye.y, 0.001)
		if absf(dy) > 1.0 or (_md < INF and _kolon_orter(Vector2(merkez.x, (gy + 0.5) * HUCRE.y), _md)):
			continue
		var yx := sqrt(1.0 - dy * dy) * ye.x
		var x0 := floori((merkez.x - yx) / HUCRE.x)
		var x1 := floori((merkez.x + yx) / HUCRE.x)
		_rp.append(Vector2(x0, gy) * HUCRE)
		_rb.append(Vector2((x1 - x0 + 1) * HUCRE.x + 0.4, _HB.y))
		_rc.append(kara)

# ----------------------------------------------------------------------
# Cizim
# ----------------------------------------------------------------------

func _ciz() -> void:
	if oyun == null or oyun.arena == null or _anim[0] == null:
		return
	_kolonlari_hazirla()
	# 1) yer: halkalar, golgeler, takim halkalari, yerdeki parcaciklar, dalgalar
	_dalgalari_ciz()
	for i in oyun.oyuncular.size():
		var o = oyun.oyuncular[i]
		if o.rol == 1 and o.durum == "isinlan_cik":
			continue
		var sol := 0.55 if not o.ayakta else 1.0
		_md = o.u - o.v
		if o.rol == 0:
			_golge(o.u, o.v, 0.50 * FO * clampf(1.0 - o.z / 3.2, 0.45, 1.0), 0.42 * sol)
			_halka(o.u, o.v, 0.0, 0.50 * FO, Color(_tr(o.takim).lerp(Color.WHITE, 0.3), sol))
		else:
			_golge(o.u, o.v, 0.34 * FO, 0.30 * sol)
			_halka(o.u, o.v, 0.0, 0.40 * FO, Color(_tr(o.takim).lerp(Color.WHITE, 0.3), sol), "", 1)
	_md = INF
	_parcalari_ciz(false)
	_isin_izleri()
	_aktar()
	# 2) derinlik sirali: oyuncular ve alev toplarinin izi
	var sirali: Array = []
	for i in oyun.oyuncular.size():
		var o = oyun.oyuncular[i]
		sirali.append([o.u - o.v, 0, i])
	for i in oyun.mermiler.size():
		var m = oyun.mermiler[i]
		sirali.append([m.u - m.v, 1, i])
	sirali.sort_custom(func(x, y): return x[0] < y[0])
	for kayit in sirali:
		if kayit[1] == 1:
			_top_izi(oyun.mermiler[kayit[2]])
			continue
		var i: int = kayit[2]
		var o = oyun.oyuncular[i]
		for h in _hayalet:
			if h["sira"] == i:
				_hayalet_ciz(h)
		if o.rol == 0:
			_sovalye_ciz(o, _anim[i])
		else:
			_ruh_ciz_d(o, _anim[i])
		_aktar()
	var kalan := []
	for h in _hayalet:
		if _t - h["t0"] < 0.2:
			kalan.append(h)
	_hayalet = kalan
	# 3) ust: havadaki parcaciklar, yildizlar, cubuklar, yazilar
	_parcalari_ciz(true)
	_aktar()
	for i in oyun.oyuncular.size():
		_ust_bilgi(oyun.oyuncular[i], i)
	_aktar()
	_yazilari_ciz2()

func _kolonlari_hazirla() -> void:
	_kolon_px.clear()
	for k in oyun.arena.kolonlar:
		var alt := ekran(k.x, k.y, 0.0)
		var ust := ekran(k.x, k.y, float(oyun.denge.kolon_boyu))
		_kolon_px.append([alt.x, ust.y, alt.y, k.z * 1.12 * _ol, k.x - k.y])

# (dunya pikseli) nokta, derinligi d olan bir cismin ONUNDEKI bir kolonun silueti icinde mi
func _kolon_orter(p: Vector2, d: float) -> bool:
	for k in _kolon_px:
		if k[4] <= d:
			continue
		var dx: float = absf(p.x - k[0])
		if dx > k[3]:
			continue
		var h: float = 0.5 * sqrt(k[3] * k[3] - dx * dx)
		if p.y >= k[1] - h and p.y <= k[2] + h:
			return true
	return false

# Kutu (dunya pikseli) derinligi d olan cismin onundeki bir kolonla kesisiyor mu
func _kolon_yakin(kutu: Rect2, d: float) -> bool:
	for k in _kolon_px:
		if k[4] <= d:
			continue
		if kutu.intersects(Rect2(k[0] - k[3], k[1] - k[3] * 0.5, k[3] * 2.0, k[2] - k[1] + k[3])):
			return true
	return false

func _dalgalari_ciz() -> void:
	var kalan := []
	for w in _dalgalar:
		var k: float = (_t - w["t0"]) / w["omur"]
		if k >= 1.0:
			continue
		kalan.append(w)
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		var c: Color = w["renk"]
		c.a = 1.0 - k * k
		_halka(w["u"], w["v"], 0.03, lerpf(w["r0"], w["r1"], e), c, w["harf"])
	_dalgalar = kalan

func _parcalari_ciz(ust: bool) -> void:
	for q in _pq:
		if (q["z"] > 0.3) != ust:
			continue
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		var g: Array = q["g"]
		var r: Array = q["r"]
		var c: Color = (r[2] as Color).lerp(r[1], yas).lerp(r[0], yas * yas)
		c.a = 1.0 - yas * yas
		var harf: String = g[clampi(int(yas * g.size()), 0, g.size() - 1)]
		var h := _hucre(ekran(q["u"], q["v"], q["z"]))
		if not q["b"]:
			_ch(h, harf, c)
			continue
		var dolgu := Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, c.a * 0.85)
		var obek := 2 if yas < 0.4 else 1
		for oy in obek:
			for ox in obek:
				_harf(h + Vector2(ox, oy) * HUCRE, harf, c, dolgu)

func _isin_izleri() -> void:
	var kalan := []
	for z in _isin_iz:
		var k: float = (_t - z["t0"]) / 0.28
		if k >= 1.0:
			continue
		kalan.append(z)
		var a: Vector2 = z["a"]
		var b: Vector2 = z["b"]
		var c: Color = _tr(z["takim"]).lerp(Color.WHITE, 0.5)
		var n := maxi(2, int(a.distance_to(b) * 3.0))
		for i in n + 1:
			var kk := float(i) / float(n)
			if kk < k * 0.9:
				continue
			var p := a.lerp(b, kk)
			c.a = (1.0 - k) * (0.4 + 0.6 * kk)
			_ch(_hucre(ekran(p.x, p.y, 0.9 + 0.2 * sin(kk * 9.0 + _t * 20.0))), "*" if i % 3 == 0 else ":", c)
	_isin_iz = kalan

# --- alev topu: ASCII isik izi (topun kendisi piksel sprite, duello_efekt'te) ---
func _top_izi(m) -> void:
	var hz: Vector2 = m.hiz
	var l := hz.length()
	if l < 0.01:
		return
	var yn := hz / l
	var ramp: Array = _tramp(m.takim) if m.takim == 0 else KIV_R
	var harfler := ["#", "*", "*", "+", ":", ":", ".", "."]
	var n := 8 if not m.sekti else 11
	for i in n:
		var geri := 0.25 + 0.30 * float(i)
		if geri > m.yol + 0.3:
			break
		var k := float(i) / float(n)
		var yan := sin(_t * 30.0 + float(i) * 1.3 + float(m.kimlik)) * 0.07 * float(i)
		var p := Vector2(m.u, m.v) - yn * geri + Vector2(-yn.y, yn.x) * yan
		var c: Color = (ramp[2] as Color).lerp(ramp[1], k).lerp(ramp[0], k * k)
		c.a = 1.0 - k * 0.8
		var h := _hucre(ekran(p.x, p.y, m.z))
		if i < 3:
			_harf(h, harfler[i], c, Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.8))
			_harf(h + Vector2(0.0, HUCRE.y), harfler[i + 1], c, Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.8))
		else:
			_ch(h, harfler[mini(i, 7)], c)
	# yere dusen sicak leke (golgenin tersi): topun altinda iki hucre
	var yer := _hucre(ekran(m.u, m.v, 0.0))
	var lc: Color = ramp[1]
	_ch(yer, "=", Color(lc, 0.55))
	_ch(yer + Vector2(HUCRE.x, 0.0), "=", Color(lc, 0.4))
	_ch(yer - Vector2(HUCRE.x, 0.0), "=", Color(lc, 0.4))



# --- hayalet goruntu (dash, dalis): pozun soluk takim renginde harf kopyasi ---
func _hayalet_ciz(h: Dictionary) -> void:
	var a: float = 1.0 - (_t - h["t0"]) / 0.2
	if a <= 0.0:
		return
	var tr := _tr(h["takim"])
	var c := tr.lerp(Color.WHITE, 0.5)
	c.a = 0.75 * a
	var cizildi := {}
	var zk := Vector3(0.0, 0.0, h["z"])
	var d: float = h["u"] - h["v"]
	for uz in h["segs"]:
		var p0 := _e3(_dunya(uz["a"], h["u"], h["v"], h["yon"]) + zk)
		var p1 := _e3(_dunya(uz["b"], h["u"], h["v"], h["yon"]) + zk)
		var rpx: float = uz["r"] * _ol * 0.95 * FO
		var kalin := 1 if rpx > HUCRE.x * 1.6 else 0
		var adet := maxi(1, int(p0.distance_to(p1) / HUCRE.x))
		for j in adet + 1:
			var p := p0.lerp(p1, float(j) / float(adet))
			var hh := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
			for ox in range(-kalin, kalin + 1):
				var q := hh + Vector2i(ox, 0)
				if cizildi.has(q):
					continue
				cizildi[q] = true
				if ox == 0 or ((q.x + q.y) & 1) == 0:
					if _kolon_orter(Vector2(q) * HUCRE, d):
						continue
					_ch(Vector2(q) * HUCRE, ":" if ox != 0 else "%", c)

# --- sovalye ---
func _sovalye_ciz(s, a) -> void:
	var poz: Dictionary = DFigur.sovalye_pozu(s, a, oyun.denge)
	var segs: Array = DFigur.sovalye_uzuvlar(poz, a)
	var ton := Color(0, 0, 0, 0)
	var koyu := 1.0
	if s.son_hasar_t < 0.09:
		ton = Color(1, 1, 1, 0.42)                      # isabet: acik ton + beyaz kontur (harfler okunur kalir)

	elif s.durum == "dash":
		ton = Color(_tr(s.takim).lerp(Color.WHITE, 0.5), 0.3)
	elif s.dokunulmaz > 0.0 and fmod(_t, 0.07) < 0.035:
		ton = Color(_tr(s.takim).lerp(Color.WHITE, 0.6), 0.6)     # dokunulmazken yanip soner
	elif poz["kp"] > 0.5:
		pass
	if not s.ayakta:
		koyu = lerpf(1.0, 0.55, clampf((s.durum_t - 0.4) / 0.5, 0.0, 1.0))
	var wu: float = s.u
	var wv: float = s.v
	# dusuk canda titreme (harf izgarasinda bir hucre saga-sola)
	if s.ayakta and s.can / maxf(s.can_ust, 1.0) < 0.25 and oyun.faz == "raunt":
		wu += sin(_t * 47.0) * 0.022
		wv -= sin(_t * 47.0) * 0.022
	if a.sarsil > 0.0:
		var sk: float = a.sarsil / 0.14
		wu += sin(_t * 120.0) * 0.05 * sk
		wv -= sin(_t * 120.0) * 0.05 * sk
	_aktar()
	_figur_d(segs, wu, wv, s.z, a.yon, s.takim, ton, koyu, s.u - s.v)
	_kilic_yayi(s.takim)
	if s.durum == "sersem":
		_yildizlar(s.u, s.v, s.z + 1.95 * FO, s.durum_t)

# Kilic yayi: namlunun gectigi alan hucre hucre (takim renginde, uca dogru beyaz)
func _kilic_yayi(t: int) -> void:
	var liste: Array = _iz[t]
	var kalan := []
	for n in liste:
		if _t - n["t"] < 0.13:
			kalan.append(n)
	_iz[t] = kalan
	if kalan.size() < 2:
		return
	var tr := _tr(t)
	var cizildi := {}
	for i in range(kalan.size() - 1):
		var n0: Dictionary = kalan[i]
		var n1: Dictionary = kalan[i + 1]
		if n0["seri"] != n1["seri"]:
			continue
		var yas := clampf((_t - n1["t"]) / 0.13, 0.0, 1.0)
		var guclu: bool = n1["guc"] >= 2
		var a0 := _e3(n0["kok"])
		var u0 := _e3(n0["uc"])
		var a1 := _e3(n1["kok"])
		var u1 := _e3(n1["uc"])
		var adim_b := 7 if guclu else 5
		for bi in adim_b + 1:
			var kb := float(bi) / float(adim_b)
			var p0 := a0.lerp(u0, kb)
			var p1 := a1.lerp(u1, kb)
			var adet := maxi(1, int(p0.distance_to(p1) / (HUCRE.x * 0.9)))
			for j in adet + 1:
				var p := p0.lerp(p1, float(j) / float(adet))
				var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
				if cizildi.has(h):
					continue
				cizildi[h] = true
				var c: Color = tr.lerp(Color.WHITE, 0.35 + 0.65 * kb)
				if guclu:
					c = Color("#ffcf5a").lerp(Color.WHITE, kb)
				c.a = (1.0 - yas * yas) * (0.45 + 0.55 * kb)
				var harf := "=" if kb > 0.6 else "-"
				if guclu and kb > 0.5:
					harf = "#"
				_harf(Vector2(h) * HUCRE, harf, c, Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, c.a * 0.7))

func _yildizlar(wu: float, wv: float, z: float, t: float) -> void:
	var merkez := ekran(wu, wv, z + 0.25)
	var rx := 0.42 * FO * _ol
	var ry := rx * 0.45
	for i in 4:
		var ac := t * 7.5 + float(i) * TAU / 4.0
		var p := merkez + Vector2(cos(ac) * rx, sin(ac) * ry)
		var c := Color("#ffe27a") if i % 2 == 0 else Color("#fff6c8")
		if sin(ac) < 0.0:
			c.a = 0.55
		_harf(_hucre(p), "*" if i % 2 == 0 else "+", c, Color(0, 0, 0, 0.6))

# Figur cizimi (savas_katmani._figur'un hizli surumu, Duello'ya ozel): ton (a = oran) beyaz parlama /
# yanip sonme, koyu = parlaklik carpani, d = derinlik (kolon maskesi icin).
func _figur_d(uzuvlar: Array, wu: float, wv: float, wz: float, yon: float, takim: int, ton: Color, koyu: float, d: float) -> void:
	var f := Vector2(cos(yon), sin(yon))
	var p := Vector2(-f.y, f.x)
	var kok := ekran(wu, wv, wz)
	var L := ISIK_YONU
	var sirali := []
	for uz: Dictionary in uzuvlar:
		var a: Vector3 = uz["a"]
		var b: Vector3 = uz["b"]
		var on: float = uz.get("on", 0.0)
		var da := ((a.y + on) * f.x + a.x * p.x) - ((a.y + on) * f.y + a.x * p.y)
		var db := ((b.y + on) * f.x + b.x * p.x) - ((b.y + on) * f.y + b.x * p.y)
		sirali.append([(da + db) * 0.5, uz])
	sirali.sort_custom(func(x, y): return x[0] < y[0])
	var geo := []
	var kmin := Vector2(INF, INF)
	var kmax := Vector2(-INF, -INF)
	for kayit in sirali:
		var uz: Dictionary = kayit[1]
		var a2: Vector3 = uz["a"]
		var b2: Vector3 = uz["b"]
		var ea := kok + (ekran(wu + a2.y * f.x + a2.x * p.x, wv + a2.y * f.y + a2.x * p.y, wz + a2.z) - kok) * FO
		var eb := kok + (ekran(wu + b2.y * f.x + b2.x * p.x, wv + b2.y * f.y + b2.x * p.y, wz + b2.z) - kok) * FO
		var rpx: float = maxf(uz["r"] * _ol * 0.95 * FO, 0.8)
		var rpx_b: float = maxf(uz["rb"] * _ol * 0.95 * FO, 0.8) if uz.has("rb") else rpx
		var rmax := maxf(rpx, rpx_b)
		var pay := Vector2((int(ceil(rmax / HUCRE.x)) + 3) * HUCRE.x, (int(ceil(rmax / HUCRE.y)) + 3) * HUCRE.y)
		kmin = kmin.min(ea.min(eb) - pay)
		kmax = kmax.max(ea.max(eb) + pay)
		geo.append([ea, eb, rpx, uz, rpx_b])
	if geo.is_empty() or not _gorus.intersects(Rect2(kmin, kmax - kmin)):
		return
	var x0 := floori(kmin.x / HUCRE.x)
	var y0 := floori(kmin.y / HUCRE.y)
	var gen := floori(kmax.x / HUCRE.x) - x0 + 1
	var yuk := floori(kmax.y / HUCRE.y) - y0 + 1
	var h_br := PackedFloat32Array()
	h_br.resize(gen * yuk)
	var h_tur := PackedInt32Array()
	h_tur.resize(gen * yuk)
	var h_sira := PackedInt32Array()
	h_sira.resize(gen * yuk)
	h_sira.fill(0)
	var x_son := x0 + gen - 1
	var y_son := y0 + yuk - 1
	var r_min := PackedInt32Array()
	r_min.resize(yuk)
	r_min.fill(x_son + 10)
	var r_max := PackedInt32Array()
	r_max.resize(yuk)
	r_max.fill(x0 - 10)
	var oran_y := HUCRE.x / HUCRE.y
	var sira := 0
	for g in geo:
		sira += 1
		var ea: Vector2 = g[0]
		var eb: Vector2 = g[1]
		var uz: Dictionary = g[3]
		var tur: int = uz["tur"]
		var parlak: float = uz["parlak"]
		var esik_a: float = g[2] * 0.8
		var esik_bb: float = g[4] * 0.8
		var sivri := absf(esik_bb - esik_a) > 0.01
		var esik := maxf(esik_a, esik_bb)
		var esik2 := esik * esik
		var ey := esik / oran_y
		var ax := ea.x
		var ay := ea.y * oran_y
		var vx := eb.x - ea.x
		var vy := (eb.y - ea.y) * oran_y
		var l2 := maxf(vx * vx + vy * vy, 0.000001)
		var cx0 := maxi(x0, floori((minf(ea.x, eb.x) - esik) / HUCRE.x))
		var cx1 := mini(x_son, floori((maxf(ea.x, eb.x) + esik) / HUCRE.x))
		var cy0 := maxi(y0, floori((minf(ea.y, eb.y) - ey) / HUCRE.y))
		var cy1 := mini(y_son, floori((maxf(ea.y, eb.y) + ey) / HUCRE.y))
		for hy in range(cy0, cy1 + 1):
			var ry := hy - y0
			var py := (float(hy) + 0.5) * HUCRE.y * oran_y - ay
			var t_a := 0.0
			var t_b := 1.0
			if absf(vy) > 0.0001:
				var t1 := (py - esik) / vy
				var t2 := (py + esik) / vy
				t_a = maxf(0.0, minf(t1, t2))
				t_b = minf(1.0, maxf(t1, t2))
				if t_a > t_b:
					continue
			var lo := maxi(cx0, floori((minf(vx * t_a, vx * t_b) - esik + ax) / HUCRE.x - 0.5))
			var hi := mini(cx1, ceili((maxf(vx * t_a, vx * t_b) + esik + ax) / HUCRE.x - 0.5))
			if lo > hi:
				continue
			var satir := ry * gen - x0
			for hx in range(lo, hi + 1):
				var px := (float(hx) + 0.5) * HUCRE.x - ax
				var t := clampf((px * vx + py * vy) / l2, 0.0, 1.0)
				var ddx := px - vx * t
				var ddy := py - vy * t
				var m2 := ddx * ddx + ddy * ddy
				var et := esik
				if sivri:
					et = lerpf(esik_a, esik_bb, t)
					if m2 > et * et:
						continue
				elif m2 > esik2:
					continue
				var mesafe := sqrt(m2)
				var yuz := maxf(0.0, (ddx * L.x + ddy * L.y) / maxf(mesafe, 0.001))
				var kenar := mesafe / maxf(et, 0.001)
				kenar *= kenar
				var br := clampf((0.30 + 0.70 * kenar * (0.35 + 0.65 * yuz)) * 0.94, 0.0, 1.0)
				if parlak > 0.0:
					br = maxf(br, 0.45 + 0.55 * maxf(kenar, parlak - 0.4))
				var ix := satir + hx
				if h_sira[ix] == sira and h_br[ix] >= br:
					continue
				h_br[ix] = br
				h_tur[ix] = tur
				h_sira[ix] = sira
				if hx < r_min[ry]:
					r_min[ry] = hx
				if hx > r_max[ry]:
					r_max[ry] = hx
	# kolon maskesi: onundeki kolonun silueti icindeki hucreler cizilmez
	var kutu := Rect2(kmin, kmax - kmin)
	var maske := PackedByteArray()
	var maskeli := _kolon_yakin(kutu, d)
	if maskeli:
		maske.resize(gen * yuk)
		maske.fill(0)
		for yy in yuk:
			for xx in gen:
				if _kolon_orter(Vector2((x0 + xx + 0.5) * HUCRE.x, (y0 + yy + 0.5) * HUCRE.y), d):
					maske[yy * gen + xx] = 1
	var hale_renk := Color(0, 0, 0, 0.9)
	if ton.a > 0.4 and ton.r > 0.95 and ton.g > 0.95:
		hale_renk = Color(1, 1, 1, 0.95)
	elif ton.a > 0.5:
		hale_renk = Color(ton.r * 0.5, ton.g * 0.5, ton.b * 0.5, 0.9)
	# hale (bir hucrelik koyu kontur, koseler dahil)
	for yy in range(1, yuk - 1):
		var lo := mini(r_min[yy], mini(r_min[yy - 1], r_min[yy + 1]))
		var hi := maxi(r_max[yy], maxi(r_max[yy - 1], r_max[yy + 1]))
		if lo > hi:
			continue
		var bas := -1
		var xa := maxi(1, lo - 1 - x0)
		var xb := mini(gen - 1, hi + 2 - x0)
		for xx in range(xa, xb + 1):
			var hale := false
			if xx < xb:
				var ix := yy * gen + xx
				if h_sira[ix] == 0 and not (maskeli and maske[ix] == 1):
					hale = h_sira[ix - 1] != 0 or h_sira[ix + 1] != 0 or h_sira[ix - gen] != 0 or h_sira[ix + gen] != 0 \
							or h_sira[ix - gen - 1] != 0 or h_sira[ix - gen + 1] != 0 \
							or h_sira[ix + gen - 1] != 0 or h_sira[ix + gen + 1] != 0
			if hale and bas < 0:
				bas = xx
			elif not hale and bas >= 0:
				draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE, Vector2((xx - bas) * HUCRE.x + 0.4, _HB.y)), hale_renk)
				bas = -1
	# dolgu + harf
	var silu := Color(_tr(takim).lerp(Color.WHITE, 0.2), 0.5)
	var ozel := ton.a > 0.0 or koyu < 0.999
	var onbellek: Dictionary = {} if ozel else _renk_onb
	var satir_hp := PackedVector2Array()
	var satir_hs := PackedStringArray()
	var satir_hc := PackedColorArray()
	for yy in range(1, yuk - 1):
		var rl := r_min[yy]
		var rh := r_max[yy]
		if rl > rh:
			continue
		var bas := -1
		var bas_renk := Color()
		satir_hp.clear()
		satir_hs.clear()
		satir_hc.clear()
		for xx in range(maxi(1, rl - x0), mini(gen - 1, rh + 1 - x0) + 1):
			var ix := yy * gen + xx
			var dolgu := Color(0, 0, 0, 0)
			var dolu := h_sira[ix] != 0
			if dolu and maskeli and maske[ix] == 1:
				dolu = false
				if ((xx + x0 + yy + y0) & 1) == 0:
					draw_rect(Rect2(Vector2(x0 + xx, y0 + yy) * HUCRE, _HB), silu)
			if dolu:
				var tur_i: int = h_tur[ix]
				var bi := int(h_br[ix] * 31.0 + 0.5)
				var anahtar: int = (tur_i * 32 + bi) * 2 + takim
				var hazir: Array = onbellek.get(anahtar, [])
				if hazir.is_empty():
					var bq := float(bi) / 31.0
					var c := Figur.renk(tur_i, bq, takim)
					c = Color(minf(1.0, c.r * 1.5 + 0.03), minf(1.0, c.g * 1.5 + 0.03), minf(1.0, c.b * 1.5 + 0.03), 1.0)
					var dc := Color(c.r * 0.42, c.g * 0.42, c.b * 0.42, 1.0)
					if ton.a > 0.0:
						c = Color(lerpf(c.r, ton.r, ton.a), lerpf(c.g, ton.g, ton.a), lerpf(c.b, ton.b, ton.a), 1.0)
						dc = Color(lerpf(dc.r, ton.r * 0.6, ton.a), lerpf(dc.g, ton.g * 0.6, ton.a), lerpf(dc.b, ton.b * 0.6, ton.a), 1.0)
					if koyu < 0.999:
						c = Color(c.r * koyu, c.g * koyu, c.b * koyu, 1.0)
						dc = Color(dc.r * koyu, dc.g * koyu, dc.b * koyu, 1.0)
					hazir = [c, dc, Figur.harf(tur_i, bq)]
					onbellek[anahtar] = hazir
				dolgu = hazir[1]
				satir_hp.append(Vector2(x0 + xx, y0 + yy) * HUCRE + Vector2(0.2, _taban))
				satir_hs.append(hazir[2])
				satir_hc.append(hazir[0])
			if bas >= 0 and (not dolu or dolgu != bas_renk):
				draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE, Vector2((xx - bas) * HUCRE.x + 0.4, _HB.y)), bas_renk)
				bas = -1
			if dolu and bas < 0:
				bas = xx
				bas_renk = dolgu
		if bas >= 0:
			draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE, Vector2((mini(gen - 1, rh + 1 - x0) + 1 - bas) * HUCRE.x + 0.4, _HB.y)), bas_renk)
		for i in satir_hp.size():
			draw_char(yazi, satir_hp[i], satir_hs[i], BOY, satir_hc[i])

# --- ruh: Kaan'in PNG cizimi hucre hucre orneklenir; DuelloFigur.ruh_pozu donusumleriyle canlanir ---
func _ruh_ciz_d(r, a) -> void:
	var takim: int = r.takim
	var img: Image = _ruh_resim[takim]
	var poz: Dictionary = DFigur.ruh_pozu(r, a, oyun.denge)
	if img == null:
		return
	var cozul: float = poz["cozul"]
	if cozul >= 0.995:
		return
	var o := _ol / RUH_CIZIM_OLCEGI * (FO / 1.4) * 1.3       # bir cizim pikselinin ekrandaki boyu
	var ofs: Vector2 = poz["ofs"]
	var wu: float = r.u + ofs.x
	var wv: float = r.v + ofs.y
	var d: float = r.u - r.v
	var kok := ekran(wu, wv, float(poz["yuk"]))
	var tit: float = poz["titre"]
	if tit > 0.0:
		kok.x += sin(_t * 140.0) * tit
	var cevir := cos(a.yon) + sin(a.yon) < -0.05
	var yon_x := -1.0 if cevir else 1.0
	var sx: float = poz["sx"]
	var sy: float = poz["sy"]
	var egme: float = poz["egme"]
	var dalga: float = poz["dalga"]
	var faz: float = poz["dalga_faz"]
	var ew := int(RUH_KARE.x)
	var eh := int(RUH_KARE.y)
	var tx0 := int(poz["kare"]) * ew
	var ty0 := int(poz["satir"]) * eh
	var yari_en := (RUH_KARE.x * 0.5 * sx + absf(egme) * RUH_ANKRAJ.y + 4.0 + dalga * 3.0) * o
	var ust := kok.y - RUH_ANKRAJ.y * o * sy
	var alt := kok.y + (RUH_KARE.y - RUH_ANKRAJ.y) * o * sy
	var kutu := Rect2(kok.x - yari_en, ust, yari_en * 2.0, alt - ust)
	if not _gorus.intersects(kutu):
		return
	var x0 := floori(kutu.position.x / HUCRE.x) - 1
	var y0 := floori(ust / HUCRE.y) - 1
	var gen := floori(kutu.end.x / HUCRE.x) - x0 + 2
	var yuk := floori(alt / HUCRE.y) - y0 + 2
	var renk := PackedColorArray()
	renk.resize(gen * yuk)
	var dolu := PackedByteArray()
	dolu.resize(gen * yuk)
	dolu.fill(0)
	var maskeli := _kolon_yakin(kutu, d)
	var ton: Color = poz["ton"]
	if r.son_hasar_t < 0.09:
		ton = Color(1, 1, 1, 0.45)
	elif r.dokunulmaz > 0.0 and r.durum != "isinlan_gel" and fmod(_t, 0.07) < 0.035:
		ton = Color(1, 1, 1, 0.5)
	var gri: float = poz["gri"]
	var alfa: float = poz["alfa"]
	var io := 1.0 / o
	for yy in range(1, yuk - 1):
		var py := (float(y0 + yy) + 0.5) * HUCRE.y
		var ly := (py - kok.y) * io / sy                    # cizim pikseli, ankraja gore (asagi +)
		var ty := floori(ly + RUH_ANKRAJ.y)
		if ty < 0 or ty >= eh:
			continue
		# etek / sac salinimi: ankrajdan uzaklastikca artar; egme: yukari dogru yatma
		var uzak := ly / 50.0 if ly > 0.0 else -ly / 90.0
		var kay := -egme * ly + sin(faz + ly * 0.11) * dalga * 3.2 * uzak * uzak
		for xx in range(1, gen - 1):
			var px := (float(x0 + xx) + 0.5) * HUCRE.x
			var lx := ((px - kok.x) * io - kay) / sx * yon_x
			var top := Color(0, 0, 0, 0)
			for n in 2:
				var tx := floori(lx + RUH_ANKRAJ.x + (-0.6 if n == 0 else 0.6))
				if tx < 0 or tx >= ew:
					continue
				var tyy := clampi(ty + (0 if n == 0 else 1), 0, eh - 1)
				var c := img.get_pixel(tx0 + tx, ty0 + tyy)
				top.r += c.r * c.a
				top.g += c.g * c.a
				top.b += c.b * c.a
				top.a += c.a
			if top.a < 0.24:
				continue
			if cozul > 0.0:
				# hucre hucre dagilma (hucreye bagli sabit esik: kare basina gurultu yok)
				var hs := fposmod(sin(float(xx * 127 + (y0 + yy) * 311)) * 43758.5453, 1.0)
				if hs < cozul:
					continue
			if maskeli and _kolon_orter(Vector2(px, py), d):
				if ((xx + x0 + yy + y0) & 1) == 0:
					draw_rect(Rect2(Vector2(x0 + xx, y0 + yy) * HUCRE, _HB), Color(_tr(takim).lerp(Color.WHITE, 0.2), 0.5 * alfa))
				continue
			var ix := yy * gen + xx
			renk[ix] = Color(top.r / top.a, top.g / top.a, top.b / top.a, top.a * 0.5)
			dolu[ix] = 1
	# hale
	var hale_renk := Color(0, 0, 0, 0.85 * alfa) if r.son_hasar_t >= 0.09 else Color(1, 1, 1, 0.95 * alfa)
	for yy in range(1, yuk - 1):
		var bas := -1
		for xx in range(1, gen):
			var hale := false
			if xx < gen - 1:
				var ix := yy * gen + xx
				if dolu[ix] == 0:
					hale = dolu[ix - 1] != 0 or dolu[ix + 1] != 0 or dolu[ix - gen] != 0 or dolu[ix + gen] != 0
			if hale and bas < 0:
				bas = xx
			elif not hale and bas >= 0:
				draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE, Vector2((xx - bas) * HUCRE.x + 0.4, _HB.y)), hale_renk)
				bas = -1
	for yy in range(1, yuk - 1):
		for xx in range(1, gen - 1):
			var ix := yy * gen + xx
			if dolu[ix] == 0:
				continue
			var c: Color = renk[ix]
			# takim rengine hafif kayma + parlaklik: koyu tas zeminde ruh okunur kalsin
			var trk := _tr(takim)
			c = Color(lerpf(c.r, trk.r, 0.28) * 1.25, lerpf(c.g, trk.g, 0.28) * 1.25, lerpf(c.b, trk.b, 0.28) * 1.25, c.a)
			if gri > 0.0:
				c = _grile(c, gri)
			if ton.a > 0.0:
				c = Color(lerpf(c.r, ton.r, ton.a), lerpf(c.g, ton.g, ton.a), lerpf(c.b, ton.b, ton.a), c.a)
			var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var br := clampf(pow(c.a, 0.9) * 0.85 + (lum - 0.44) * 0.6, 0.0, 1.0)
			var yer := Vector2(x0 + xx, y0 + yy) * HUCRE
			draw_rect(Rect2(yer, _HB), Color(c.r * 0.34, c.g * 0.34, c.b * 0.34, 0.9 * minf(1.0, c.a * 1.4) * alfa))
			var hr := Color(minf(1.0, c.r * 1.3 + 0.04), minf(1.0, c.g * 1.3 + 0.04), minf(1.0, c.b * 1.3 + 0.04),
					minf(1.0, c.a * 1.15) * alfa)
			draw_char(yazi, yer + Vector2(0.2, _taban), Figur.harf(Figur.Tur.RUH, br), BOY, hr)
	if r.durum == "sersem":
		_yildizlar(r.u, r.v, float(poz["yuk"]) + 0.9, r.durum_t)

# --- karakter ustu: can + stamina / mana cubugu, ilk 5 sn kol etiketi ---
func _ust_bilgi(o, i: int) -> void:
	if not o.ayakta or (o.rol == 1 and o.durum == "isinlan_cik"):
		return
	if oyun.faz == "sonuc":
		return
	var tepe: float = (1.95 * FO + o.z) if o.rol == 0 else (DFigur.RUH_YUK + 1.05)
	var m := ekran(o.u, o.v, tepe).round()
	var d: float = o.u - o.v
	if _kolon_orter(m, d):
		return
	var tr := _tr(o.takim)
	var en := 62.0
	var sol := m + Vector2(-en * 0.5, -14.0)
	var oran: float = clampf(o.can / maxf(o.can_ust, 1.0), 0.0, 1.0)
	var iz: float = clampf(_gor_can[i] / maxf(o.can_ust, 1.0), 0.0, 1.0)
	draw_rect(Rect2(sol - Vector2(2.0, 2.0), Vector2(en + 4.0, 16.0)), Color(0.02, 0.02, 0.04, 0.85))
	draw_rect(Rect2(sol, Vector2(en, 7.0)), Color(0.16, 0.14, 0.18, 1.0))
	if iz > oran:
		draw_rect(Rect2(sol, Vector2(en * iz, 7.0)), Color(1, 1, 1, 0.95))
	var cc := tr.lerp(Color.WHITE, 0.15)
	if oran < 0.25 and fmod(_t, 0.3) < 0.15:
		cc = Color("#ff3a2a")
	draw_rect(Rect2(sol, Vector2(en * oran, 7.0)), cc)
	var ikinci: float = (o.stamina / maxf(o.stamina_ust, 1.0)) if o.rol == 0 else (o.mana / maxf(o.mana_ust, 1.0))
	if ikinci < 0.2 and fmod(_t, 0.24) < 0.12:
		draw_rect(Rect2(sol + Vector2(0.0, 8.0), Vector2(en, 4.0)), Color("#ff4a3a"))
	draw_rect(Rect2(sol + Vector2(0.0, 8.0), Vector2(en * clampf(ikinci, 0.0, 1.0), 4.0)),
			Color("#f2d060") if o.rol == 0 else Color("#b48cff"))
	# bond ulti hazir: iki esin basinin ustunde kucuk L2 rozeti (yer tutucu)
	if oyun.faz == "raunt" and oyun.ulti_hazir(o.takim) and not oyun.ulti_suruyor(o.takim):
		var etiketli: bool = oyun.raunt_t < 5.0 and oyun.raunt_no == 1
		var ly := m + Vector2(0.0, (-52.0 if etiketli else -30.0) + sin(_t * 6.0) * 2.0)
		var lr := Rect2(ly + Vector2(-15.0, -9.0), Vector2(30.0, 17.0))
		draw_rect(lr, Color(0.02, 0.02, 0.04, 0.9))
		draw_rect(lr, tr.lerp(Color.WHITE, 0.4 + 0.4 * sin(_t * 9.0)), false, 2.0)
		# dugme adi oyuncunun kol tipine gore (PS: L2, Xbox: LT)
		var l2_yuva: int = o.takim * 2 + o.rol
		if l2_yuva < oyun.girdiler.size() and oyun.girdiler[l2_yuva] != null:
			l2_yuva = oyun.girdiler[l2_yuva].yuva
		draw_string(yazi, ly + Vector2(-9.0, 4.0), KolAyari.tus_yazisi(l2_yuva, "l2"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff4c8"))
	# kim kim: ilk 5 sn kol etiketi
	var goster: bool = oyun.faz == "geri_sayim" or (oyun.faz == "raunt" and oyun.raunt_t < 5.0 and oyun.raunt_no == 1)
	if goster:
		var gf: Font = _GOTIK.gotik_yazi()             # 13 Aralik, Emre: oyunun tek yazi tipi Grenze Gotisch
		var metin := "K%d %s" % [i + 1, "Şövalye" if o.rol == 0 else "Ruh"]
		var w := gf.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var yer := m + Vector2(-w * 0.5, -21.0)
		draw_rect(Rect2(yer + Vector2(-5.0, -15.0), Vector2(w + 10.0, 20.0)), Color(0.02, 0.02, 0.04, 0.85))
		draw_string(gf, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, tr.lerp(Color.WHITE, 0.35))

func _yazilari_ciz2() -> void:
	var kalan := []
	for y in _yazilar2:
		var k: float = (_t - y["t0"]) / y["omur"]
		if k >= 1.0:
			continue
		kalan.append(y)
		var boy: int = y["boy"]
		var pop := DFigur.geri_sek(clampf(k / 0.18, 0.0, 1.0))
		var b := int(round(maxi(boy, 20) * (0.6 + 0.4 * pop)))
		var e := (ekran(y["u"], y["v"], y["z"]) + Vector2(0.0, -k * 26.0)).round()
		var c: Color = y["renk"]
		c.a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
		var gf: Font = _GOTIK.gotik_yazi()             # gotik yazi: "YORGUN" -> "Yorgun"
		var metin: String = _GOTIK.gotik(y["m"])
		var en := gf.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x
		var yer := e + Vector2(-en * 0.5, 0.0)
		draw_string_outline(gf, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, b, 6, Color(0.02, 0.01, 0.03, c.a))
		draw_string(gf, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, b, c)
	_yazilar2 = kalan
