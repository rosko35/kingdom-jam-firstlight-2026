class_name Golem
extends RefCounted

# Golge Mahzeni golemi: her odada bir tane; oldurulemez, sagir, isiga duyarli.
# devriye   : sabit rotada yavas yurur.
# kovalama  : odasindaki en buyuk isik fark esigini asinca ona kosar; hiz isikla artar.
#             Sahte kivilcim en guclu isik sayilir (en yuksek hiz).
# arama     : isik esigin altina inince son gordugu yere gider, bekler, devriyeye doner.
# kukreme   : sovalyeyi yakaladiktan sonra yerinde bekler (zincirleme yakalama olmasin).
# Sutun ve duvarlardan gecemez: yol AStarGrid2D ile bulunur, hareket ayrica kayarak sinirlanir.

var oda := 0
var u := 0.0
var v := 0.0
var yon := -PI * 0.25           # ekranda asagi (kameraya) bakar
var adim := 0.0
var durum := "devriye"
var hiz := 0.0                  # bu karenin hedef hizi (yavaslatma oncesi)
var etkin_hiz := 0.0            # yavaslatma dahil
var yavas_kalan := 0.0
var kukreme_kalan := 0.0
var bekle_kalan := 0.0
var devriye_i := 0
var hedef := Vector2.ZERO
var son_gorulen := Vector2.ZERO
var hedef_kivilcim := false
var hedef_yaricap := 0.0
var _yol := PackedVector2Array()
var _yol_hedef := Vector2(INF, INF)
var _yol_zaman := 0.0
var _vardi := false
# karakter_katmani._figur uyumu (opak figur olarak cizilir; burada kullanilmaz)
var isi := 0.0
var tutustu := false

# Bu karenin olaylari; her kare sifirlanir.
var fark_etti := false
var devriyeye_dondu := false
var adim_atti := false

func _init(p_oda: int, p: Vector2) -> void:
	oda = p_oda
	u = p.x
	v = p.y

func yavaslat(d: MahzenDenge) -> void:
	yavas_kalan = d.kalkan_yavaslatma

func kukret(d: MahzenDenge) -> void:
	kukreme_kalan = d.golem_kukreme
	_yol.clear()

# Odadaki isiklardan fark esigini asan en gucluyu secer; yoksa {}.
# Kivilcim en guclu sayilir (esitlikte de kazanir); esitlikte yakin olan.
func en_guclu_isik(isiklar: Array, d: MahzenDenge) -> Dictionary:
	var en := {}
	var en_guc := -INF
	var en_uzak := INF
	for i in isiklar:
		var r: float = i["r"]
		var kv: bool = i.get("kivilcim", false)
		if r <= d.golem_fark_esigi:
			continue
		var guc := r + (1000.0 if kv else 0.0)
		var uz := Vector2(i["u"] - u, i["v"] - v).length()
		if guc > en_guc + 0.0001 or (absf(guc - en_guc) <= 0.0001 and uz < en_uzak):
			en = i
			en_guc = guc
			en_uzak = uz
	return en

func kovalama_hizi(r: float, kivilcim: bool, d: MahzenDenge) -> float:
	if kivilcim:
		return d.golem_en_yuksek_hiz
	var k := clampf((r - d.golem_fark_esigi) / maxf(d.isik_en_buyuk - d.golem_fark_esigi, 0.001), 0.0, 1.0)
	return lerpf(d.golem_esik_hizi, d.golem_en_yuksek_hiz, k)

func guncelle(dt: float, m: Mahzen, d: MahzenDenge, isiklar: Array, oyun_acik: bool) -> void:
	fark_etti = false
	devriyeye_dondu = false
	adim_atti = false
	etkin_hiz = 0.0
	if not oyun_acik:
		return
	yavas_kalan = maxf(0.0, yavas_kalan - dt)
	if kukreme_kalan > 0.0:
		kukreme_kalan -= dt
		durum = "kukreme"
		if kukreme_kalan <= 0.0:
			kukreme_kalan = 0.0
			durum = "arama"
			hedef = Vector2(u, v)
			son_gorulen = hedef
			bekle_kalan = 0.0
		else:
			return

	# --- algi ---
	var isik := en_guclu_isik(isiklar, d)
	if not isik.is_empty():
		if durum != "kovalama":
			fark_etti = true
		durum = "kovalama"
		hedef = Vector2(isik["u"], isik["v"])
		son_gorulen = hedef
		hedef_kivilcim = isik.get("kivilcim", false)
		hedef_yaricap = isik["r"]
		hiz = kovalama_hizi(hedef_yaricap, hedef_kivilcim, d)
	elif durum == "kovalama":
		durum = "arama"
		hedef = son_gorulen
		bekle_kalan = d.golem_arama_beklemesi
		hedef_kivilcim = false
		hedef_yaricap = 0.0

	match durum:
		"arama":
			hiz = d.golem_arama_hizi
			if _vardi or Vector2(u, v).distance_to(hedef) < 0.35:
				bekle_kalan -= dt
				hiz = 0.0
				if bekle_kalan <= 0.0:
					durum = "devriye"
					devriyeye_dondu = true
					devriye_i = en_yakin_devriye(m, d)
					hedef = m.dunya(oda, d.devriye[devriye_i])
		"devriye":
			hiz = d.golem_devriye_hizi
			hedef = m.dunya(oda, d.devriye[devriye_i])
			if Vector2(u, v).distance_to(hedef) < 0.3:
				devriye_i = (devriye_i + 1) % d.devriye.size()
				hedef = m.dunya(oda, d.devriye[devriye_i])

	_yuru(dt, m, d)

func en_yakin_devriye(m: Mahzen, d: MahzenDenge) -> int:
	var en := 0
	var en_d := INF
	for i in d.devriye.size():
		var dd := Vector2(u, v).distance_to(m.dunya(oda, d.devriye[i]))
		if dd < en_d:
			en = i
			en_d = dd
	return en

func _yuru(dt: float, m: Mahzen, d: MahzenDenge) -> void:
	_yol_zaman -= dt
	# hedef belirgin degistiyse ya da kovalamada belli araliklarla yol yenilenir
	if hedef.distance_to(_yol_hedef) > 0.4 or (durum == "kovalama" and _yol_zaman <= 0.0):
		_yol = m.yol_bul(oda, Vector2(u, v), hedef)
		_yol_hedef = hedef
		_yol_zaman = d.golem_yol_yenileme
		_vardi = false
	etkin_hiz = hiz * (d.kalkan_hiz_carpani if yavas_kalan > 0.0 else 1.0)
	var kalan := etkin_hiz * dt
	var p := Vector2(u, v)
	var yeni := p
	while kalan > 0.0 and _yol.size() > 0:
		var fark := _yol[0] - yeni
		var l := fark.length()
		if l <= kalan:
			yeni = _yol[0]
			kalan -= l
			_yol.remove_at(0)
		else:
			yeni += fark / l * kalan
			kalan = 0.0
	if _yol.is_empty():
		_vardi = true
	var son := m.kaydir(oda, p, yeni - p, d.golem_yaricapi)
	var hareket := son - p
	u = son.x
	v = son.y
	if hareket.length() > 0.0005:
		yon = lerp_angle(yon, atan2(hareket.y, hareket.x), minf(1.0, dt * 8.0))
		var onceki := adim
		adim += hareket.length() * 2.2
		# her yarim adim dongusunde (ayak yere basinca) toz
		if floori(onceki / PI) != floori(adim / PI):
			adim_atti = true
	elif durum != "kukreme":
		adim = lerpf(adim, roundf(adim / PI) * PI, minf(1.0, dt * 6.0))
