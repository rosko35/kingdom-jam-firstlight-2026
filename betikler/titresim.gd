class_name Titresim
extends RefCounted

# Plan 9.7: surekli kol titresimleri. Tek seferlik kisa vuruslar (atilma, inis, sondurme...)
# sovalye.gd / ruh.gd icinde kalir; burasi yalnizca suren titresimleri yonetir:
# - Odun tutustu: sovalye VE ruh kolu guclu, kesik kesik (acik / kapali), tutusma boyunca.
#   Kurtarilinca ya da odun yaninca kesilir.
# - Lav yakin: sovalye kolu dusuk, mesafe azaldikca artan.
# Yanan / bitiren takimin kollari ve duraklatilmis oyun titremez (Girdi.titresim_acik).
# Oyun dugumu her kare guncelle()'yi cagirir (gercek zamanla; kisa duraksamada da surer).

# Bu kare istenen titresim, girdi indeksi -> [zayif, guclu, kaynak] (test ve hata ayiklama icin).
var son_istek := {}
# Kola en son gonderilen surekli titresim, girdi indeksi -> [zayif, guclu, kalan_sure]
var _gonderilen := {}

func guncelle(dt: float, oyun: Node) -> void:
	var d: Denge = oyun.denge
	var istekler := {}
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		var acik: bool = oyun.durum == "oyun" and not oyun.duraklatildi and not s.yandi and not s.bitirdi
		for i in [t * 2, t * 2 + 1]:
			var g: Girdi = oyun.girdiler[i]
			if g.titresim_acik and not acik:
				g.titresimi_durdur()
				_gonderilen.erase(i)
			g.titresim_acik = acik
		if not acik:
			continue
		if s.tutustu:
			# kesik kesik: ilk aralik acik, sonra kapali, ...
			var gecen: float = d.tutusma_suresi - s.tutusma_kalan
			var acik_aralik := int(floorf(gecen / d.titresim_tutusma_araligi)) % 2 == 0
			var ist := [d.titresim_tutusma_zayif, d.titresim_tutusma_guclu, "tutusma"]
			if not acik_aralik:
				ist = [0.0, 0.0, "tutusma_ara"]
			istekler[t * 2] = ist
			istekler[t * 2 + 1] = ist
		elif oyun.zaman >= d.lav_gecikmesi:
			var uzak: float = s.v - oyun.lav_v
			if uzak < d.titresim_lav_mesafesi:
				var k := 1.0 - maxf(uzak, 0.0) / d.titresim_lav_mesafesi
				istekler[t * 2] = [lerpf(d.titresim_lav_zayif_az, d.titresim_lav_zayif_cok, k),
						d.titresim_lav_guclu_cok * k, "lav"]

	son_istek = istekler
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		var eski = _gonderilen.get(i)
		if not istekler.has(i):
			if eski != null:
				g.titresimi_durdur()
				_gonderilen.erase(i)
			continue
		var ist: Array = istekler[i]
		if ist[0] <= 0.0 and ist[1] <= 0.0:
			if eski != null:
				g.titresimi_durdur()
				_gonderilen.erase(i)
			continue
		var yeniden: bool = eski == null or absf(eski[0] - ist[0]) > 0.02 \
				or absf(eski[1] - ist[1]) > 0.02 or eski[2] <= dt * 2.0
		if yeniden:
			g.titret(ist[0], ist[1], d.titresim_yenileme)
			_gonderilen[i] = [ist[0], ist[1], d.titresim_yenileme]
		else:
			eski[2] -= dt

# Tur sifirlanirken ya da sahne kapanirken
func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	_gonderilen.clear()
	son_istek = {}
