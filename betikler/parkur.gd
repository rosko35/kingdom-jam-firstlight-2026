class_name Parkur
extends RefCounted

# Plan 2.6 / Asama 3: parkur 3 bolum, iki serit BIREBIR ayni.
# Engel dizimi burada; zamanlama paylasilir, yalnizca sondurme/cokme serite ozeldir.
# (Bu dizim D'nin isi; buradaki siralama baslangic dizimidir.)

var denge: Denge
var engeller: Array = []
var sunaklar := [80.0, 160.0, 240.0]
var sunak_yandi := [[false, false, false], [false, false, false]]
var serit_u := [-6.0, 6.0]
# Buhar sicramasi (13 Aralik, Emre karari): sondurulen alevin yerinde kalan buhar.
# Her biri {serit, alan: Rect2 (u, v), kalan, alindi}. Yalnizca o seridin sovalyesi bir kez alir.
var buharlar: Array = []

const T := Engel.Tur

func _init(d: Denge) -> void:
	denge = d
	serit_u = [-(d.serit_genisligi + d.serit_ayirici_genisligi) * 0.5,
			(d.serit_genisligi + d.serit_ayirici_genisligi) * 0.5]
	sunaklar = []
	for i in d.bolum_sayisi:
		sunaklar.append(d.parkur_uzunlugu * float(i + 1) / float(d.bolum_sayisi))
	sunak_yandi = [[], []]
	for s in 2:
		for i in sunaklar.size():
			sunak_yandi[s].append(false)
	_diz()

func _ekle(tur: int, v: float, u := 0.0, en := 3.0, boy := 1.5) -> void:
	engeller.append(Engel.new(tur, v, u, en, boy, engeller.size()))

func _diz() -> void:
	# 1. bolum: ogretir, yeni engeller tek tek; aralarina ogrenilmis alev duvari
	_ekle(T.ALEV_DUVARI, 12.0, -2.0, 4.0, 3.0)
	_ekle(T.KIZGIN_ZEMIN, 24.0, 0.0, 8.0, 5.0)
	_ekle(T.GAYZER, 36.0, 0.0, 2.2, 2.2)
	_ekle(T.ALEV_DUVARI, 42.0, -1.0, 6.0, 3.0)      # saga it
	_ekle(T.ATES_TOPU, 48.0, 0.0, 7.0, 1.6)
	_ekle(T.ALEV_DUVARI, 54.0, 1.0, 6.0, 3.0)       # sola it
	_ekle(T.KOPRU, 60.0, 0.0, 8.0, 5.0)
	_ekle(T.ALEV_DUVARI, 66.0, 0.0, 3.0, 3.0)       # ortayi kapat, yandan dolas
	_ekle(T.KOR_YAGMURU, 72.0, 0.0, 7.0, 6.0)
	_ekle(T.KIZGIN_ZEMIN, 76.0, 0.0, 8.0, 5.0)    # sunaga sicak varilsin

	# 2. bolum: birlestirir (sunak 80 m'de; 86 m'deki duvar bu bolume ait)
	_ekle(T.ALEV_DUVARI, 86.0, -1.0, 6.0, 3.0)
	_ekle(T.ALEV_DUVARI, 92.0, 1.0, 6.0, 3.0)
	_ekle(T.GAYZER, 96.0, -2.4, 2.2, 2.2)
	_ekle(T.KIZGIN_ZEMIN, 106.0, 0.0, 8.0, 6.0)
	_ekle(T.ATES_TOPU, 107.0, 0.0, 7.0, 1.6)
	_ekle(T.ALEV_DUVARI, 112.0, -1.0, 6.0, 3.0)
	_ekle(T.KOPRU, 118.0, 0.0, 8.0, 5.0)
	_ekle(T.ALEV_DUVARI, 124.0, 1.0, 6.0, 3.0)
	_ekle(T.KOR_YAGMURU, 128.0, 0.0, 7.0, 6.0)
	_ekle(T.KIZGIN_ZEMIN, 132.0, 0.0, 8.0, 5.0)
	_ekle(T.GAYZER, 136.0, -2.2, 2.2, 2.2)
	_ekle(T.GAYZER, 139.0, 2.2, 2.2, 2.2)
	_ekle(T.ALEV_DUVARI, 142.0, 0.0, 3.0, 3.0)
	# Eski hali (Emir'in): iki yan duvar, ortada gecit
	#	_ekle(T.ALEV_DUVARI, 148.0, -2.6, 2.8, 3.0)
	#	_ekle(T.ALEV_DUVARI, 148.0, 2.6, 2.8, 3.0)
	# Emir'e haber verilecek, itiraz ederse geri alinir (Denetim #01, karar 15)
	_ekle(T.ALEV_DUVARI, 148.0, 1.0, 6.0, 3.0)      # tek 'ite' duvar (-2..+4): orta gecit yok (plan 2.10)
	_ekle(T.KIZGIN_ZEMIN, 154.0, 0.0, 8.0, 5.0)

	# 3. bolum: sikistirir
	_ekle(T.KIZGIN_ZEMIN, 168.0, 0.0, 8.0, 7.0)
	_ekle(T.ATES_TOPU, 169.0, 0.0, 7.0, 1.6)
	_ekle(T.ALEV_DUVARI, 174.0, 1.0, 6.0, 3.0)
	_ekle(T.GAYZER, 178.0, -2.4, 2.2, 2.2)
	_ekle(T.GAYZER, 180.5, 2.4, 2.2, 2.2)
	_ekle(T.KIZGIN_ZEMIN, 184.0, 0.0, 8.0, 5.0)
	_ekle(T.KOPRU, 188.0, 0.0, 8.0, 5.0)
	_ekle(T.ALEV_DUVARI, 194.0, -1.0, 6.0, 3.0)
	_ekle(T.ALEV_DUVARI, 198.0, -2.0, 4.0, 3.0)
	_ekle(T.KOR_YAGMURU, 202.0, 0.0, 7.0, 7.0)
	_ekle(T.KIZGIN_ZEMIN, 206.0, 0.0, 8.0, 6.0)
	_ekle(T.ATES_TOPU, 212.0, 0.0, 7.0, 1.6)
	_ekle(T.ALEV_DUVARI, 214.0, 1.0, 6.0, 3.0)
	_ekle(T.ALEV_DUVARI, 218.0, 0.0, 3.0, 3.0)
	_ekle(T.KIZGIN_ZEMIN, 222.0, 0.0, 8.0, 6.0)
	_ekle(T.GAYZER, 224.0, 0.0, 2.2, 2.2)
	_ekle(T.KIZGIN_ZEMIN, 228.0, 0.0, 8.0, 5.0)
	_ekle(T.ALEV_DUVARI, 232.0, -1.0, 6.0, 3.0)
	_ekle(T.GAYZER, 234.0, 2.4, 2.2, 2.2)

func guncelle(dt: float) -> void:
	for e in engeller:
		e.guncelle(dt, denge)
	for b in buharlar:
		b["kalan"] -= dt
	buharlar = buharlar.filter(func(b: Dictionary) -> bool: return b["kalan"] > 0.0)

func buhar_ekle(serit: int, alan: Rect2, sure: float) -> void:
	if sure > 0.0:
		buharlar.append({"serit": serit, "alan": alan, "kalan": sure, "alindi": false})

# Sovalye (u, v) seridindeki alinmamis bir buharin icindeyse buhari alir (bir kez) ve true doner.
func buhar_al(serit: int, u: float, v: float) -> bool:
	for b in buharlar:
		if b["serit"] == serit and not b["alindi"] and (b["alan"] as Rect2).has_point(Vector2(u, v)):
			b["alindi"] = true
			return true
	return false

func isi_orani(serit: int, u: float, v: float, z: float) -> float:
	var t := 0.0
	for e in engeller:
		t += e.isi_orani(serit, serit_u[serit], u, v, z, denge)
	return t

func vurus_isisi(serit: int, u: float, v: float) -> float:
	var t := 0.0
	for e in engeller:
		t += e.vurus(serit, serit_u[serit], u, v, denge)
	return t

func bosluk_mu(serit: int, u: float, v: float) -> bool:
	for e in engeller:
		if e.bosluk_mu(serit, serit_u[serit], u, v):
			return true
	return false

func kopruye_bas(serit: int, u: float, v: float) -> bool:
	var basti := false
	for e in engeller:
		if e.koprude_mi(serit, serit_u[serit], u, v):
			if e.kopru_sayac[serit] < 0.0:
				e.kopru_sayac[serit] = 0.0
			basti = true
	return basti

# Ruhun menzilindeki en yakin sondurulebilir engel
func en_yakin_sondurulebilir(serit: int, u: float, v: float, menzil: float) -> Engel:
	var en_iyi: Engel = null
	var en_kisa := menzil
	for e in engeller:
		if not e.sondurulebilir(serit, denge):
			continue
		var p: Vector2 = e.yakin_nokta(serit_u[serit], u, v)
		var mesafe := Vector2(u - p.x, v - p.y).length()
		if mesafe < en_kisa:
			en_kisa = mesafe
			en_iyi = e
	return en_iyi

# Sovalye sunaktan gecti mi? Gectiyse indeksini dondurur, yoksa -1.
func sunak_gecildi(serit: int, onceki_v: float, v: float) -> int:
	for i in sunaklar.size():
		if not sunak_yandi[serit][i] and onceki_v < sunaklar[i] and v >= sunaklar[i]:
			sunak_yandi[serit][i] = true
			return i
	return -1

# Golgelendirici veri dokusu icin gorunur kutular.
# hedefler[serit] = ruhun o an nisan aldigi engel (isaretlenir).
func gorunur_kutular(v_merkez: float, hedefler: Array, menzil: float) -> Array:
	var liste := []
	for serit in 2:
		for i in sunaklar.size():
			var sv: float = sunaklar[i]
			if absf(sv - v_merkez) <= menzil:
				var yaniyor: bool = sunak_yandi[serit][i]
				liste.append([6, serit_u[serit] - 3.2, sv - 1.0, serit_u[serit] + 3.2, sv + 1.0,
						1.0 if yaniyor else 0.0, 2.2 if yaniyor else 0.0, 0.9, 0.0])
		for e in engeller:
			if absf(e.v - v_merkez) > menzil:
				continue
			for k in e.kutular(serit_u[serit], serit, denge, hedefler[serit] == e):
				liste.append(k)
	return liste
