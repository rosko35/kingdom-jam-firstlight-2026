class_name Engel
extends RefCounted

# Plan 2.4: yalnizca bu alti engel var.
enum Tur { ALEV_DUVARI, GAYZER, ATES_TOPU, KOPRU, KOR_YAGMURU, KIZGIN_ZEMIN }

# Ates topunun isittigi alan: merkezden yatay yaricap ve bu yukseklikten asagisi (m).
# (Eskiden isi_orani icinde sabit sayilardi; deger degismedi, kil payi da ayni alani kullanir.)
const TOP_YARICAP := 0.9
const TOP_YUKSEKLIK := 1.0
# Korun sovalyeye carptigi yaricap (m) (vurus ile ayni; tam zamaninda sondurme de kullanir)
const KOR_YARICAP := 1.0
# Ates topu ve kor halkasi sondurulunce buharin kapladigi yaricap (m) (yer tutucu kutu boyu)
const TOP_BUHAR := 0.8
const KOR_BUHAR := 1.3

var tur: int
var v: float          # serit boyunca merkez
var u: float          # serit icinde merkez (-4..4)
var en: float         # u ekseninde genislik
var boy: float        # v ekseninde uzunluk
var kimlik: int

# Iki serit birebir ayni olsun diye zamanlama PAYLASILIR.
var faz := 0.0
var top_u := 0.0      # ates topunun serit icindeki konumu
var top_yon := 1.0
var halka_sayac := 0
var halka_yeri := Vector2.ZERO

# Serite ozel durum (ruh kendi seridindekini sondurur)
var sonuk := [0.0, 0.0]
var kopru_sayac := [-1.0, -1.0]
var kopru_coktu := [false, false]
var halka_vurdu := [false, false]
var olay_serit := ["", ""]  # bu kare serit basina olan sey: "puskurme" / "cokme"

var _onceki_gayzer := [false, false]

func _init(p_tur: int, p_v: float, p_u := 0.0, p_en := 3.0, p_boy := 1.5, p_kimlik := 0) -> void:
	tur = p_tur
	v = p_v
	u = p_u
	en = p_en
	boy = p_boy
	kimlik = p_kimlik
	top_u = -p_en * 0.5

func guncelle(dt: float, d: Denge) -> void:
	faz += dt
	olay_serit = ["", ""]
	for i in 2:
		if sonuk[i] > 0.0:
			sonuk[i] = maxf(0.0, sonuk[i] - dt)
		if kopru_sayac[i] >= 0.0 and not kopru_coktu[i]:
			kopru_sayac[i] += dt
			if kopru_sayac[i] >= d.kopru_cokme_suresi:
				kopru_coktu[i] = true
				olay_serit[i] = "cokme"
		if tur == Tur.GAYZER:
			var puskuruyor := durum(i, d) > 0.75
			if puskuruyor and not _onceki_gayzer[i]:
				olay_serit[i] = "puskurme"
			_onceki_gayzer[i] = puskuruyor
	match tur:
		Tur.ATES_TOPU:
			top_u += top_yon * d.ates_topu_hizi * dt
			var sinir := en * 0.5
			if top_u > sinir:
				top_u = sinir
				top_yon = -1.0
			elif top_u < -sinir:
				top_u = -sinir
				top_yon = 1.0
		Tur.KOR_YAGMURU:
			var dongu := d.kor_uyari_suresi + d.kor_dusme_suresi + d.kor_bosluk
			var yeni := int(faz / dongu)
			if yeni != halka_sayac:
				halka_sayac = yeni
				halka_vurdu = [false, false]
				var r := RandomNumberGenerator.new()
				r.seed = hash("kor-%d-%d" % [kimlik, halka_sayac])
				halka_yeri = Vector2(
					r.randf_range(-en * 0.5, en * 0.5),
					r.randf_range(-boy * 0.5, boy * 0.5))

# Golgelendiriciye gidecek durum: 0 sonuk .. 1 tam etkin
func durum(serit: int, d: Denge) -> float:
	match tur:
		Tur.ALEV_DUVARI:
			if sonuk[serit] <= 0.0:
				return 1.0
			if sonuk[serit] <= d.yeniden_yanma_uyarisi:
				return 0.5     # yeniden yanma uyarisi
			return 0.0
		Tur.GAYZER:
			if sonuk[serit] > 0.0:
				return 0.0
			var dongu := d.gayzer_uyari + d.gayzer_puskurme + d.gayzer_bosluk
			var t := fmod(faz, dongu)
			if t < d.gayzer_uyari:
				return 0.5
			if t < d.gayzer_uyari + d.gayzer_puskurme:
				return 1.0
			return 0.0
		Tur.ATES_TOPU:
			return 0.0 if sonuk[serit] > 0.0 else 1.0
		Tur.KOPRU:
			if kopru_coktu[serit]:
				return 0.0
			if kopru_sayac[serit] >= 0.0:
				return 0.5
			return 1.0
		Tur.KOR_YAGMURU:
			var dongu2 := d.kor_uyari_suresi + d.kor_dusme_suresi + d.kor_bosluk
			var t2 := fmod(faz, dongu2)
			if sonuk[serit] > 0.0:
				return 0.0
			if t2 < d.kor_uyari_suresi:
				return 0.25 + 0.5 * (t2 / d.kor_uyari_suresi)    # halka daralir
			if t2 < d.kor_uyari_suresi + d.kor_dusme_suresi:
				return 1.0
			return 0.0
		Tur.KIZGIN_ZEMIN:
			return 1.0
	return 0.0

# Alev sutununun boyu ve tabani (m). 0 boy = yalnizca zemin.
func sutun(serit: int, d: Denge) -> Vector2:
	var dur := durum(serit, d)
	match tur:
		Tur.ALEV_DUVARI:
			return Vector2(2.3 if dur > 0.25 else 1.2, 0.0)
		Tur.GAYZER:
			return Vector2(4.6 if dur > 0.75 else 0.0, 0.0)
		Tur.ATES_TOPU:
			return Vector2(1.7 if dur > 0.5 else 0.0, 0.0)
		Tur.KOR_YAGMURU:
			return Vector2(1.5 if dur > 0.75 else 0.0, 0.0)
	return Vector2.ZERO

# Golgelendirici kutulari: [tur, umin, vmin, umax, vmax, durum, boy, taban, hedef]
func kutular(serit_u: float, serit: int, d: Denge, hedef := false) -> Array:
	var dur := durum(serit, d)
	var sut := sutun(serit, d)
	var h := 1.0 if hedef else 0.0
	var mu := serit_u + u
	match tur:
		Tur.ATES_TOPU:
			var r := 0.8
			return [[tur, serit_u + top_u - r, v - r, serit_u + top_u + r, v + r, dur, sut.x, sut.y, h]]
		Tur.KOR_YAGMURU:
			if dur <= 0.0:
				return []
			var yc := 1.3
			var hu := mu + halka_yeri.x
			var hv := v + halka_yeri.y
			return [[tur, hu - yc, hv - yc, hu + yc, hv + yc, dur, sut.x, sut.y, h]]
		_:
			return [[tur, mu - en * 0.5, v - boy * 0.5, mu + en * 0.5, v + boy * 0.5,
					dur, sut.x, sut.y, h]]

func _kutuda(serit_u: float, su: float, sv: float, pay := 0.0) -> bool:
	var mu := serit_u + u
	return absf(su - mu) <= en * 0.5 + pay and absf(sv - v) <= boy * 0.5 + pay

# Saniyede odun isisi (plan 2.2)
func isi_orani(serit: int, serit_u: float, su: float, sv: float, sz: float, d: Denge) -> float:
	var dur := durum(serit, d)
	match tur:
		Tur.ALEV_DUVARI:
			if dur >= 1.0 and _kutuda(serit_u, su, sv) and sz < 1.4:
				return d.alev_isinmasi
		Tur.GAYZER:
			if dur >= 1.0 and _kutuda(serit_u, su, sv):
				return d.alev_isinmasi
		Tur.ATES_TOPU:
			if dur >= 1.0:
				var mu := serit_u + top_u
				if Vector2(su - mu, sv - v).length() < TOP_YARICAP and sz < TOP_YUKSEKLIK:
					return d.alev_isinmasi
		Tur.KIZGIN_ZEMIN:
			if dur > 0.0 and _kutuda(serit_u, su, sv) and sz < 0.2:
				return d.kizgin_zemin_isinmasi
		_:
			pass
	return 0.0

# Tek seferlik vurus (kor). Dondurulen isi bir kez eklenir.
func vurus(serit: int, serit_u: float, su: float, sv: float, d: Denge) -> float:
	if tur != Tur.KOR_YAGMURU or halka_vurdu[serit] or sonuk[serit] > 0.0:
		return 0.0
	var dongu := d.kor_uyari_suresi + d.kor_dusme_suresi + d.kor_bosluk
	var t := fmod(faz, dongu)
	if t < d.kor_uyari_suresi or t > d.kor_uyari_suresi + d.kor_dusme_suresi:
		return 0.0
	halka_vurdu[serit] = true
	var hu := serit_u + u + halka_yeri.x
	var hv := v + halka_yeri.y
	if Vector2(su - hu, sv - hv).length() < KOR_YARICAP:
		return d.kor_carpma_isisi
	return 0.0

# Bu noktada zemin var mi? (coken kopru / bosluk)
func bosluk_mu(serit: int, serit_u: float, su: float, sv: float) -> bool:
	return tur == Tur.KOPRU and kopru_coktu[serit] and _kutuda(serit_u, su, sv)

func koprude_mi(serit: int, serit_u: float, su: float, sv: float) -> bool:
	return tur == Tur.KOPRU and not kopru_coktu[serit] and _kutuda(serit_u, su, sv)

# Ruhun sondurmesi (plan 2.3). Kopru sondurulemez.
func sondurulebilir(serit: int, d: Denge) -> bool:
	if tur == Tur.KOPRU or tur == Tur.KIZGIN_ZEMIN:
		return false
	return durum(serit, d) > 0.0

func sondur(serit: int, d: Denge) -> void:
	match tur:
		Tur.GAYZER:
			var dongu := d.gayzer_uyari + d.gayzer_puskurme + d.gayzer_bosluk
			sonuk[serit] = dongu - fmod(faz, dongu) + 0.01   # bir dongu atlar
		_:
			sonuk[serit] = d.sondurme_suresi

# Ruhun sondurme menzili icin hedef nokta
func yakin_nokta(serit_u: float, su: float, sv: float) -> Vector2:
	if tur == Tur.ATES_TOPU:
		return Vector2(serit_u + top_u, v)
	if tur == Tur.KOR_YAGMURU:
		return Vector2(serit_u + u + halka_yeri.x, v + halka_yeri.y)
	var mu := serit_u + u
	return Vector2(clampf(su, mu - en * 0.5, mu + en * 0.5), clampf(sv, v - boy * 0.5, v + boy * 0.5))

# --- His eklemeleri (13 Aralik, Emre karari) ---

# Kutunun icinde mi (merkez noktasi; alev duvari ve gayzerin "degme" testi isi_orani ile ayni)
func kutuda(serit_u: float, su: float, sv: float) -> bool:
	return _kutuda(serit_u, su, sv)

# Sondurulen alevin yerinde kalan buharin kapladigi alan (u, v; dunya metresi).
func buhar_bolgesi(serit_u: float) -> Rect2:
	match tur:
		Tur.ATES_TOPU:
			return Rect2(serit_u + top_u - TOP_BUHAR, v - TOP_BUHAR, TOP_BUHAR * 2.0, TOP_BUHAR * 2.0)
		Tur.KOR_YAGMURU:
			var hu := serit_u + u + halka_yeri.x
			var hv := v + halka_yeri.y
			return Rect2(hu - KOR_BUHAR, hv - KOR_BUHAR, KOR_BUHAR * 2.0, KOR_BUHAR * 2.0)
	return Rect2(serit_u + u - en * 0.5, v - boy * 0.5, en, boy)

# Bu noktada alevin tehlike alaninda mi (geometri; alevin o an yanip yanmadigina bakmaz).
# dt_ileri: ates topu bu kadar saniye sonraki konumuyla (yansimadan, serit sinirinda durur) sinanir.
func _tehlike_alaninda(serit_u: float, p: Vector2, dt_ileri: float, d: Denge) -> bool:
	match tur:
		Tur.ALEV_DUVARI, Tur.GAYZER:
			return _kutuda(serit_u, p.x, p.y)
		Tur.ATES_TOPU:
			var bu := clampf(top_u + top_yon * d.ates_topu_hizi * dt_ileri, -en * 0.5, en * 0.5)
			return Vector2(p.x - (serit_u + bu), p.y - v).length() < TOP_YARICAP
		Tur.KOR_YAGMURU:
			return Vector2(p.x - (serit_u + u + halka_yeri.x), p.y - (v + halka_yeri.y)).length() < KOR_YARICAP
	return false

# Tam zamaninda sondurme: sovalye su an alanin DISINDA ve mevcut hiziyla 'sure' sn icinde alana
# girecek mi? (Duz cizgi tahmini, 8 ornek.)
func girecek_mi(serit_u: float, p: Vector2, hiz: Vector2, sure: float, d: Denge) -> bool:
	if hiz.length() < 0.01 or _tehlike_alaninda(serit_u, p, 0.0, d):
		return false
	const N := 8
	for i in N:
		var t := sure * float(i + 1) / float(N)
		if _tehlike_alaninda(serit_u, p + hiz * t, t, d):
			return true
	return false

# Ates topunun su anki merkezi (u, v; dunya)
func top_merkezi(serit_u: float) -> Vector2:
	return Vector2(serit_u + top_u, v)
