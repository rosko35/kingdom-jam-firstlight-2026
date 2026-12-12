class_name KosuBot
extends Girdi

# Hayat Kosusu sahte oyuncusu (yalnizca test ve ekran goruntusu araci; oyunda kullanilmaz).
# Kosucu kipleri:
#   "kor"     : tuzaklara bakmadan kosar ve ziplar (tuzaksiz en iyi sure olcumu)
#   "akilli"  : onundeki kayanin tuzagi uyarida / etkinse kenarda bekler (yem: tuzagi bosa harcatir),
#               bulundugu kayanin tuzagi uyariya gecerse ileriye ya da geriye kacar
#   "dur"     : hic hareket etmez (ekran araci)
# Tuzakci kipleri:
#   "yok"     : durur
#   "akilli"  : rakip kosucunun girecegi kayanin dugmesine ucar, kosucu yaklasinca basar; dusen esini
#               yakalar
#   "surekli" : menzile giren her hazir dugmeye hemen basar (test: imkansiz nokta yok mu)
#   "yardimci": yalnizca kendi esinin yaninda ucar, onundeki tuzagi kilitler ve duserse yakalar

var oyun: Node = null
var oyuncu := 0          # 0..3 (cift: tuzakci, tek: kosucu)
var kip := "akilli"
var catal_tercih := ""   # "sol" / "sag" / "" (guvenli olani secer)
var _hedef_kaya := -1
var _bas_iste := false
var _atil_iste := false
var _kac := 0            # 0 yok, 1 ileri, -1 geri
var _atla := false       # tehditli kayanin ustunden ziplama + atilmayla atla
var _bekle_t := 0.0
var _sabir := 1.2        # hazir tuzagin onunde en cok bu kadar bekler
var _onceki_hedef := -1
var zamanlama_hatasi := 0.3   # tuzakci: basma aninin rastgele sapmasi (sn); 0 = kare kusursuz
var _sapma := 0.0
var _sapma_hedef := -1
var _rng := RandomNumberGenerator.new()
# Olcum icin insan benzeri sapmalar (varsayilanlar eski davranisi korur; yalnizca kosu_olcumu.gd acar)
var tepki := 0.0              # kosucu: tuzak uyariya gectikten sonra bu kadar (+ tepki_yayi) sn gecmeden fark etmez; 0 = kusursuz
var tepki_yayi := 0.15        # tepki'ye eklenen U(0; yay) sn, tohumlu
var hamle_kullan := false     # tuzakci: hedef dugme > 0,9 x hamle_mesafesi uzaktaysa ve hamle hazirsa Kare
var hamle_sayisi := 0
var _tepki_kayit := {}
var _son_hedef := Vector2.INF
var _trng := RandomNumberGenerator.new()

func _init(p_oyun: Node, p_oyuncu: int, p_kip := "akilli", tohum := 1) -> void:
	super(p_oyuncu, -1)
	oyun = p_oyun
	oyuncu = p_oyuncu
	kip = p_kip
	_rng.seed = tohum * 131 + p_oyuncu
	_sabir = 0.6 + _rng.randf() * 1.2
	_trng.seed = tohum * 977 + p_oyuncu * 13

var _yon := Vector2.ZERO

func yon() -> Vector2:
	return _yon

func bagli() -> bool:
	return true

func titret(_a: float, _b: float, _s: float) -> void:
	pass

func titresimi_durdur() -> void:
	pass

func guncelle() -> void:
	_onceki = _basili.duplicate()
	_basili = {}
	_yon = Vector2.ZERO
	_son_hedef = Vector2.INF
	if oyun == null or oyun.parkur == null or oyun.faz != "yaris" or oyun.duraklatildi:
		return
	if oyuncu % 2 == 1:
		_kosucu()
	else:
		_tuzakci()
		_hamle()

# Tuzakci hamlesi (olcum): hedef dugme uzaktaysa ve hamle hazirsa Kare
func _hamle() -> void:
	if not hamle_kullan or _son_hedef == Vector2.INF:
		return
	var tc: KosuTuzakci = oyun.tuzakcilar[oyuncu / 2]
	if not tc.rakip_kopruda():
		return
	if tc.hamle_bekleme <= 0.0 and tc.hamle_kalan <= 0.0 and not _onceki.has("b") and not _basili.has("a") \
			and _son_hedef.distance_to(tc.p()) > oyun.denge.hamle_mesafesi * 0.9:
		_basili["b"] = true
		hamle_sayisi += 1

# ---------------------------------------------------------------------------
# Kosucu
# ---------------------------------------------------------------------------

# Hazir tuzak ve rakip tuzakci dugmesinin yakininda
func _tehdit(s: int, i: int) -> bool:
	var p: KosuParkur = oyun.parkur
	var tz: KosuTuzak = p.tuzagi(s, i)
	if tz == null or not p.basilabilir(s, tz.sira):
		return false
	var tc: KosuTuzakci = oyun.tuzakcilar[1 - s]
	var dy := p.dugme_yeri(s, tz.sira)
	return Vector2(dy.x, dy.y).distance_to(tc.p()) <= oyun.denge.basma_menzili + 1.5

func _tehlikeli(s: int, i: int) -> bool:
	var tz: KosuTuzak = oyun.parkur.tuzagi(s, i)
	if tz == null:
		return false
	if tepki > 0.0 and tz.durum == "uyari":
		# insan tepkisi: uyari basladiktan sonra tepki + U(0; yay) sn gecmeden fark edilmez
		var id := tz.get_instance_id()
		var bas_an: float = oyun.zaman - tz.t
		var kayit = _tepki_kayit.get(id)
		if kayit == null or absf(float(kayit[0]) - bas_an) > 0.05:
			kayit = [bas_an, tepki + _trng.randf() * tepki_yayi]
			_tepki_kayit[id] = kayit
		return tz.t >= float(kayit[1])
	return tz.durum == "uyari" or tz.durum == "etkin"

# v sirasina gore bir sonraki kaya(lar); catalda iki kol
func _sonrakiler(v1: float) -> Array:
	var p: KosuParkur = oyun.parkur
	var en_v := INF
	for i in p.kayalar.size():
		var v0: float = p.kayalar[i]["v0"]
		if v0 > v1 - 0.01 and v0 < en_v:
			en_v = v0
	var l := []
	for i in p.kayalar.size():
		if absf(float(p.kayalar[i]["v0"]) - en_v) < 0.01:
			l.append(i)
	return l

func _oncekiler(v0: float) -> Array:
	var p: KosuParkur = oyun.parkur
	var en_v := -INF
	for i in p.kayalar.size():
		var v1: float = p.kayalar[i]["v1"]
		if v1 < v0 + 0.01 and v1 > en_v:
			en_v = v1
	var l := []
	for i in p.kayalar.size():
		if absf(float(p.kayalar[i]["v1"]) - en_v) < 0.01:
			l.append(i)
	return l

func _sec(adaylar: Array, s: int, k: KosuKosucu) -> int:
	if adaylar.is_empty():
		return -1
	if adaylar.size() == 1:
		return adaylar[0]
	var p: KosuParkur = oyun.parkur
	var en := -1
	var en_puan := -INF
	for i in adaylar:
		var puan := 0.0
		if kip == "akilli" and _tehlikeli(s, i):
			puan -= 10.0
		if catal_tercih != "" and p.kayalar[i]["catal"] == catal_tercih:
			puan += 5.0
		puan -= absf(p.kaya_merkez(s, i, oyun.zaman).x - k.u) * 0.1
		if puan > en_puan:
			en_puan = puan
			en = i
	return en

func _kosucu() -> void:
	if kip == "dur":
		return
	var t := oyuncu / 2
	var k: KosuKosucu = oyun.kosucular[t]
	if not k.kontrolde() or k.itildi:
		return
	var p: KosuParkur = oyun.parkur
	var d: KosuDenge = oyun.denge
	var zaman: float = oyun.zaman
	var cur := k.kaya if k.yerde else k.son_kaya
	if cur < 0:
		cur = p.zemin_bul(t, k.u, k.v, zaman, 0.3)
	if cur < 0:
		return
	var cr := p.kaya_kutu(t, cur, zaman)
	var cv1: float = p.kayalar[cur]["v1"]
	var cv0: float = p.kayalar[cur]["v0"]
	# hedef kaya (havadayken degismez)
	if k.yerde or _hedef_kaya < 0:
		_kac = 0
		var ileri := _sec(_sonrakiler(cv1), t, k)
		if kip == "akilli" and _tehlikeli(t, cur) and p.kayalar[cur]["tip"] != "dag":
			# bulundugu kaya tehlikede: ileri guvenliyse ileri, degilse geri kac
			if ileri >= 0 and not _tehlikeli(t, ileri):
				_kac = 1
			else:
				_kac = -1
		if _kac == -1:
			_hedef_kaya = _sec(_oncekiler(cv0), t, k)
		else:
			_hedef_kaya = ileri
			_atla = false
			# yem / atlama: onumdeki kayanin tuzagi hazir ve rakip tuzakci dugmesinin yanindaysa,
			# ziplama + havada atilmayla o kayanin ustunden atla (yetisiyorsa)
			if kip == "akilli" and ileri >= 0 and _tehdit(t, ileri) and p.tuzagi(t, ileri).tur != KosuTuzak.Tur.ALEV:
				var iv1: float = p.kayalar[ileri]["v1"]
				var sonra := _sec(_sonrakiler(iv1), t, k)
				if sonra >= 0 and k.atilma_bekleme <= 0.0 and not _tehdit(t, sonra) and not _tehlikeli(t, sonra):
					var gerek: float = float(p.kayalar[sonra]["v0"]) + 0.5 - (cv1 - 0.2)
					var yeter: float = (d.ziplama_mesafesi + d.atilma_mesafesi) * 0.92
					var u_fark := absf(p.kaya_merkez(t, sonra, zaman).x - k.u)
					if gerek <= yeter and u_fark < 2.0 and float(p.kayalar[sonra]["sal"]) == 0.0:
						_hedef_kaya = sonra
						_atla = true
	if k.yerde and _hedef_kaya != _onceki_hedef:
		# catalin iki kolu arasinda gidip gelmek sabri sifirlamaz (yoksa sonsuza dek bekler)
		var ayni_sira := _onceki_hedef >= 0 and _hedef_kaya >= 0 and absf(float(p.kayalar[_hedef_kaya]["v0"]) - float(p.kayalar[_onceki_hedef]["v0"])) < 0.01
		if not ayni_sira:
			_bekle_t = 0.0
		_onceki_hedef = _hedef_kaya
	var h := _hedef_kaya
	if h < 0:
		# bitis dagi: dumduz ileri
		_yon = KosuKosucu.cubuk(Vector2(clampf((p.serit_u(t) - k.u) * 0.5, -0.5, 0.5), 1.0))
		return
	var hv0: float = p.kayalar[h]["v0"]
	var hv1: float = p.kayalar[h]["v1"]
	var ucus := d.ucus_suresi()
	var hiz := d.kosu_hizi
	# inis anindaki hedef kayanin u merkezi (sallanan kaya)
	var hc := p.kaya_merkez(t, h, zaman + ucus * 0.8)
	var hen: float = p.kayalar[h]["en"]
	var bekle := kip == "akilli" and _kac == 0 and _tehlikeli(t, h)
	# hazir tuzagin onunde biraz bekle (tuzakciyi erken basmaya zorla); sabir bitince kos
	if kip == "akilli" and _kac == 0 and not _atla and _tehdit(t, h) and _bekle_t < _sabir and not _tehdit(t, cur):
		bekle = true
	if bekle and k.yerde and cv1 - k.v < 1.6:
		_bekle_t += 1.0 / 60.0
	if _kac == -1:
		# geri kacis: kayanin arka kenarina kos, ziplayip onceki kayaya don
		var hedef_v := hv1 - 0.8
		var du := hc.x - k.u
		if k.yerde:
			var dv := hedef_v - k.v
			_yon = KosuKosucu.cubuk(Vector2(clampf(du, -1.0, 1.0) * 0.6, -1.0).normalized())
			if k.v - cv0 < 0.5 or (cv0 - hedef_v) + (k.v - cv0) <= d.ziplama_mesafesi * 0.9:
				_basili["a"] = true
			if dv > 0.0:
				_yon = KosuKosucu.cubuk(Vector2(du, 0.0).normalized())
		else:
			_yon = KosuKosucu.cubuk(Vector2(clampf(du, -1.0, 1.0) * 0.8, -1.0).normalized())
			if k.v - hv1 > 0.3 and k.vz < 0.0 and k.atilma_bekleme <= 0.0 and k.havada_hakki > 0:
				_basili["b"] = true
		return
	# --- ileri ---
	if k.yerde:
		var kenar := cv1 - k.v
		if bekle:
			# yem: kenarin biraz gerisinde bekle
			var dur_v := cv1 - 1.0
			var dv2 := dur_v - k.v
			var du2 := clampf(hc.x, cr.position.x + 0.5, cr.end.x - 0.5) - k.u
			var vek := Vector2(du2, dv2)
			if vek.length() > 0.15:
				_yon = KosuKosucu.cubuk(vek.normalized() * minf(1.0, vek.length() * 2.0))
			return
		# yanal: kayanin icinde kalarak hedefin u'suna yaklas
		var hu := clampf(hc.x, cr.position.x + 0.45, cr.end.x - 0.45)
		var du3 := hu - k.u
		var yan := clampf(du3 * 1.5, -0.7, 0.7) if kenar < 3.0 else clampf(du3 * 0.6, -0.3, 0.3)
		var yv := Vector2(yan, sqrt(maxf(0.0, 1.0 - yan * yan)))
		_yon = KosuKosucu.cubuk(yv)
		if hv0 <= cv1 + 0.05:
			return                         # bitisik (bosluk yok)
		# genis bosluk (zipla + atil): atilma hazir degilse kenardan once bekle
		if hv0 - cv1 > d.ziplama_mesafesi * 0.9 and k.atilma_bekleme > 0.0 and kenar < 1.2:
			_yon = KosuKosucu.cubuk(Vector2(clampf(du3, -1.0, 1.0) * 0.3, 0.0)) if absf(du3) > 0.2 else Vector2.ZERO
			return
		if _kac == 1:
			# bulundugum kaya uyarida: kenar uzaksa once yerde atil, sonra kenardan zipla;
			# atilma yoksa hemen zipla (gerekirse havada atilir)
			if kenar > 1.2 and k.atilma_bekleme <= 0.0:
				_basili["b"] = true
			elif k.atilma_kalan <= 0.0 and (k.v + d.ziplama_mesafesi * 0.95 >= hv0 + 0.4 or kenar < 0.4):
				_basili["a"] = true
			return
		if _atla:
			# kenardan zipla, havada atil
			if kenar < 0.3:
				_basili["a"] = true
				_atil_iste = true
			return
		# ziplama: inis hedef kayanin ortasina yakin olsun
		var ileri_hiz := hiz * 0.95
		var inis_v := k.v + ileri_hiz * ucus
		var en_iyi := hv0 + minf(1.2, (hv1 - hv0) * 0.35)
		if inis_v >= en_iyi or kenar < 0.25:
			# sallanan kaya: inis aninda kaya altimizda mi
			var su := absf(hc.x - k.u) - (hen * 0.5 - 0.3)
			if su > hiz * ucus * 0.6 and kenar > 0.3:
				_yon = KosuKosucu.cubuk(Vector2(clampf(du3, -1.0, 1.0) * 0.3, 0.0))
				return                     # kaya gelene kadar bekle
			_basili["a"] = true
			if inis_v + d.atilma_mesafesi * 0.5 < hv0 + 0.3:
				_atil_iste = true
	else:
		# havada: hedefin ortasina yonel; yetmeyecekse atil
		var kalan_t: float = maxf(0.05, (k.vz + sqrt(maxf(0.0, k.vz * k.vz + 2.0 * d.yercekimi() * maxf(0.0, k.z + 0.0)))) / d.yercekimi())
		var hu2 := hc.x
		var du4 := hu2 - k.u
		var uh := clampf(du4 / kalan_t, -hiz * 0.8, hiz * 0.8)
		var hedef_v2 := clampf(k.v + hiz * kalan_t, hv0 + 0.5, hv1 - 0.4)
		var vh := clampf((hedef_v2 - k.v) / kalan_t, -hiz, hiz)
		var vek2 := Vector2(uh, vh) / hiz
		if vek2.length() > 1.0:
			vek2 = vek2.normalized()
		_yon = KosuKosucu.cubuk(vek2)
		var yetmez := k.v + hiz * kalan_t < hv0 + 0.3 or absf(du4) > hiz * 0.8 * kalan_t + hen * 0.5 - 0.3
		if (yetmez or _atil_iste) and k.vz < 1.0 and k.atilma_bekleme <= 0.0 and k.havada_hakki > 0:
			_basili["b"] = true
			_atil_iste = false

# ---------------------------------------------------------------------------
# Tuzakci
# ---------------------------------------------------------------------------

func _tuzakci() -> void:
	if kip == "yok":
		return
	var t := oyuncu / 2
	var r := 1 - t
	var tc: KosuTuzakci = oyun.tuzakcilar[t]
	var p: KosuParkur = oyun.parkur
	var d: KosuDenge = oyun.denge
	var es: KosuKosucu = oyun.kosucular[t]
	var rk: KosuKosucu = oyun.kosucular[r]
	# yardim: dusen esi yakala
	if kip != "surekli" and es.durum == "dusus" and tc.yardim_bekleme <= 0.0 and tc.oda == t:
		if Vector2(es.u, es.v).distance_to(tc.p()) <= d.yakalama_menzili:
			_basili["b"] = true
	if kip == "yardimci":
		# once esinin koprusune (yarisina) gec: ic kenara dogru uc
		if tc.oda != t:
			_yon = Vector2(1.0, 0.0) if tc.oda == 0 else Vector2(-1.0, 0.0)
			return
		# esin onundeki ilk hazir tuzagin yanina git, kilitle
		var hedef := Vector2(es.u - 2.0, es.v + 2.0)
		if tc.yardim_bekleme <= 0.0:
			for i in p.tuzaklar[t].size():
				var tz: KosuTuzak = p.tuzaklar[t][i]
				var c := p.kaya_merkez(t, tz.kaya, oyun.zaman)
				if c.y > es.v + 0.5 and c.y < es.v + 8.0 and not tz.kilitli():
					hedef = c + Vector2(-0.6, 0.0)
					if c.distance_to(tc.p()) < d.kilit_menzili * 0.8:
						_basili["b"] = true
					break
		_uc(tc, hedef)
		return
	# tuzak kurmak icin rakip koprude (yarisinda) olmali
	if tc.oda != r:
		_yon = Vector2(1.0, 0.0) if tc.oda == 0 else Vector2(-1.0, 0.0)
		return
	# hedef dugme
	var en := -1
	var en_m := INF
	for i in p.tuzaklar[r].size():
		var tz2: KosuTuzak = p.tuzaklar[r][i]
		var c2 := p.kaya_merkez(r, tz2.kaya, oyun.zaman)
		var once := float(p.kayalar[tz2.kaya]["v0"]) - rk.v
		if kip == "surekli":
			if not p.basilabilir(r, i):
				continue
			var m := Vector2(p.dugme_yeri(r, i).x, p.dugme_yeri(r, i).y).distance_to(tc.p())
			if once > -1.0 and m < en_m:
				en_m = m
				en = i
		else:
			if once < -0.3 or once > 14.0:
				continue
			if not p.basilabilir(r, i) and tz2.durum != "bekleme":
				continue
			if once < en_m:
				en_m = once
				en = i
			c2 = c2
	if en < 0:
		_uc(tc, Vector2(p.serit_u(r) - 4.0, rk.v + 3.0))
		return
	var dy := p.dugme_yeri(r, en)
	_uc(tc, Vector2(dy.x - 0.3, dy.y))
	var mesafe := Vector2(dy.x, dy.y).distance_to(tc.p())
	if mesafe > d.basma_menzili or not p.basilabilir(r, en):
		return
	if kip == "surekli":
		_basili["a"] = true
		return
	# akilli: kosucu etkinin basladigi anda kayada olacak sekilde bas
	var tz3: KosuTuzak = p.tuzaklar[r][en]
	var kv0: float = p.kayalar[tz3.kaya]["v0"]
	var varis := (kv0 + 0.8 - rk.v) / d.kosu_hizi
	# insan tepkisi: her hedef icin zamanlama sapmasi (kare kusursuz bot gercekci degil)
	if en != _sapma_hedef:
		_sapma_hedef = en
		_sapma = _rng.randf_range(-zamanlama_hatasi, zamanlama_hatasi)
	if varis <= d.uyari(tz3.tur) + 0.05 + _sapma and rk.kontrolde():
		_basili["a"] = true

func _uc(tc: KosuTuzakci, hedef: Vector2) -> void:
	_son_hedef = hedef
	var fark := hedef - tc.p()
	if fark.length() < 0.15:
		return
	_yon = KosuKosucu.cubuk(fark.normalized() * minf(1.0, fark.length() * 1.5))
