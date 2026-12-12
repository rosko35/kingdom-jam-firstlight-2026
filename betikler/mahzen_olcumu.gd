extends SceneTree
# Golge Mahzeni olcum botlari (opus_lead / opus_world). Denge degerine DOKUNMAZ; yalnizca kopya denge uzerinde
# istenirse tur_suresi uzatilir. Calistirma:
#   Godot --headless --path . --script res://betikler/mahzen_olcumu.gd -- <tip0> <tip1> <tohum_sayisi> [uzun] [ham] [isik=<x>] [sure=<y>]
#   4. konumdan sonraki argumanlar sirasiz: uzun (sure 400), ham (ham tur satirlari), isik=<x> (isik_en_kucuk),
#   sure=<y> (tur_suresi; uzun'dan sonra verilirse o gecerli). Hepsi kopya dengeye uygulanir; .tres'e dokunulmaz.
# Bot tipleri: r2siz, r2_surekli, r2_flas, r2_surekli_kalkan, kovalama, kovalama_kalkan, sabotaj, sabotaj_r2, bos
# Sonda ozet tablosu ve muhur dagilimi (500 tohum) yazilir. Ham tur satirlari icin 5. arguman "ham".

const DT := 1.0 / 60.0
const IX := 0.70710678
const IY := 0.35355339

class BotGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []
	func _init(p: int) -> void:
		super(p, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(z: float, g: float, s: float) -> void:
		if titresim_acik:
			titresimler.append([z, g, s])
	func titresimi_durdur() -> void:
		pass

# --- bot (takim basina) ---
class Bot:
	var t := 0
	var tip := "r2siz"        # r2siz, r2li, r2li_kalkan, bos, sabotaj (kivilcim), sabotaj_r2
	var kalkan := false
	var rng := RandomNumberGenerator.new()
	var yollar: Array = []    # tarama noktalari (dunya)
	var yi := 0
	var bilinen := {}         # sira -> Vector2
	var kac := false
	var r2 := false
	var yol := PackedVector2Array()
	var yol_hedef := Vector2(INF, INF)
	var yol_zaman := 0.0
	var gecikme := 0.0
	var sab_durum := "ev"     # ev, git, don
	var sab_zaman := 0.0
	var kalkan_cevir := 0.0
	var on_kirma := []        # kirma zamanlari
	var goruldu_zaman := -1.0 # tum muhurlerin ilk kez aydinlik gorundugu oyun zamani

	static func ekrana(h: Vector2, buyukluk: float) -> Vector2:
		if h.length() < 0.0001:
			return Vector2.ZERO
		var c := Vector2(IX * (h.x + h.y), IY * (h.x - h.y))
		return c.normalized() * clampf(buyukluk, 0.0, 1.0)

	func kur(o: Node, p_t: int, p_tip: String, tohum: int) -> void:
		t = p_t
		tip = p_tip
		kalkan = tip.ends_with("kalkan")
		rng.seed = tohum * 31 + t * 7 + 1
		var d: MahzenDenge = o.denge
		var seritler := []
		var aralik := 1.7 * d.isik_en_kucuk   # bot adaleti: isik kuculunce serit araligi da kuculur (1,8'de 3,06)
		var u0 := 2.0
		while u0 <= d.oda_eni - 2.0 + 0.01:
			seritler.append(u0)
			u0 += aralik
		if tip.begins_with("r2"):
			seritler = [3.0, 8.0, 13.0]
		if rng.randf() < 0.5:
			seritler.reverse()
		var ileri := rng.randf() < 0.5
		for su in seritler:
			var vs := []
			var vv := 2.0
			while vv <= d.oda_boyu - 2.0 + 0.01:
				vs.append(vv)
				vv += 1.0
			if not ileri:
				vs.reverse()
			ileri = not ileri
			for v in vs:
				var p := Vector2(su, v)
				if not o.mahzen.sutunda(t, o.mahzen.dunya(t, p), 0.8):
					yollar.append(o.mahzen.dunya(t, p))

	func _git(o: Node, s: MahzenSovalye, hedef: Vector2) -> Vector2:
		yol_zaman -= DT
		var p := Vector2(s.u, s.v)
		if hedef.distance_to(yol_hedef) > 0.3 or yol_zaman <= 0.0 or yol.is_empty():
			yol = o.mahzen.yol_bul(t, p, hedef)
			yol_hedef = hedef
			yol_zaman = 0.3
		while yol.size() > 0 and p.distance_to(yol[0]) < 0.25:
			yol.remove_at(0)
		var hd := hedef if yol.is_empty() else yol[0]
		return hd - p

	func _kac_yonu(o: Node, s: MahzenSovalye, g: Golem) -> Vector2:
		var en := Vector2.ZERO
		var en_p := -INF
		var p := Vector2(s.u, s.v)
		var gp := Vector2(g.u, g.v)
		for i in 16:
			var a := TAU * i / 16.0
			var dir := Vector2(cos(a), sin(a))
			var q: Vector2 = o.mahzen.kaydir(t, p, dir * 1.5, 0.5)
			var q2: Vector2 = o.mahzen.kaydir(t, q, dir * 1.5, 0.5)
			var puan := q2.distance_to(gp) + 0.5 * q.distance_to(p)
			if puan > en_p:
				en_p = puan
				en = dir
		return en

	func adim(o: Node) -> void:
		var d: MahzenDenge = o.denge
		var s: MahzenSovalye = o.sovalyeler[t]
		var r: MahzenRuh = o.ruhlar[t]
		var g: Golem = o.golemler[t]
		var gs: BotGirdi = o.girdiler[t * 2]
		var gr: BotGirdi = o.girdiler[t * 2 + 1]
		gs._yon = Vector2.ZERO
		gr._yon = Vector2.ZERO
		if tip == "bos":
			gr._bas["r2"] = false
			return
		var sp := Vector2(s.u, s.v)
		var gp := Vector2(g.u, g.v)
		var gu := sp.distance_to(gp)
		# bilgi: aydinlik muhurler
		for m in o.mahzen.muhurler[t]:
			if m.aydinlik:
				bilinen[m.sira] = Vector2(m.u, m.v)
		if goruldu_zaman < 0.0 and bilinen.size() >= d.muhur_sayisi:
			goruldu_zaman = o.oyun_zamani
		# --- R2 / kacma karari ---
		var tehlike := g.durum == "kovalama" or g.durum == "arama"
		if tip == "kovalama" or tip == "kovalama_kalkan":
			kac = true
			r2 = true
		elif tip.begins_with("r2_surekli"):
			var esik := 2.0 if (kalkan and s.kalkan_bekleme <= 0.0) else 4.5
			if g.durum == "kovalama" and gu < esik:
				kac = true
			elif gu < 2.0:
				kac = true
			elif kac and (gu > 6.5 or g.durum == "devriye"):
				kac = false
			r2 = not kac
		elif tip.begins_with("r2_flas"):
			if tehlike and gu < 3.5:
				kac = true
			elif gu < 2.2:
				kac = true
			elif kac and (gu > 5.5 or g.durum == "devriye"):
				kac = false
			var eksik := false
			for m in o.mahzen.muhurler[t]:
				if not bilinen.has(m.sira):
					eksik = true
			match sab_durum:
				"ev":
					if eksik and not tehlike and gu > 6.0 and not kac:
						sab_durum = "flas"
				"flas":
					if r.yaricap >= d.isik_en_buyuk - 0.05 or kac:
						sab_durum = "bekle"
				"bekle":
					if r.yaricap <= d.isik_en_kucuk + 0.01 and not tehlike:
						sab_durum = "ev"
			r2 = sab_durum == "flas"
		else:
			if gu < 2.3:
				kac = true
			elif kac and gu > 3.5:
				kac = false
			r2 = false
		# --- sovalye ---
		var hareket := Vector2.ZERO
		if tip.begins_with("kovalama"):
			pass
		if kalkan and s.kalkan_bekleme <= 0.0 and gu < d.kalkan_menzili - 0.2 and g.yavas_kalan <= 0.0:
			hareket = gp - sp
			var aci := absf(rad_to_deg(s.ileri().angle_to(gp - sp)))
			if aci < d.kalkan_acisi - 10.0:
				gs._yeni["b"] = true
			gs._yon = ekrana(hareket, 0.15)   # yerinde donmeye yakin
		elif kac:
			hareket = _kac_yonu(o, s, g)
			gs._yon = ekrana(hareket, 1.0)
		else:
			# hedef: bilinen kirilmamis en yakin muhur; yoksa tarama
			var hedef_m: Muhur = null
			var en_d := INF
			for m in o.mahzen.muhurler[t]:
				if m.kirik or not bilinen.has(m.sira):
					continue
				var dd := sp.distance_to(Vector2(m.u, m.v))
				if dd < en_d:
					en_d = dd
					hedef_m = m
			var ruh_yakin := Vector2(r.u, r.v).distance_to(sp) < 1.2 and r.oda == t
			if hedef_m != null:
				var mp := Vector2(hedef_m.u, hedef_m.v)
				# karanlik muhur kilicla vurulamaz (K1/A1): ruh yakinda degilse muhrun ustune kadar yaklas
				if en_d > 0.9 or (not hedef_m.aydinlik and en_d > 0.25):
					hareket = _git(o, s, mp)
					gs._yon = ekrana(hareket, 1.0)
				elif hedef_m.aydinlik and s.kilic_bekleme <= 0.0:
					gs._yeni["a"] = true
			elif yi < yollar.size():
				if ruh_yakin:
					if sp.distance_to(yollar[yi]) < 0.6:
						yi += 1
					if yi < yollar.size():
						hareket = _git(o, s, yollar[yi])
						gs._yon = ekrana(hareket, 1.0)
			else:
				yi = 0  # tarama bitti, bastan
		# --- ruh ---
		var hedef_r := sp
		if tip.begins_with("sabotaj"):
			sab_zaman += DT
			var rakip: MahzenSovalye = o.sovalyeler[1 - t]
			var rp := Vector2(rakip.u, rakip.v)
			match sab_durum:
				"ev":
					if (tip == "sabotaj" and r.kivilcim_bekleme <= 0.0) or (tip == "sabotaj_r2" and sab_zaman > 9.0):
						sab_durum = "git"
						sab_zaman = 0.0
				"git":
					hedef_r = rp
					if r.oda != t and Vector2(r.u, r.v).distance_to(rp) < 1.2:
						if tip == "sabotaj":
							gr._yeni["a"] = true
							sab_durum = "don"
						else:
							r2 = true
							if sab_zaman > 4.0 + 2.0:
								sab_durum = "don"
								sab_zaman = 0.0
					if tip == "sabotaj_r2" and r.oda != t:
						r2 = true
				"don":
					if r.oda == t and Vector2(r.u, r.v).distance_to(sp) < 1.0:
						sab_durum = "ev"
						sab_zaman = 0.0
		var rf := hedef_r - Vector2(r.u, r.v)
		gr._yon = ekrana(rf, rf.length() * 3.0)
		gr._bas["r2"] = r2

# --- kosu ---
var sonuc := []

var ayar_isik := -1.0
var ayar_sure := -1.0

# Kopya denge: .tres'e isik=/sure=/uzun uygulanmis hali.
func _denge_kopya(uzun: bool) -> MahzenDenge:
	var dd: MahzenDenge = load("res://betikler/mahzen_denge.tres").duplicate()
	if uzun:
		dd.tur_suresi = 400.0
	if ayar_sure > 0.0:
		dd.tur_suresi = ayar_sure
	if ayar_isik > 0.0:
		dd.isik_en_kucuk = ayar_isik
	return dd

func _oyun(tohum: int, uzun: bool) -> Node:
	var o: Node = load("res://sahneler/golge_mahzeni.tscn").instantiate()
	o.denge = _denge_kopya(uzun)
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = BotGirdi.new(i)
	return o

func tur(tohum: int, tip0: String, tip1: String, uzun: bool) -> Dictionary:
	var o := _oyun(tohum, uzun)
	var botlar := [Bot.new(), Bot.new()]
	botlar[0].kur(o, 0, tip0, tohum)
	botlar[1].kur(o, 1, tip1, tohum)
	var k := {"yakalanma": [0, 0], "fark": [0, 0], "kapandi": [0, 0], "kirma": [[], []], "yakalanma_z": [[], []],
		"kalkan_isabet": [0, 0], "kalkan": [0, 0], "kivilcim": [0, 0], "ruh_disarida": [0.0, 0.0], "r2_zaman": [0.0, 0.0],
		"isik_buyuk_zaman": [0.0, 0.0]}
	o.golem_yakaladi.connect(func(tt): k["yakalanma"][tt] += 1; k["yakalanma_z"][tt].append(o.oyun_zamani))
	o.golem_fark_etti.connect(func(oo): k["fark"][oo] += 1)
	o.muhur_kapandi.connect(func(tt, _s): k["kapandi"][tt] += 1)
	o.muhur_kirildi.connect(func(tt, _s): k["kirma"][tt].append(o.oyun_zamani))
	o.kalkan_vurdu.connect(func(tt, i): k["kalkan"][tt] += 1; k["kalkan_isabet"][tt] += (1 if i else 0))
	o.kivilcim_birakildi.connect(func(tt): k["kivilcim"][tt] += 1)
	o._process(DT)
	var n := 0
	while o.durum != "sonuc" and n < 60 * 500:
		if o.durum == "oyun" and not o.duraksiyor():
			for b in botlar:
				b.adim(o)
			for tt in 2:
				if o.ruhlar[tt].oda != tt:
					k["ruh_disarida"][tt] += DT
				if o.ruhlar[tt].yaricap > o.denge.golem_fark_esigi:
					k["isik_buyuk_zaman"][tt] += DT
		o._process(DT)
		n += 1
	k["goruldu"] = [botlar[0].goruldu_zaman, botlar[1].goruldu_zaman]
	k["bitis"] = o.oyun_zamani
	k["kazanan"] = o.kazanan
	k["kirik"] = [o.mahzen.kirik_sayisi(0), o.mahzen.kirik_sayisi(1)]
	k["puan"] = o.puan.duplicate()
	o.free()
	return k

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	var args := OS.get_cmdline_user_args()
	var tip0 := args[0] if args.size() > 0 else "r2siz"
	var tip1 := args[1] if args.size() > 1 else "bos"
	var n := int(args[2]) if args.size() > 2 else 20
	var uzun := false
	var ham := false
	for i in range(3, args.size()):
		var a: String = args[i]
		if a == "uzun":
			uzun = true
		elif a == "ham":
			ham = true
		elif a.begins_with("isik="):
			ayar_isik = float(a.substr(5))
		elif a.begins_with("sure="):
			ayar_sure = float(a.substr(5))
	var t0 := Time.get_ticks_msec()
	var turlar := []
	for tohum in n:
		var k := tur(tohum, tip0, tip1, uzun)
		turlar.append(k)
		if ham:
			print(JSON.stringify({"tohum": tohum, "k": k}))
	_ozet(turlar, tip0, tip1, uzun)
	_muhur_dagilimi()
	printerr("sure ms ", Time.get_ticks_msec() - t0)
	quit(0)

# --- ozet ---

func _oz(xs: Array) -> String:
	if xs.is_empty():
		return "-"
	var top := 0.0
	var mn := INF
	var mx := -INF
	for x in xs:
		top += x
		mn = minf(mn, x)
		mx = maxf(mx, x)
	return "ort %.1f / min %.1f / max %.1f (n=%d)" % [top / xs.size(), mn, mx, xs.size()]

func _yuzdelik(xs: Array, q: int) -> String:
	if xs.is_empty():
		return "-"
	var a := xs.duplicate()
	a.sort()
	return "%.1f" % a[clampi(int(ceil(q / 100.0 * a.size())) - 1, 0, a.size() - 1)]

func _ort(xs: Array) -> float:
	var top := 0.0
	for x in xs:
		top += x
	return top / maxf(xs.size(), 1)

# Ardisik iki yakalanma arasi <= 5 sn olanlarin sayisi (zincir).
func _zincir(z: Array) -> int:
	var c := 0
	for i in range(1, z.size()):
		if z[i] - z[i - 1] <= 5.0:
			c += 1
	return c

func _ozet(R: Array, tip0: String, tip1: String, uzun: bool) -> void:
	var d: MahzenDenge = _denge_kopya(uzun)
	print("== %s vs %s, %d tur%s (tur_suresi %.0f sn, isik_en_kucuk %.2f)" % [tip0, tip1, R.size(), " (uzun)" if uzun else "", d.tur_suresi, d.isik_en_kucuk])
	for t in 2:
		var uc := []
		var goruldu := []
		var bitirdi := 0
		for k in R:
			if k["kirik"][t] >= d.muhur_sayisi:
				uc.append(k["kirma"][t][-1])
				if k["kirma"][t][-1] <= d.tur_suresi and k["kazanan"] != 1 - t:
					bitirdi += 1
			if k["goruldu"][t] >= 0.0:
				goruldu.append(k["goruldu"][t])
		var yak := 0
		var fark := 0
		var kap := 0
		var zin := 0
		var kal := 0
		var kal_i := 0
		var kiv := 0
		var kirik := 0
		var disarida := 0.0
		var buyuk := 0.0
		for k in R:
			yak += k["yakalanma"][t]
			fark += k["fark"][t]
			kap += k["kapandi"][t]
			zin += _zincir(k["yakalanma_z"][t])
			kal += k["kalkan"][t]
			kal_i += k["kalkan_isabet"][t]
			kiv += k["kivilcim"][t]
			kirik += k["kirik"][t]
			disarida += k["ruh_disarida"][t]
			buyuk += k["isik_buyuk_zaman"][t]
		var nn := float(R.size())
		print(" T%d: 3 muhur suresi %s; 3. muhru sure icinde kirdi (rakip once bitirdiyse sayilmaz) %d/%d" % [t, _oz(uc), bitirdi, R.size()])
		var yz := []
		for q in [25, 50, 70, 85]:
			yz.append("p%d %s" % [q, _yuzdelik(uc, q)])
		var le := []
		for tt in [60, 65, 70, 75]:
			var c := 0
			for x in uc:
				if x <= tt:
					c += 1
			le.append("<=%d sn %%%.0f" % [tt, 100.0 * c / R.size()])
		print("     3 muhur suresi yuzdelikleri (bitirenler): %s; tum turlara gore: %s" % [", ".join(yz), ", ".join(le)])
		print("     tum muhurler goruldu (tarama) %s" % _oz(goruldu))
		print("     yakalanma ort %.2f (top %d), golem fark_etti ort %.2f, geri kapanan ort %.2f, zincir(<=5sn) top %d" % [yak / nn, yak, fark / nn, kap / nn, zin])
		print("     kalkan %d isabet %d, kivilcim %d, ruh disarida ort %.1f sn, isik>esik ort %.1f sn, kirik(son) ort %.2f" % [kal, kal_i, kiv, disarida / nn, buyuk / nn, kirik / nn])
	var kz := [0, 0, 0]
	var bitis := []
	var bitis_tam := []
	var bitis_dolan := []
	var dolan := 0
	var kullanim := 0.0
	for k in R:
		kz[k["kazanan"]] += 1
		bitis.append(k["bitis"])
		if k["bitis"] >= d.tur_suresi - 0.01:
			dolan += 1
			bitis_dolan.append(k["bitis"])
		else:
			bitis_tam.append(k["bitis"])
		kullanim += minf(k["bitis"], d.tur_suresi) / d.tur_suresi
	print(" kazanan: T0 %d + T1 %d + berabere %d = %d; sure dolan %d; tur suresi kullanimi ort %%%.0f" % [kz[0], kz[1], kz[2], kz[0] + kz[1] + kz[2], dolan, 100.0 * kullanim / R.size()])
	print(" bitis ort: tamamlanan turlar %.1f sn (n=%d); sure dolan turlar %.1f sn (n=%d); hepsi %.1f sn" % [_ort(bitis_tam) if bitis_tam.size() > 0 else 0.0, bitis_tam.size(), _ort(bitis_dolan) if bitis_dolan.size() > 0 else 0.0, bitis_dolan.size(), _ort(bitis)])
	# R2'siz tarama geometrik referansi: serit genisligi 2*r, ruh sovalyenin yaninda (isik yaricapi en kucuk)
	var r := d.isik_en_kucuk
	var seritler := ceili(d.oda_eni / (2.0 * r))
	var arasi := (d.oda_eni - 2.0 * r) / maxf(seritler - 1, 1)
	var yol := seritler * (d.oda_boyu - 2.0 * r) + (seritler - 1) * arasi
	print(" geometrik tarama referansi (tam tarama, en kotu durum): %d serit, %.1f m yol, %.1f sn @ %.1f m/sn" % [seritler, yol, yol / d.sovalye_hizi, d.sovalye_hizi])

func _muhur_dagilimi() -> void:
	var d: MahzenDenge = _denge_kopya(false)
	var rng := RandomNumberGenerator.new()
	var arka := 0
	var rota := 0
	var toplam := 0
	var izgara := []
	izgara.resize(16)
	izgara.fill(0)
	for t in 500:
		rng.seed = t
		var mm := Mahzen.new(d)
		mm.muhurleri_yerlestir(rng)
		for mu in mm.muhurler[0]:
			var p: Vector2 = mm.yerel(0, Vector2(mu.u, mu.v))
			toplam += 1
			if p.y > d.oda_boyu * 0.5:
				arka += 1
			izgara[clampi(int(p.y / 4.0), 0, 3) * 4 + clampi(int(p.x / 4.0), 0, 3)] += 1
			var en_d := INF
			for i in d.devriye.size():
				var q := Geometry2D.get_closest_point_to_segment(p, d.devriye[i], d.devriye[(i + 1) % d.devriye.size()])
				en_d = minf(en_d, p.distance_to(q))
			if en_d < d.isik_en_kucuk:
				rota += 1
	print("== muhur dagilimi (500 tohum, %d muhur): arka yari (v>%.0f) %%%.0f, devriye rotasina < %.1f m %%%.0f" % [toplam, d.oda_boyu * 0.5, 100.0 * arka / toplam, d.isik_en_kucuk, 100.0 * rota / toplam])
	for ky in range(3, -1, -1):
		var l := ""
		for kx in 4:
			l += " %5.1f%%" % (100.0 * izgara[ky * 4 + kx] / toplam)
		print("   v%2d-%2d:%s" % [ky * 4, ky * 4 + 4, l])
