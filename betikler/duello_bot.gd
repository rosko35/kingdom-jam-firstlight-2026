class_name DuelloBot
extends RefCounted

# Duello botu (yalniz test / olcum / ekran araci; oyunda `-- --bot`). Tohumlu ve belirlenimci:
# ayni tohum + ayni zorluk = ayni mac. Oyun kurallarini KOPYALAMAZ; yalniz sahte girdi uretir.
# Sovalye: kovalar, kombo yapar, gelen topu kilicla sektirir / dash ile kacar / ziplar, duvar yakinsa
# tekmeler. Ruh: mesafe tutar, top atar, kendini / esini iyilestirir, sikisinca isinlanir. Bar dolunca L2 (bond ulti).
# zorluk 0..1: tepki olasiligi, nisan hatasi, kombo surekliligi.
# Kullanim: DuelloBot.new(tohum, zorluk).bagla(oyun, [0, 1, 2, 3])

const IX := 0.70710678
const IY := 0.35355339

class BotGirdi extends Girdi:
	var cubuk := Vector2.ZERO
	var tut := {}
	var bas := {}
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return cubuk
	func basili(ad: String) -> bool:
		return tut.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var b: bool = bas.get(ad, false)
		bas[ad] = false
		return b
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var girdiler: Array = []
var etkin: Array = [0, 1, 2, 3]
var zorluk := 0.7
var zorluklar: Array = []          # oyuncu basina (bos degilse zorluk yerine)
var _rng: Array = []
var _yan: Array = [1.0, 1.0, 1.0, 1.0]
var _yan_t: Array = [0.0, 0.0, 0.0, 0.0]
var _bas_t: Array = [0.0, 0.0, 0.0, 0.0]
var _tepki: Array = [{}, {}, {}, {}]
var _siper: Array = [false, false, false, false]
var _dal: Array = [-1, -1, -1, -1]      # kombo dali karari: -1 yok, 0 Kare (bitirici), 1 Ucgen (kaldir), 2 Carpi (dalis)

func _init(tohum: int, p_zorluk := 0.7) -> void:
	zorluk = p_zorluk
	for i in 4:
		girdiler.append(BotGirdi.new(i))
		var r := RandomNumberGenerator.new()
		r.seed = tohum * 7919 + i * 104729 + 13
		_rng.append(r)

func bagla(oyun, hangileri: Array = [0, 1, 2, 3]) -> void:
	etkin = hangileri.duplicate()
	for i in etkin:
		oyun.girdiler[i] = girdiler[i]
	oyun.bot = self

static func cubuk_yonu(h: Vector2) -> Vector2:
	if h.length() < 0.001:
		return Vector2.ZERO
	return Vector2((h.x + h.y) * IX, (h.x - h.y) * IY).normalized()

func _z(i: int) -> float:
	return zorluklar[i] if zorluklar.size() == 4 else zorluk

func dusun(oyun, dt: float) -> void:
	for i in etkin:
		var g: BotGirdi = girdiler[i]
		g.cubuk = Vector2.ZERO
		g.tut.clear()
		if oyun.faz != "raunt":
			continue
		var o = oyun.oyuncular[i]
		if not o.ayakta:
			continue
		var rng: RandomNumberGenerator = _rng[i]
		_yan_t[i] -= dt
		if _yan_t[i] <= 0.0:
			_yan[i] = 1.0 if rng.randf() < 0.5 else -1.0
			_yan_t[i] = rng.randf_range(0.5, 1.6)
		_bas_t[i] -= dt
		if _tepki[i].size() > 60:
			_tepki[i].clear()
		# bond ulti: bar dolunca, ayakta dusman makul mesafedeyken L2 (takimdan biri basar)
		if oyun.ulti_hazir(o.takim) and not oyun.ulti_suruyor(o.takim) and o.sendeleme <= 0.0:
			var uh = oyun._ulti_hedef(o.takim, o.p())
			if uh != null and o.p().distance_to(uh.p()) < 13.0 and rng.randf() < lerpf(0.8, 3.0, _z(i)) * dt:
				g.bas["l2"] = true
				continue
		if o.rol == 0:
			_sovalye(oyun, i, o, g, dt)
		else:
			_ruh(oyun, i, o, g, dt)

# --- ortak ---

# Bu oyuncuya dogru gelen en yakin dusman topu: {} ya da {"m", "tti"}
func _gelen_top(oyun, o, ufuk: float) -> Dictionary:
	var en := {}
	var en_t := ufuk
	var op: Vector2 = o.p()
	for m in oyun.mermiler:
		if m.bitti or m.takim == o.takim:
			continue
		var h2: float = m.hiz.length_squared()
		if h2 < 0.01:
			continue
		var f: Vector2 = op - m.p()
		var t: float = f.dot(m.hiz) / h2
		if t < 0.0 or t > en_t:
			continue
		var yakin: Vector2 = m.p() + m.hiz * t
		if yakin.distance_to(op) > o.yaricap + m.yaricap + 0.3:
			continue
		if not oyun.arena.gorus(m.p(), yakin, m.yaricap):
			continue
		en = {"m": m, "tti": t}
		en_t = t
	return en

# Topa bir kez karar verilir: -1 fark etmedi, 0..n-1 secenek
func _tepki_sec(i: int, kimlik: int, n: int) -> int:
	if _tepki[i].has(kimlik):
		return _tepki[i][kimlik]
	var rng: RandomNumberGenerator = _rng[i]
	var sec := -1
	if rng.randf() < lerpf(0.3, 0.92, _z(i)):
		sec = rng.randi() % n
	_tepki[i][kimlik] = sec
	return sec

# a'dan b'ye, aradaki kolonu dolasan yon
func _yon_bul(arena, a: Vector2, b: Vector2, r: float) -> Vector2:
	var f := b - a
	if f.length() < 0.01:
		return Vector2.ZERO
	var t: float = arena.isin_kolon(a, b, r + 0.15)
	if t < 0.0:
		return f.normalized()
	var k: Vector3 = arena.kolonlar[arena.son_kolon]
	var c := Vector2(k.x, k.y)
	var yan := f.normalized().orthogonal()
	if yan.dot(c - a) > 0.0:
		yan = -yan
	var gecis := c + yan * (k.z + r + 0.7)
	return (gecis - a).normalized()

# --- sovalye ---

func _sovalye_hedefi(oyun, s):
	var en = null
	var en_puan := 9999.0
	for h in oyun.oyuncular:
		if h.takim == s.takim or not h.ayakta:
			continue
		var puan: float = s.p().distance_to(h.p())
		if h.rol == 1:
			puan -= 6.0
		if h.can < h.can_ust * 0.3:
			puan -= 1.5
		if puan < en_puan:
			en = h
			en_puan = puan
	return en
func _sovalye(oyun, i: int, s, g: BotGirdi, dt: float) -> void:
	var d = oyun.denge
	var arena = oyun.arena
	var rng: RandomNumberGenerator = _rng[i]
	var zr := _z(i)
	var sp: Vector2 = s.p()
	var serbest: bool = s.durum == "bekle" or s.durum == "kos"
	var kendi_ruh = oyun.ruhlar[s.takim]
	var ds = oyun.sovalyeler[1 - s.takim]
	var dr = oyun.ruhlar[1 - s.takim]
	var hedef = _sovalye_hedefi(oyun, s)
	# peel: dusman sovalye kendi ruhuma dalmissa once onu uzaklastir
	var peel := false
	if ds.ayakta and kendi_ruh.ayakta and ds.p().distance_to(kendi_ruh.p()) < 4.0 \
			and sp.distance_to(ds.p()) < 9.0 and zr > 0.3:
		hedef = ds
		peel = true
	if s.sendeleme > 0.0:
		return
	var kacis := Vector2.ZERO
	var tehdit := _gelen_top(oyun, s, 0.6)
	if not tehdit.is_empty():
		var m = tehdit["m"]
		var tti: float = tehdit["tti"]
		var sec := _tepki_sec(i, m.kimlik, 4)
		if sec == 3 and tti <= 0.16 and s.blok_bekleme <= 0.0 and s.stamina >= d.blok_stamina \
				and (serbest or s.evre == "toparlanma"):
			g.bas["r1"] = true
			return
		if sec == 0 and tti <= 0.13 and serbest and s.stamina >= d.kombo_stamina[0]:
			g.cubuk = cubuk_yonu(m.p() - sp)
			g.bas["b"] = true
			return
		if sec == 1 and tti <= 0.2 and s.dash_bekleme <= 0.0 and s.stamina >= d.dash_stamina \
				and (serbest or s.evre == "toparlanma"):
			# topun yolundan cik; hedefe dogru olan yani sec
			var yan: Vector2 = m.hiz.normalized().orthogonal()
			var taraf: float = _yan[i]
			if hedef != null and absf(yan.dot(hedef.p() - sp)) > 0.3:
				taraf = signf(yan.dot(hedef.p() - sp))
			g.cubuk = cubuk_yonu(yan * taraf)
			g.bas["daire"] = true
			return
		if sec == 2 and tti <= 0.3 and tti >= 0.14 and serbest and s.stamina >= d.ziplama_stamina:
			g.bas["a"] = true
		elif sec >= 0 and tti > 0.2:
			# vakit var: stamina harcamadan yana kac
			var yan2: Vector2 = m.hiz.normalized().orthogonal()
			var taraf2 := signf(yan2.dot(sp - m.p()))
			if taraf2 == 0.0:
				taraf2 = _yan[i]
			kacis = yan2 * taraf2
	# blok: yakindaki dusman sovalye savurmaya hazirlaniyorsa (ya da dalisa geciyorsa) R1
	if ds.ayakta and serbest and s.blok_bekleme <= 0.0 and s.stamina >= d.blok_stamina \
			and sp.distance_to(ds.p()) < d.kombo_menzili + 0.9 \
			and (ds.evre == "hazirlik" or ds.durum == "dalis" or (ds.durum == "hucum" and ds.evre == "kayma")) \
			and rng.randf() < lerpf(1.5, 9.0, zr) * dt:
		g.bas["r1"] = true
		return
	if hedef == null:
		return
	var hp: Vector2 = hedef.p()
	var mes := sp.distance_to(hp)
	# kombo dali: 2. vurusta bir kez karar ver
	if s.kombo_adim != 2:
		_dal[i] = -1
	elif _dal[i] < 0:
		var zar := rng.randf()
		_dal[i] = 0
		if zar < 0.28 * zr + 0.06 and s.stamina >= d.kaldir_stamina + d.kombo_stamina[0]:
			_dal[i] = 1
		elif zar > 0.86 - 0.1 * zr and s.stamina >= d.dal_dalis_stamina:
			_dal[i] = 2
	# hucum: dash bitti, hedef menzilde -> Kare
	if s.dash_sonrasi > 0.0 and mes <= d.hucum_menzili and mes > d.kombo_menzili - 0.2 and serbest:
		g.cubuk = cubuk_yonu(hp - sp)
		if rng.randf() < 0.5 + 0.5 * zr:
			g.bas["b"] = true
		return
	# kilic dalgasi: orta mesafede, gorus acikken
	if serbest and s.dalga_bekleme <= 0.0 and s.stamina >= d.dalga_stamina + 10.0 and mes > 2.2 \
			and mes < d.dalga_menzili + 0.6 and hedef.z <= d.yakin_ust_z and arena.gorus(sp, hp, 0.3) \
			and rng.randf() < lerpf(0.8, 5.0, zr) * dt:
		g.cubuk = cubuk_yonu(hp + hedef.hiz * 0.2 - sp)
		g.bas["l1"] = true
		return
	# siper: stamina bitince dusman ruhun gorusunden kolonun arkasina cekil, dolunca cik
	if s.stamina < 20.0:
		_siper[i] = true
	elif s.stamina > 58.0:
		_siper[i] = false
	var yn := _yon_bul(arena, sp, hp, s.yaricap)
	if _siper[i] and not peel and mes > 3.0 and dr.ayakta and zr > 0.3:
		var en_k := -1
		var en_m := 9999.0
		for ki in arena.kolonlar.size():
			var kc := Vector2(arena.kolonlar[ki].x, arena.kolonlar[ki].y)
			if sp.distance_to(kc) < en_m:
				en_m = sp.distance_to(kc)
				en_k = ki
		if en_k >= 0:
			var kl: Vector3 = arena.kolonlar[en_k]
			var kc2 := Vector2(kl.x, kl.y)
			var uz: Vector2 = kc2 - dr.p()
			if uz.length() > 0.01:
				var yer: Vector2 = kc2 + uz.normalized() * (kl.z + s.yaricap + 0.5)
				if sp.distance_to(yer) > 0.4:
					yn = _yon_bul(arena, sp, yer, s.yaricap)
				else:
					yn = Vector2.ZERO
	g.cubuk = cubuk_yonu(yn if kacis == Vector2.ZERO else kacis + yn * 0.5)
	if s.durum == "zipla":
		if mes < d.dalis_yaricap * 0.8 and s.z > 0.6 and s.stamina >= d.dalis_stamina:
			g.bas["b"] = true
		return
	if s.durum == "agir_yuk":
		g.tut["b"] = mes < d.agir_menzili + 2.5      # hedef kacarsa erken birakir
	var zincir: bool = s.evre == "toparlanma" and s.durum != "tekme" and s.durum != "kaldir" and s.durum != "dalga" and s.kombo_adim < d.kombo_hasar.size()
	if mes <= d.kombo_menzili - 0.2 and hedef.z <= d.yakin_ust_z:
		g.cubuk = cubuk_yonu(hp - sp)
		var korunuyor := false
		var f := hp - sp
		var duvar_m: float = d.tekme_itme
		if f.length() > 0.05:
			duvar_m = arena.engele_uzaklik(hp, f.normalized(), hedef.yaricap, d.tekme_itme)
		var tekme_iyi: bool = korunuyor or duvar_m < d.tekme_itme * 0.8 or (peel and not zincir)
		if serbest and s.stamina >= d.agir_stamina + 20.0 and ((s.b_tut_t > 0.0 and not s.agir_kilit) or rng.randf() < lerpf(0.4, 1.6, zr) * dt):
			g.tut["b"] = true                   # arada agir vurus: Kare'yi basili tutar (yuk dolunca kendiliginden vurur)
		elif serbest and s.tekme_bekleme <= 0.0 and s.stamina >= d.tekme_stamina and tekme_iyi \
				and rng.randf() < lerpf(4.0, 30.0, zr) * dt:
			g.bas["ucgen"] = true
		elif (zincir or s.kombo_pencere > 0.0) and s.kombo_adim == 2 and _dal[i] > 0:
			g.bas["ucgen" if _dal[i] == 1 else "a"] = true
		elif zincir or s.dash_sonrasi > 0.0:
			if rng.randf() >= (1.0 - zr) * 0.1:
				g.bas["b"] = true
		elif serbest and _bas_t[i] <= 0.0 and not korunuyor:
			var sonraki: int = s.kombo_adim if s.kombo_pencere > 0.0 else 0
			if s.stamina >= d.kombo_stamina[mini(sonraki, d.kombo_stamina.size() - 1)]:
				g.bas["b"] = true
				_bas_t[i] = lerpf(0.3, 0.04, zr)
	elif serbest and not _siper[i]:
		# kapan: ruha (ya da peel hedefine) dash ile yaklas; dash vurusu icin 5 m'nin biraz icinden
		var dash_iyi: bool = (hedef.rol == 1 or peel) and mes > 2.4 and mes < 7.0
		if dash_iyi and s.dash_bekleme <= 0.0 and s.stamina >= d.dash_stamina + d.kombo_stamina[1] + 12.0 \
				and arena.gorus(sp, hp, s.yaricap) and rng.randf() < lerpf(1.5, 9.0, zr) * dt:
			g.cubuk = cubuk_yonu(hp + hedef.hiz * 0.15 - sp)
			g.bas["daire"] = true
		elif mes > 2.0 and mes < 3.4 and s.stamina >= 50.0 and rng.randf() < 0.6 * dt:
			g.bas["a"] = true

# --- ruh ---

func _ruh(oyun, i: int, r, g: BotGirdi, dt: float) -> void:
	var d = oyun.denge
	var arena = oyun.arena
	var rng: RandomNumberGenerator = _rng[i]
	var zr := _z(i)
	var rp: Vector2 = r.p()
	var hedef = null
	var en_puan := 9999.0
	var ks = null                      # dusman sovalye
	for h in oyun.oyuncular:
		if h.takim == r.takim or not h.ayakta:
			continue
		if h.rol == 0:
			ks = h
		var puan: float = rp.distance_to(h.p())
		if not arena.gorus(rp, h.p(), d.top_yaricapi):
			puan += 6.0
		if puan < en_puan:
			hedef = h
			en_puan = puan
	if hedef == null:
		return
	var hf: Vector2 = hedef.p() - rp
	var hm := hf.length()
	var hyn: Vector2 = hf.normalized() if hm > 0.01 else Vector2.RIGHT
	var dk := 999.0
	if ks != null:
		dk = rp.distance_to(ks.p())
	# hareket: mesafe tut, yana kay, duvar ve kolondan uzak dur
	var hareket := Vector2.ZERO
	if hm > 11.0:
		hareket += hyn
	elif hm < 6.0:
		hareket -= hyn
	hareket += hyn.orthogonal() * _yan[i] * 0.8
	if ks != null and dk < 5.5:
		var kf: Vector2 = rp - ks.p()
		if kf.length() > 0.01:
			hareket += kf.normalized() * (5.5 - dk) * 0.8
	var pay := 2.2
	var yari: Vector2 = arena.yari
	if rp.x > yari.x - pay:
		hareket.x -= (rp.x - (yari.x - pay)) / pay * 2.5
	if rp.x < -yari.x + pay:
		hareket.x += (-yari.x + pay - rp.x) / pay * 2.5
	if rp.y > yari.y - pay:
		hareket.y -= (rp.y - (yari.y - pay)) / pay * 2.5
	if rp.y < -yari.y + pay:
		hareket.y += (-yari.y + pay - rp.y) / pay * 2.5
	for k in arena.kolonlar:
		var cf: Vector2 = rp - Vector2(k.x, k.y)
		if cf.length() < k.z + 1.2 and cf.length() > 0.01:
			hareket += cf.normalized()
	var gorus: bool = arena.gorus(rp, hedef.p(), d.top_yaricapi)
	if not gorus and dk > 4.0:
		hareket = _yon_bul(arena, rp, hedef.p(), r.yaricap)
	var eylem: bool = r.sendeleme <= 0.0 and r.durum != "isinlan_cik"
	var sv = oyun.sovalyeler[r.takim]
	var heal_hazir: bool = eylem and r.heal_bekleme <= 0.0 and r.mana >= d.heal_mana
	var tehdit := _gelen_top(oyun, r, 0.5)
	if not tehdit.is_empty():
		var m = tehdit["m"]
		var sec := _tepki_sec(i, m.kimlik, 2)
		if sec >= 0:
			var yan: Vector2 = m.hiz.normalized().orthogonal()
			var taraf := signf(yan.dot(rp - m.p()))
			if taraf == 0.0:
				taraf = _yan[i]
			hareket = yan * taraf
	g.cubuk = cubuk_yonu(hareket)
	if not eylem:
		return
	# sikisti: isinlan
	if ks != null and dk < 2.8 and r.isinlanma_bekleme <= 0.0 and r.mana >= d.isinlanma_mana \
			and rng.randf() < lerpf(3.0, 20.0, zr) * dt:
		var en_yn := Vector2.ZERO
		var en_deger := -1.0
		for a in 8:
			var yn := Vector2.RIGHT.rotated(a * TAU / 8.0)
			var varis: Vector2 = arena.gecerli_nokta(rp + yn * d.isinlanma_mesafe, r.yaricap)
			var deger := 999.0
			for h in oyun.oyuncular:
				if h.takim != r.takim and h.ayakta:
					deger = minf(deger, varis.distance_to(h.p()))
			if deger > en_deger:
				en_deger = deger
				en_yn = yn
		g.cubuk = cubuk_yonu(en_yn)
		g.bas["a"] = true
		return
	# heal: cani daha cok eksilen ese (ya da kendine); hasar keser, o yuzden son hasardan biraz sonra
	if heal_hazir and rng.randf() < lerpf(1.0, 6.0, zr) * dt:
		var kendi_eksik: float = r.can_ust - r.can
		var es_eksik: float = (sv.can_ust - sv.can) if sv.ayakta and rp.distance_to(sv.p()) <= d.heal_menzili else 0.0
		if es_eksik >= d.heal_toplam * 0.8 and es_eksik >= kendi_eksik and sv.son_hasar_t > 0.5:
			g.bas["ucgen"] = true
			return
		if kendi_eksik >= d.heal_toplam * 0.8 and r.son_hasar_t > 0.6:
			g.bas["daire"] = true
			return
	# karsi top: uzaktan gelen topa top atip arada buyuk patlama cikar (kendinden uzakta)
	var uzak_top := _gelen_top(oyun, r, 1.0)
	if not uzak_top.is_empty() and r.atis_bekleme <= 0.0 and r.mana >= d.top_mana:
		var um = uzak_top["m"]
		if rp.distance_to(um.p()) > d.patlama_yaricap * 2.0 + 2.0 and _tepki_sec(i, um.kimlik + 2000000, 3) == 0:
			g.cubuk = cubuk_yonu(um.p() - rp)
			g.bas["b"] = true
			return
	# ates
	if r.atis_bekleme <= 0.0 and gorus and hm <= d.top_menzili * 0.9:
		var yedek := 20.0 if dk < 6.0 else 0.0
		if r.mana >= d.top_mana + yedek:
			var sure: float = hm / d.top_hizi
			var nisan: Vector2 = hedef.p()
			if hedef.itme_kalan <= 0.0:
				nisan += hedef.hiz * sure * lerpf(0.3, 1.0, zr)
			var yn2 := (nisan - rp).normalized().rotated(rng.randfn(0.0, lerpf(0.18, 0.04, zr)))
			g.cubuk = cubuk_yonu(yn2)
			g.bas["b"] = true
