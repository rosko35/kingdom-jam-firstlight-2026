class_name Golem
extends RefCounted

# Golge Mahzeni golemi: her odada bir tane; oldurulemez, sagir, isiga duyarli.
# devriye   : sabit rotada yavas yurur.
# kovalama  : odasindaki en buyuk isik fark esigini asinca ona kosar; hiz isikla artar.
#             Sahte kivilcim en guclu isik sayilir (en yuksek hiz).
# arama     : isik esigin altina inince son gordugu yere gider, bekler, devriyeye doner.
# kukreme   : sovalyeyi yakaladiktan sonra yerinde bekler; bitince ARAMAYA DEGIL devriyeye doner
#             (K3: ayni sovalyeye hemen geri kosmaz). Sovalyenin korumasi bitene kadar
#             (sersem + koruma - kukreme = 2,5 sn) kendi takiminin ruh isigini yok sayar;
#             kivilcim her zaman ceker.
# K2: yalnizca KENDI takiminin ruh isigina ve her kivilcima tepki verir; rakip ruhun isigi
#     bu golemi cekmez (isik hesabi degismez: rakip isik muhurleri aydinlatmaya devam eder, K9).
# Ali karari (12 Aralik, oyun testi): golemin odagi daima SOVALYEDIR. Isik golemi uyandirir ve
#     cagirir; ama uyanik golem (kovalama/arama) kendi sovalyesini bir isikta (kendi ruhunun
#     isigi ya da kivilcim) gorurse isiga/ruha degil dogrudan sovalyeye kosar. Boylece ruh bir
#     kosede buyuk isik yakip golemi oyalayamaz. Sakin penceresinde (K3) sovalye hedef alinmaz.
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
var _sakin_kalan := 0.0         # K3: kendi takim isigini yok sayma suresi (sn)
var bekle_kalan := 0.0
var devriye_i := 0
var hedef := Vector2.ZERO
var son_gorulen := Vector2.ZERO
var hedef_kivilcim := false
var hedef_yaricap := 0.0
var hedef_sovalye := false      # bu kare isiktaki sovalyeye kosuyor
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
	_sakin_kalan = d.golem_kukreme_sonrasi_sakin
	_yol.clear()

# Odadaki isiklardan fark esigini asan en gucluyu secer; yoksa {}.
# Kivilcim en guclu sayilir (esitlikte de kazanir); esitlikte yakin olan.
func en_guclu_isik(isiklar: Array, d: MahzenDenge) -> Dictionary:
	var en := {}
	var en_r := -INF
	var en_kv := false
	var en_uzak := INF
	for i in isiklar:
		var r: float = i["r"]
		var kv: bool = i.get("kivilcim", false)
		if not kv and int(i.get("takim", oda)) != oda:
			continue
		if not kv and _sakin_kalan > 0.0:
			continue
		if r <= d.golem_fark_esigi:
			continue
		var uz := Vector2(i["u"] - u, i["v"] - v).length()
		# once kivilcim (kivilcim > kivilcim degil), sonra yaricap, sonra yakinlik
		var daha_iyi: bool
		if kv != en_kv:
			daha_iyi = kv
		else:
			daha_iyi = r > en_r + 0.0001 or (absf(r - en_r) <= 0.0001 and uz < en_uzak)
		if daha_iyi:
			en = i
			en_r = r
			en_kv = kv
			en_uzak = uz
	return en

# Sovalye golemin gorebilecegi bir isikta mi? Yalnizca kendi takim ruhunun isigi ve kivilcimlar
# sayilir (rakip ruhun isigi golemi yonlendirmez, K2). Varsayim: kivilcim da sovalyeyi gosterir.
func sovalye_gorunur(isiklar: Array, s: Vector2) -> bool:
	if not is_finite(s.x) or _sakin_kalan > 0.0:
		return false
	var gorulen := []
	for i in isiklar:
		if i.get("kivilcim", false) or int(i.get("takim", oda)) == oda:
			gorulen.append(i)
	return Mahzen.isik_seviyesi(gorulen, s.x, s.y) > 0.0

func kovalama_hizi(r: float, kivilcim: bool, d: MahzenDenge) -> float:
	if kivilcim:
		return d.golem_en_yuksek_hiz
	var k := clampf((r - d.golem_fark_esigi) / maxf(d.isik_en_buyuk - d.golem_fark_esigi, 0.001), 0.0, 1.0)
	return lerpf(d.golem_esik_hizi, d.golem_en_yuksek_hiz, k)

# sovalye: yakalanabilir sovalyenin konumu; yoksa INF (hedef alinmaz).
func guncelle(dt: float, m: Mahzen, d: MahzenDenge, isiklar: Array, oyun_acik: bool,
		sovalye := Vector2(INF, INF)) -> void:
	fark_etti = false
	hedef_sovalye = false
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
			durum = "devriye"
			devriyeye_dondu = true
			devriye_i = en_yakin_devriye(m, d)
			hedef = m.dunya(oda, d.devriye[devriye_i])
			son_gorulen = Vector2(u, v)
			bekle_kalan = 0.0
		else:
			return

	_sakin_kalan = maxf(0.0, _sakin_kalan - dt)   # kukreme bitince akar: 2,0 + 2,5 = 4,5 sn (sersem + koruma)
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
	# Ali karari: uyanik golem isikta gordugu sovalyeye kosar (ruha/isiga degil).
	if (durum == "kovalama" or durum == "arama") and sovalye_gorunur(isiklar, sovalye):
		if durum != "kovalama":
			fark_etti = true
		durum = "kovalama"
		hedef = sovalye
		son_gorulen = sovalye
		hedef_sovalye = true
		if isik.is_empty():
			hiz = d.golem_esik_hizi
	elif isik.is_empty() and durum == "kovalama":
		durum = "arama"
		hedef = son_gorulen
		bekle_kalan = d.golem_arama_beklemesi
		hedef_kivilcim = false
		hedef_yaricap = 0.0

	match durum:
		"arama":
			hiz = d.golem_arama_hizi
			if _vardi or Vector2(u, v).distance_to(hedef) < d.golem_arama_varis:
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
			if Vector2(u, v).distance_to(hedef) < d.golem_devriye_varis:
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
	if hedef.distance_to(_yol_hedef) > d.golem_yol_hedef_esigi or (durum == "kovalama" and _yol_zaman <= 0.0):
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
		yon = lerp_angle(yon, atan2(hareket.y, hareket.x), minf(1.0, dt * d.golem_donus_hizi))
		var onceki := adim
		adim += hareket.length() * d.golem_adim_katsayisi
		# her yarim adim dongusunde (ayak yere basinca) toz
		if floori(onceki / PI) != floori(adim / PI):
			adim_atti = true
	elif durum != "kukreme":
		adim = lerpf(adim, roundf(adim / PI) * PI, minf(1.0, dt * d.golem_adim_oturma))
