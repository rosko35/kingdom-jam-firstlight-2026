class_name DansDizisi
extends RefCounted

# Olum Dansi nota dizisi: tohumlu uretilir (ayni tohum = ayni dizi). Iki rol (0 sovalye, 1 ruh) icin
# AYRI akis; iki takim AYNI iki akisi alir (takim karari: mavi sovalye = kirmizi sovalye, adil).
# Nota: {id, t, tuslar, tur ("tek" / "kombo" / "tutma" / "esli" / "final"), bitis (tutma), esli (sira),
#        figur (0 dondurme, 1 kaldirma, 2 egilme), asama}
# Notalar vuruslara (ya da 3. asamada yarim vuruslara) oturur. Calinabilirlik: ayni oyuncuya ardisik iki
# nota arasi en az en_kisa_aralik, ayni tus tekrari en az ayni_tus_araligi (denge).
# Yalniz dort tus (a Carpi, b Kare, daire, ucgen). Kombolar ve tutarken notalari yalniz komsu tuslar
# (denge.kombo_ciftleri); 3. asamada yarim vurustaki nota ayni ya da komsu tus.

var vuruslar := PackedFloat32Array()   # vurus zamanlari (sn, dansin basindan)
var akislar: Array = [[], []]          # rol -> nota listesi (zamana gore sirali)
var final_t := 0.0
var esli_t: Array = []                 # esli figur notalarinin zamanlari
var tohum := 0

static func uret(d: DansDenge, p_tohum: int) -> DansDizisi:
	var z := DansDizisi.new()
	z.tohum = p_tohum
	z._vuruslari_kur(d)
	z.final_t = z.vuruslar[z._en_yakin_vurus(d.tur_suresi)]
	z._esli_kur(d)
	for rol in 2:
		z.akislar[rol] = z._akis_uret(d, rol)
	z._ortak_isaretle()
	return z

# 12 Aralik Ali karari 2: bir takimin sovalye ve ruh akisinda AYNI t'ye dusen tek / kombo / tutma notalari
# n["ortak"] = true alir (bag bonusu bunlarla dolar). Esli ve final notalari haric. Yalniz isaret eklenir:
# dizi uretimi (t, tuslar, tur) degismez; ortak olmayan notada anahtar hic yoktur (n.get("ortak", false)).
func _ortak_isaretle() -> void:
	var tur_ok := ["tek", "kombo", "tutma"]
	var ruh_t := {}
	for n in akislar[1]:
		if tur_ok.has(n["tur"]):
			ruh_t[snappedf(float(n["t"]), 0.0001)] = n
	for n in akislar[0]:
		if not tur_ok.has(n["tur"]):
			continue
		var anahtar := snappedf(float(n["t"]), 0.0001)
		if ruh_t.has(anahtar):
			n["ortak"] = true
			ruh_t[anahtar]["ortak"] = true

func _vuruslari_kur(d: DansDenge) -> void:
	vuruslar.clear()
	var t := 0.0
	while t <= d.tur_suresi + d.final_poz_suresi + 6.0:
		vuruslar.append(t)
		t += 60.0 / d.bpm(t)

func _en_yakin_vurus(t: float) -> int:
	var en := 0
	for i in vuruslar.size():
		if absf(vuruslar[i] - t) < absf(vuruslar[en] - t):
			en = i
	return en

# Kesirli vurus sirasinin zamani (yarim vuruslar iki vurusun ortasi)
func vurus_zamani(k: float) -> float:
	var i := clampi(floori(k), 0, vuruslar.size() - 2)
	return lerpf(vuruslar[i], vuruslar[i + 1], k - i)

# Zamanin kesirli vurus konumu (bekleme salinimi ve metronom icin)
func vurus_konumu(t: float) -> float:
	if t <= 0.0:
		return t * vuruslar[1] if vuruslar.size() > 1 else 0.0
	var lo := 0
	var hi := vuruslar.size() - 1
	if t >= vuruslar[hi]:
		return float(hi)
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if vuruslar[m] <= t:
			lo = m
		else:
			hi = m
	return lo + (t - vuruslar[lo]) / maxf(vuruslar[lo + 1] - vuruslar[lo], 0.0001)

func _esli_kur(d: DansDenge) -> void:
	esli_t.clear()
	for e in d.esli_zamanlari:
		var k := maxi(_en_yakin_vurus(e), d.ilk_nota_vurusu)
		var t := vuruslar[k]
		if t < final_t - d.final_bosluk - d.esli_bosluk:
			esli_t.append(t)

func _esli_yakin(t: float, pay: float) -> bool:
	for e in esli_t:
		if absf(t - e) < pay:
			return true
	return false

# Bir araligin icinde esli nota var mi (tutmalar esli figuru kesmesin)
func _esli_aralikta(a: float, b: float, pay: float) -> bool:
	for e in esli_t:
		if e > a - pay and e < b + pay:
			return true
	return false

func _akis_uret(d: DansDenge, rol: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tohum * 7919 + rol * 104729 + 17)
	var liste: Array = []
	var son_bas := -99.0
	var son_tus := ""
	var tutma := {}
	var son_sinir := final_t - d.final_bosluk
	var k := float(d.ilk_nota_vurusu)
	while true:
		var t := vurus_zamani(k)
		if t > son_sinir:
			break
		var asama := d.asama(t)
		var adim: float = d.yuva_adimi[asama - 1]
		var yarim := absf(k - roundf(k)) > 0.01
		if yarim and adim >= 1.0:
			k = ceilf(k)          # yarim vurustan tam vurus asamasina girildi
			continue
		k += adim
		# yarim vurustaki nota yalniz ayni tus ya da komsu tus (VARSAYIM, denge.yarim_vurus_komsu)
		var kisitli := yarim and d.yarim_vurus_komsu and son_tus != ""
		# rastgele sayilar her yuvada ayni sirayla cekilir (tekrarlanabilirlik)
		var r_dolu := rng.randf()
		var r_tur := rng.randf()
		var r_tus := rng.randi()
		var r_tus2 := rng.randi()
		var r_boy := rng.randf()
		if r_dolu >= d.yuva_doluluk[asama - 1]:
			continue
		if _esli_yakin(t, d.esli_bosluk):
			continue
		if t - son_bas < d.en_kisa_aralik - 0.0001:
			continue
		var tuslar := d.asama_tuslari(asama)
		var tutma_icinde := not tutma.is_empty() and t < float(tutma["bitis"]) + d.tutma_sonrasi_aralik
		if tutma_icinde:
			# 3. asama: tutarken baska (yuz) tus gelebilir; tutmanin basina ve sonuna cok yakin degil
			if asama < 3 or t > float(tutma["bitis"]) - d.en_kisa_aralik or t - float(tutma["t"]) < d.en_kisa_aralik:
				continue
			if r_tur >= d.tutarken_nota_olasiligi:
				continue
			# tutulan tusa komsu bir tus (ayni basparmak kayarak basabilir; VARSAYIM)
			var secim := []
			for tu in tuslar:
				if tu != tutma["tuslar"][0] and d.komsu(tu, tutma["tuslar"][0]) \
						and not (tu == son_tus and t - son_bas < d.ayni_tus_araligi) \
						and not (kisitli and tu != son_tus and not d.komsu(tu, son_tus)):
					secim.append(tu)
			if secim.is_empty():
				continue
			var tus: String = secim[r_tus % secim.size()]
			liste.append({"t": t, "tuslar": [tus], "tur": "tek", "asama": asama, "tutarken": true})
			son_bas = t
			son_tus = tus
			continue
		# tur secimi
		var tur := "tek"
		var bitis := t
		if r_tur < d.tutma_olasiligi[asama - 1]:
			var boy := lerpf(d.tutma_vurus[0], d.tutma_vurus[1], r_boy)
			bitis = vurus_zamani(k - adim + roundf(boy))
			if bitis < son_sinir - d.tutma_sonrasi_aralik and not _esli_aralikta(t, bitis + d.tutma_sonrasi_aralik, d.esli_bosluk):
				tur = "tutma"
			else:
				bitis = t
		elif asama >= 3 and r_tur < d.tutma_olasiligi[asama - 1] + d.kombo_olasiligi:
			tur = "kombo"
		var izinli := func(tu: String) -> bool:
			if tu == son_tus and t - son_bas < d.ayni_tus_araligi:
				return false
			if kisitli and tu != son_tus and not d.komsu(tu, son_tus):
				return false
			return true
		var nota := {"t": t, "tuslar": [], "tur": tur, "asama": asama}
		if tur == "kombo":
			# yalniz izinli komsu ciftler (iki tus da asamada ve calinabilir)
			var ciftler := []
			for c in d.kombo_ciftleri:
				if tuslar.has(c[0]) and tuslar.has(c[1]) and izinli.call(c[0]) and izinli.call(c[1]):
					ciftler.append(c)
			if ciftler.is_empty():
				tur = "tek"
				nota["tur"] = "tek"
			else:
				var c2: Array = ciftler[r_tus2 % ciftler.size()]
				nota["tuslar"] = [c2[0], c2[1]]
		if tur != "kombo":
			var secim2 := []
			for tu in tuslar:
				if izinli.call(tu):
					secim2.append(tu)
			if secim2.is_empty():
				continue
			nota["tuslar"] = [secim2[r_tus % secim2.size()]]
		var tus1: String = nota["tuslar"][0]
		if tur == "tutma":
			nota["bitis"] = bitis
			tutma = nota
		liste.append(nota)
		son_bas = t
		son_tus = tus1
	# esli figur notalari (iki esin akisinda ayni anda, birbirine bagli)
	for i in esli_t.size():
		var et: float = esli_t[i]
		var yuz := d.asama_tuslari(d.asama(et))
		var tus3: String = yuz[rng.randi() % yuz.size()]
		liste.append({"t": et, "tuslar": [tus3], "tur": "esli", "esli": i, "figur": i % 3, "asama": d.asama(et)})
	# final: dort oyuncuya ayni anda tek buyuk nota
	liste.append({"t": final_t, "tuslar": [d.final_tus], "tur": "final", "asama": 3})
	liste.sort_custom(func(x, y): return x["t"] < y["t"])
	for i in liste.size():
		liste[i]["id"] = i
	return liste

# Bir oyuncunun kendi kopyasi (isabet durumu oyuncuda tutulur; dizi degismez)
func akis_kopyasi(rol: int) -> Array:
	return akislar[rol].duplicate(true)

# Iki tusun ayni anda basilmasi gereken notalar dahil, bir akistaki tum tus adlari
static func tus_metni(tuslar: Array) -> String:
	return "+".join(tuslar)
