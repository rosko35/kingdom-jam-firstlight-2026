class_name Titresim
extends RefCounted

# Plan 9.7: surekli kol titresimleri. Tek seferlik kisa vuruslar (atilma, inis, sondurme...)
# sovalye.gd / ruh.gd icinde kalir; burasi yalnizca suren titresimleri yonetir:
# - Odun tutustu: sovalye VE ruh kolu guclu, kesik kesik (acik / kapali), tutusma boyunca.
#   Kurtarilinca ya da odun yaninca kesilir.
# - Lav yakin: sovalye kolu dusuk, mesafe azaldikca artan.
# - Desenler (desen()): olum, kurtarma, sunak, bitis, yanma gibi olay vuruslari; adim listesi
#   Vector3(zayif, guclu, sure), (0,0,s) adimi aradir. Desen suren kolda surekli istekler (lav,
#   tutusma) ve "kapat" adimi atlanir; yanan / bitiren takim titremez kurali olum vurusundan
#   SONRA, yani desen bittikten sonra gecerli olur.
# Yanan / bitiren takimin kollari ve duraklatilmis oyun titremez (Girdi.titresim_acik).
# Oyun dugumu her kare guncelle()'yi cagirir (gercek zamanla; kisa duraksamada da surer).

# Bu kare istenen titresim, girdi indeksi -> [zayif, guclu, kaynak] (test ve hata ayiklama icin).
var son_istek := {}
# Kola en son gonderilen surekli titresim, girdi indeksi -> [zayif, guclu, kalan_sure]
var _gonderilen := {}
# Suren desenler: girdi indeksi -> {adimlar, i, kalan, ad}
var _desen := {}

# t takiminin verilen kollarina (0 sovalye, 1 ruh) desen baslatir; ayni koldaki eski desen biter.
func desen(oyun: Node, t: int, kollar: Array, adimlar: Array, ad: String) -> void:
	if adimlar.is_empty():
		return
	for k in kollar:
		var i: int = t * 2 + int(k)
		_desen[i] = {"adimlar": adimlar, "i": -1, "kalan": 0.0, "ad": ad}
		_gonderilen.erase(i)

# Desenleri gercek zamanla ilerletir (duraksamada da surer); adim baslayinca gonderir.
func _desenleri_ilerlet(dt: float, oyun: Node) -> void:
	if oyun.duraklatildi:
		_desen.clear()      # duraklatma titresimi keser (Girdi.titresim_acik zaten kapali)
		return
	var biten := []
	for i in _desen:
		var dz: Dictionary = _desen[i]
		var g: Girdi = oyun.girdiler[i]
		var kalan: float = dz["kalan"] - dt
		var adimlar: Array = dz["adimlar"]
		var n := 0
		while kalan <= 0.0 and n < 8:
			n += 1
			dz["i"] += 1
			if dz["i"] >= adimlar.size():
				biten.append(i)
				g.titresimi_durdur()
				break
			var a: Vector3 = adimlar[dz["i"]]
			if a.x <= 0.0 and a.y <= 0.0:
				g.titresimi_durdur()
			else:
				g.titret_zorla(a.x, a.y, a.z)
			son_istek[i] = [a.x, a.y, "olay:" + str(dz["ad"])]
			kalan += a.z
		dz["kalan"] = kalan
	for i in biten:
		_desen.erase(i)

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
	_desenleri_ilerlet(dt, oyun)
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		var eski = _gonderilen.get(i)
		if _desen.has(i):
			continue      # desen suren kolda surekli istek ve "kapat" atlanir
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
	_desen.clear()
	son_istek = {}
