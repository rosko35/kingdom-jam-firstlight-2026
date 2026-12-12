extends Node2D

# Tur akisi: geri sayim -> oyun -> sonuc (plan Asama 2 / 2.7).

const IX := 0.70710678
const IY := 0.35355339
const U_OFS := 64.0      # golgelendirici veri dokusunda negatif deger olmasin diye
const V_OFS := 512.0
const ENCOK_KUTU := 72
# Godot'da U-iki-nokta icin ad yok; kod tusun unicode degeridir.
const TUS_U_IKI_NOKTA := 0x00DC

@export var denge: Denge
# sovalye1, ruh1, sovalye2, ruh2 -> kol cihaz numaralari (plan 5.2)
@export var cihazlar: Array[int] = [0, 1, 2, 3]
# tek basina test icin klavye duzenleri; -1 = kapali
@export var klavyeler: Array[int] = [0, 1, 2, 3]

var parkur: Parkur
var sovalyeler: Array = []
var ruhlar: Array = []
var girdiler: Array = []

var zaman := 0.0
var geri_sayim := 3.0
var durum := "geri_sayim"
var duraklatildi := false
var lav_v := -4.0
var puan := [0, 0]
var sonuc_metni := ""
var bitis_sirasi: Array = []

var olcek := 86.0
var kam_px := Vector2.ZERO
var _kam_merkez := Vector2.ZERO
var _sarsinti := 0.0
var _onceki_tutustu := [false, false]
var _sonuc_zaman := 0.0
var _yeniden_onceki := false

var _zemin: ColorRect
var _mat: ShaderMaterial
var _engel_img: Image
var _engel_dok: ImageTexture
var _karakterler: Node2D
var _arayuz: Control

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/denge.tres")
	parkur = Parkur.new(denge)
	for t in 2:
		var s := Sovalye.new(t, parkur.serit_u[t])
		var r := Ruh.new(t, parkur.serit_u[t])
		sovalyeler.append(s)
		ruhlar.append(r)
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))

	_zemin = ColorRect.new()
	_zemin.size = Vector2(1920, 1080)
	_zemin.color = Color.BLACK
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://efektler/zemin.gdshader")
	_zemin.material = _mat
	add_child(_zemin)

	_engel_img = Image.create_empty(3, ENCOK_KUTU, false, Image.FORMAT_RGBAF)
	_engel_dok = ImageTexture.create_from_image(_engel_img)

	_mat.set_shader_parameter("rampa", Dokular.rampa())
	_mat.set_shader_parameter("engeller", _engel_dok)
	_mat.set_shader_parameter("serit0_u", parkur.serit_u[0])
	_mat.set_shader_parameter("serit1_u", parkur.serit_u[1])
	_mat.set_shader_parameter("serit_yari", denge.serit_genisligi * 0.5)
	_mat.set_shader_parameter("ayirici_yari", denge.serit_ayirici_genisligi * 0.5)
	_mat.set_shader_parameter("bitis_v", denge.parkur_uzunlugu)

	_karakterler = Node2D.new()
	_karakterler.set_script(load("res://betikler/karakter_katmani.gd"))
	_karakterler.oyun = self
	add_child(_karakterler)

	var katman := CanvasLayer.new()
	add_child(katman)
	_arayuz = Control.new()
	_arayuz.set_script(load("res://betikler/arayuz.gd"))
	_arayuz.oyun = self
	_arayuz.size = Vector2(1920, 1080)
	katman.add_child(_arayuz)

	_kam_merkez = _izdusum(0.0, 6.0, 0.0)
	_mat.set_shader_parameter("atlas", await Dokular.atlas(self))
	_ekran_al()

# Hata ayiklama: Godot --path . -- --ekran /yol/ekran.png --sure 4
func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var i := argv.find("--ekran")
	if i < 0 or i + 1 >= argv.size():
		return
	var sure := 4.0
	var j := argv.find("--sure")
	if j >= 0 and j + 1 < argv.size():
		sure = float(argv[j + 1])
	var k := argv.find("--v")
	if k >= 0 and k + 1 < argv.size():
		var hedef := float(argv[k + 1])
		for t in 2:
			sovalyeler[t].v = hedef
			ruhlar[t].v = hedef - 1.5
		lav_v = hedef - 12.0
		durum = "oyun"
		geri_sayim = 0.0
	await get_tree().create_timer(sure).timeout
	await RenderingServer.frame_post_draw
	print("FPS: %d  parcacik: %d" % [Engine.get_frames_per_second(), _karakterler._parcalar.size()])
	get_viewport().get_texture().get_image().save_png(argv[i + 1])
	get_tree().quit()

func _izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * 0.8660254)

func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 20.0)
	for g in girdiler:
		g.guncelle()
	if girdiler[0].yeni_basildi("options") or girdiler[2].yeni_basildi("options"):
		duraklatildi = not duraklatildi
	# Tekrar oyna: her an U (iki noktali), sonuc ekraninda dort oyuncudan birinin Carpi'si.
	# Turkce Q klavyede U tusu US duzeninin "[" yerindedir; ikisini de kabul ediyoruz.
	# (Test kolayligi; planda yok, takim isterse kaldirilir.)
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if durum == "sonuc" and _sonuc_zaman > 0.8:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	if _kol_koptu():
		duraklatildi = true

	var oyun_acik := durum == "oyun" and not duraklatildi
	if not duraklatildi:
		zaman += dt
		match durum:
			"geri_sayim":
				geri_sayim -= dt
				if geri_sayim <= 0.0:
					durum = "oyun"
					zaman = 0.0
			"oyun":
				parkur.guncelle(dt)
				_olaylar()
				_lav(dt)
			"sonuc":
				_sonuc_zaman += dt

	for t in 2:
		sovalyeler[t].guncelle(dt, girdiler[t * 2], parkur, denge, oyun_acik, lav_v)
		ruhlar[t].guncelle(dt, girdiler[t * 2 + 1], sovalyeler[t], parkur, denge, oyun_acik)
		if sovalyeler[t].bitirdi and not bitis_sirasi.has(t):
			bitis_sirasi.append(t)
			sovalyeler[t].bitis_suresi = zaman
		if sovalyeler[t].tutustu and not _onceki_tutustu[t]:
			_sarsinti = maxf(_sarsinti, 6.0)
		_onceki_tutustu[t] = sovalyeler[t].tutustu

	if durum == "oyun":
		_sonucu_kontrol()
	_kamera(dt)
	_engelleri_yukle()
	_mat.set_shader_parameter("kam_px", kam_px)
	_mat.set_shader_parameter("olcek", olcek)
	_mat.set_shader_parameter("lav_v", lav_v)
	_mat.set_shader_parameter("zaman", zaman)

# Yakindaki gayzer puskurmesi ve kopru cokusu kamerayi sarsar, kolu titretir (plan 7.3 / 9.7)
func _olaylar() -> void:
	for e in parkur.engeller:
		if e.olay == "":
			continue
		for t in 2:
			var s: Sovalye = sovalyeler[t]
			if s.yandi:
				continue
			var uzak: float = absf(e.v - s.v)
			if uzak < 14.0:
				var guc: float = 1.0 - uzak / 14.0
				_sarsinti = maxf(_sarsinti, 3.0 + 4.0 * guc)
				girdiler[t * 2].titret(0.25 * guc, 0.5 * guc, 0.3)

func _kol_koptu() -> bool:
	for i in 4:
		var g: Girdi = girdiler[i]
		if g.klavye < 0 and not g.bagli():
			return true
	return false

func _lav(dt: float) -> void:
	if zaman < denge.lav_gecikmesi:
		return
	var onde := -1000.0
	for t in 2:
		if not sovalyeler[t].yandi:
			onde = maxf(onde, sovalyeler[t].v)
	var oran := clampf(maxf(onde, 0.0) / denge.parkur_uzunlugu, 0.0, 1.0)
	lav_v += lerpf(denge.lav_baslangic_hizi, denge.lav_bitis_hizi, oran) * dt
	if onde > -999.0:
		lav_v = maxf(lav_v, onde - denge.lav_en_cok_geride)

func _sonucu_kontrol() -> void:
	for t in 2:
		if not (sovalyeler[t].bitirdi or sovalyeler[t].yandi):
			return
	durum = "sonuc"
	var a: Sovalye = sovalyeler[0]
	var b: Sovalye = sovalyeler[1]
	if a.bitirdi and b.bitirdi:
		var ilk := 0 if a.bitis_suresi <= b.bitis_suresi else 1
		puan[ilk] = denge.puan_birinci
		puan[1 - ilk] = denge.puan_ikinci
		sonuc_metni = "%s takim once vardi" % _ad(ilk)
	elif a.bitirdi or b.bitirdi:
		var k := 0 if a.bitirdi else 1
		puan[k] = denge.puan_birinci
		puan[1 - k] = 0
		sonuc_metni = "%s takim bitise vardi, digeri yandi" % _ad(k)
	else:
		if absf(a.v - b.v) < 0.01:
			puan = [denge.puan_daha_uzak, denge.puan_daha_uzak]
			sonuc_metni = "Iki takim da ayni yerde yandi"
		else:
			var u := 0 if a.v > b.v else 1
			puan[u] = denge.puan_daha_uzak
			puan[1 - u] = 0
			sonuc_metni = "Iki takim da yandi, %s takim daha uzaga gitti" % _ad(u)

# Turu bastan baslatir (test icin; planda yok).
func tur_sifirla() -> void:
	parkur = Parkur.new(denge)
	sovalyeler.clear()
	ruhlar.clear()
	for t in 2:
		sovalyeler.append(Sovalye.new(t, parkur.serit_u[t]))
		ruhlar.append(Ruh.new(t, parkur.serit_u[t]))
	zaman = 0.0
	geri_sayim = 3.0
	durum = "geri_sayim"
	duraklatildi = false
	lav_v = -4.0
	puan = [0, 0]
	sonuc_metni = ""
	bitis_sirasi.clear()
	_sarsinti = 0.0
	_sonuc_zaman = 0.0
	_onceki_tutustu = [false, false]
	_karakterler.temizle()
	_kamera(1.0)

func _ad(t: int) -> String:
	return "MAVI" if t == 0 else "KIRMIZI"

func _kamera(dt: float) -> void:
	var p0 := _izdusum(sovalyeler[0].u, sovalyeler[0].v, 0.0)
	var p1 := _izdusum(sovalyeler[1].u, sovalyeler[1].v, 0.0)
	var canli := []
	for t in 2:
		if not sovalyeler[t].yandi:
			canli.append(t)
	var hedef: Vector2
	var fark: Vector2
	if canli.size() == 1:
		hedef = _izdusum(sovalyeler[canli[0]].u, sovalyeler[canli[0]].v, 0.0)
		fark = Vector2(6.0, 3.0)
	else:
		hedef = (p0 + p1) * 0.5
		fark = (p0 - p1).abs()
	# kadraji biraz ileri kaydir: lav altta, onde en az iki engel gorunur
	hedef += _izdusum(0.0, denge.kamera_ileri, 0.0) - _izdusum(0.0, 0.0, 0.0)

	var olcek_x := 1920.0 * 0.52 / maxf(fark.x, 0.001)
	var olcek_y := 1080.0 * 0.46 / maxf(fark.y, 0.001)
	var hedef_olcek := clampf(minf(olcek_x, olcek_y), denge.kamera_uzak, denge.kamera_yakin)
	olcek = lerpf(olcek, hedef_olcek, minf(1.0, dt * 3.0))
	_kam_merkez = _kam_merkez.lerp(hedef, minf(1.0, dt * denge.kamera_yumusatma))

	_sarsinti = maxf(0.0, _sarsinti - dt * 14.0)
	var sars := Vector2(
		sin(zaman * 97.0) * _sarsinti,
		cos(zaman * 113.0) * _sarsinti)
	kam_px = (_kam_merkez * olcek - Vector2(960.0, 540.0) + sars).round()

func _engelleri_yukle() -> void:
	var v_merkez: float = (sovalyeler[0].v + sovalyeler[1].v) * 0.5
	var hedefler := [ruhlar[0].hedef, ruhlar[1].hedef]
	var kutular: Array = parkur.gorunur_kutular(v_merkez, hedefler)
	# lavin on dalgasindan yukselen alev
	var le: float = parkur.serit_u[1] + denge.serit_genisligi * 0.5 + 1.5
	kutular.append([8, -le, lav_v - 0.9, le, lav_v, 1.0, 2.0, 0.0, 0.0])
	for t in 2:
		var s: Sovalye = sovalyeler[t]
		if s.yandi:
			continue
		var r: Ruh = ruhlar[t]
		var c: Color = Figur.TAKIM_RENGI[t]
		# sirttaki odun: isindikca isik, tutusunca alev sutunu
		if s.tutustu:
			kutular.append([9, s.u - 0.34, s.v - 0.34, s.u + 0.34, s.v + 0.34, 1.0, 1.5, 1.05, 0.0])
		else:
			var guc: float = (s.isi / denge.isi_ust_siniri) * 0.7
			if guc > 0.08:
				kutular.append([7, s.u - 0.3, s.v - 0.3, s.u + 0.3, s.v + 0.3, guc, 0.0, 0.0, 0.0])
		# tutusan odun ruhun hedefiyse sovalyenin cevresini isaretle
		if r.odun_hedefte:
			kutular.append([7, s.u - 0.65, s.v - 0.65, s.u + 0.65, s.v + 0.65, 0.35, 0.0, 0.0, 1.0])
			kutular[kutular.size() - 1].append(c)
		if r.sondurme_etkisi() > 0.0:
			kutular.append([7, r.u - 0.4, r.v - 0.4, r.u + 0.4, r.v + 0.4, 0.5, 0.0, 0.0, 0.0])
	var n := mini(kutular.size(), ENCOK_KUTU)
	for i in n:
		var k: Array = kutular[i]
		var renk: Color = k[9] if k.size() > 9 else Figur.TAKIM_RENGI[0]
		if k.size() <= 9 and k[8] > 0.5:
			# isaretli engel: hangi seritte oldugundan takim rengini bul
			renk = Figur.TAKIM_RENGI[1] if (k[1] + k[3]) * 0.5 > 0.0 else Figur.TAKIM_RENGI[0]
		_engel_img.set_pixel(0, i, Color(float(k[0]), k[1] + U_OFS, k[2] + V_OFS, k[3] + U_OFS))
		_engel_img.set_pixel(1, i, Color(k[4] + V_OFS, k[5], k[6], k[7]))
		_engel_img.set_pixel(2, i, Color(k[8], renk.r, renk.g, renk.b))
	_engel_dok.update(_engel_img)
	_mat.set_shader_parameter("engel_sayisi", n)
