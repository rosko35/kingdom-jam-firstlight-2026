extends Node2D

# Tur akisi: geri sayim -> oyun -> sonuc (plan Asama 2 / 2.7).

# --- Ses icin olay sinyalleri (ses calmaz; ses betigi bunlara baglanir, plan 9) ---
signal geri_sayim_degisti(kalan: int)          # 3, 2, 1
signal tur_basladi
signal odun_isi_degisti(takim: int, isi: int)  # tam sayi degisince
signal odun_tutustu(takim: int)
signal odun_kurtarildi(takim: int)
signal odun_yandi(takim: int)
signal yeni_odun(takim: int)                   # diz cokme bitti, cadinin yeni odunu elde
signal sondurdu(takim: int)
signal enerji_yetersiz(takim: int)
signal ruzgar_verdi(takim: int)
signal alev_birakti(takim: int)
signal sunak_yandi(takim: int, sira: int)      # sira: 0, 1, 2 (kacinci sunak)
signal sicradi(takim: int)
signal indi(takim: int)
signal atildi(takim: int)
signal takim_bitirdi(takim: int, sira: int)    # sira: 1 = bitise ilk varan
signal takim_yandi(takim: int)
signal tur_bitti(puanlar: Array)
signal duraklatildi_degisti(durum: bool)

const IX := 0.70710678
const IY := 0.35355339
const U_OFS := 64.0      # golgelendirici veri dokusunda negatif deger olmasin diye
const V_OFS := 512.0
const ENCOK_KUTU := 72
# Godot'da U-iki-nokta icin ad yok; kod tusun unicode degeridir.
const TUS_U_IKI_NOKTA := 0x00DC
# Bolunmus ekran: yarinin icinde kadrajlanacak alan (px, yariya gore). Ustte takim paneli var.
const YARI_EN := 960.0
const YARI_ALAN := Rect2(70.0, 200.0, 820.0, 820.0)
# Tek ekran: kadrajlanacak alan (px). Ustte takim panelleri (y 36-172) ve ilerleme cubugu,
# altta tus ipuclari (y >= 1015) var; karakterler bu alanin icinde kalir.
const TEK_ALAN := Rect2(30.0, 186.0, 1860.0, 822.0)

@export var denge: Denge
# sovalye1, ruh1, sovalye2, ruh2 -> kol cihaz numaralari (plan 5.2)
@export var cihazlar: Array[int] = [0, 1, 2, 3]
# tek basina test icin klavye duzenleri; -1 = kapali
@export var klavyeler: Array[int] = [0, 1, 2, 3]

var parkur: Parkur
var sovalyeler: Array = []
var ruhlar: Array = []
var girdiler: Array = []
var titresim := Titresim.new()

var zaman := 0.0
var geri_sayim := 3.0
var durum := "geri_sayim"
var duraklatildi := false
var lav_v := -4.0
var puan := [0, 0]
var sonuc_metni := ""
var bitis_sirasi: Array = []
var simule_edildi := false   # bu kare oyun simulasyonu ilerledi mi (kisa duraksamada hayir)

# Tek ekran kamerasi
var olcek := 80.0
var kam_px := Vector2.ZERO
var _kam_merkez := Vector2.ZERO
var _olcek_hedef := 80.0
# Bolunmus ekran: yari t = takim t'nin kamerasi
var bolunmus := false
var yari_olcek := [74.0, 74.0]
var yari_kam_px := [Vector2.ZERO, Vector2.ZERO]
var _yari_merkez := [Vector2.ZERO, Vector2.ZERO]

var _sarsinti := [0.0, 0.0]   # takim basina; tek ekranda en buyugu kullanilir
var _duraksama := 0.0         # kisa duraksama (hit-stop) kalan sure
var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _onceki: Array = []       # takim basina onceki kare durumu (olay sinyalleri icin)
var _onceki_geri_sayim := -1
var _izlenen_kollar: Array = []   # tur basladiginda bagli olan kollar
var _kopuk_kollar: Array = []
var sahte_kollar = null           # yalnizca test: null degilse bagli kol listesi budur

var _zemin: ColorRect
var _mat: ShaderMaterial
var _zeminler: Array = []     # yari basina ColorRect (tek ekranda 1)
var _malzemeler: Array = []
var _engel_imgler: Array = []
var _engel_doklar: Array = []
var _karakterler: Node2D
var _katmanlar: Array = []    # karakter katmanlari (bolunmus ekranda yari basina 1)
var _arayuz: Control

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/denge.tres")
	bolunmus = denge.bolunmus_ekran
	var argv := OS.get_cmdline_user_args()
	if argv.has("--tek"):
		bolunmus = false
	elif argv.has("--bolunmus"):
		bolunmus = true
	parkur = Parkur.new(denge)
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	_karakterleri_kur()

	# Dugumler sahne dosyasinda duruyor (editorde gorunsun diye), burada yalnizca baglaniyor.
	_zemin = $Zemin
	_zemin.size = Vector2(1920, 1080)
	_mat = _zemin.material as ShaderMaterial
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://efektler/zemin.gdshader")
		_zemin.material = _mat
	_zeminler = [_zemin]
	_malzemeler = [_mat]
	_karakterler = $Karakterler
	_karakterler.oyun = self
	_katmanlar = [_karakterler]

	if bolunmus:
		_bolunmus_kur()

	for m in _malzemeler:
		var img := Image.create_empty(3, ENCOK_KUTU, false, Image.FORMAT_RGBAF)
		_engel_imgler.append(img)
		_engel_doklar.append(ImageTexture.create_from_image(img))
		_malzeme_kur(m, _engel_doklar[_engel_doklar.size() - 1])

	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	_arayuz.size = Vector2(1920, 1080)

	kamera_otur()
	var atlas: Texture2D = await Dokular.atlas(self)
	for m in _malzemeler:
		m.set_shader_parameter("atlas", atlas)
	_ekran_al()

func _malzeme_kur(m: ShaderMaterial, dok: ImageTexture) -> void:
	m.set_shader_parameter("rampa", Dokular.rampa())
	m.set_shader_parameter("engeller", dok)
	m.set_shader_parameter("serit0_u", parkur.serit_u[0])
	m.set_shader_parameter("serit1_u", parkur.serit_u[1])
	m.set_shader_parameter("serit_yari", denge.serit_genisligi * 0.5)
	m.set_shader_parameter("ayirici_yari", denge.serit_ayirici_genisligi * 0.5)
	m.set_shader_parameter("bitis_v", denge.parkur_uzunlugu)

# Ekran dikey ikiye bolunur: her yarinin kendi zemin dikdortgeni (ayri malzeme ornegi) ve
# kendi karakter katmani var. Iki yari toplamda yine 1920x1080 piksel cizer.
func _bolunmus_kur() -> void:
	_zemin.size = Vector2(YARI_EN, 1080)
	var z2 := ColorRect.new()
	z2.name = "Zemin2"
	z2.color = _zemin.color
	z2.position = Vector2(YARI_EN, 0.0)
	z2.size = Vector2(YARI_EN, 1080)
	var m2 := _mat.duplicate() as ShaderMaterial
	z2.material = m2
	add_child(z2)
	move_child(z2, _zemin.get_index() + 1)
	_zeminler.append(z2)
	_malzemeler.append(m2)

	# Karakterler yarisinin disina tasmasin: kirpan Control'un icine alinir.
	# Katman kuresel ekran koordinatinda cizer, bu yuzden Control'un konumu geri alinir.
	_katmanlar.clear()
	for t in 2:
		var kirp := Control.new()
		kirp.name = "Yari%d" % t
		kirp.clip_contents = true
		kirp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kirp.position = Vector2(YARI_EN * t, 0.0)
		kirp.size = Vector2(YARI_EN, 1080)
		add_child(kirp)
		move_child(kirp, z2.get_index() + 1 + t)
		var k: Node2D
		if t == 0:
			k = _karakterler
			k.reparent(kirp, false)
		else:
			k = _karakterler.get_script().new()
			k.name = "Karakterler2"
			k.kaynak = _karakterler      # parcaciklar bir kez hesaplanir
			kirp.add_child(k)
		k.oyun = self
		k.yari = t
		k.position = Vector2(-YARI_EN * t, 0.0)
		_katmanlar.append(k)

func _karakterleri_kur() -> void:
	sovalyeler.clear()
	ruhlar.clear()
	_onceki.clear()
	for t in 2:
		var s := Sovalye.new(t, parkur.serit_u[t])
		var r := Ruh.new(t, parkur.serit_u[t])
		sovalyeler.append(s)
		ruhlar.append(r)
		_onceki.append(_durum_ozeti(t, s))

func _durum_ozeti(t: int, s: Sovalye) -> Dictionary:
	return {"z": s.z, "atilma": s.atilma_kalan, "tutustu": s.tutustu, "diz": s.diz_kalan,
			"yandi": s.yandi, "isi": roundi(s.isi), "sunak": parkur.sunak_yandi[t].duplicate()}

# Ekran goruntusu araci icin sahte girdi: cubuk ve tuslar betikten verilir (oyunda kullanilmaz).
class EkranGirdisi extends Girdi:
	var cubuk := Vector2.ZERO
	var basilacak := {}
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return cubuk
	func basili(_ad: String) -> bool:
		return false
	func yeni_basildi(ad: String) -> bool:
		var v: bool = basilacak.get(ad, false)
		basilacak[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass

var _ekran_kos := false      # ekran araci: sovalyeler ileri kosar, ruhlar arkalarindan gelir
var ekran_dondur := false    # ekran araci: simulasyon durur (karsilastirma goruntuleri ayni kare olsun)

func _arg_f(argv: PackedStringArray, ad: String, varsayilan: float) -> float:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return float(argv[i + 1])
	return varsayilan

func _arg_s(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return argv[i + 1]
	return ""

# Hata ayiklama: Godot --path . -- --ekran /yol/ekran.png --sure 4
#   --v 40        : iki sovalyeyi v=40'a koy (oyun baslamis sayilir)
#   --u 1.5       : sovalyeler serit ortasindan bu kadar yana (m)
#   --fark 20     : mavi sovalye kirmizidan bu kadar metre onde (--v ile)
#   --ruh-karsi   : mavi ruh rakip seritte (--v ile)
#   --ruh-uzak 12 : mavi ruh sovalyesinin bu kadar onunde (bag siniri, --v ile)
#   --lav 6       : lav kirmizi sovalyenin bu kadar metre gerisinde (--v ile, varsayilan 12)
#   --tek / --bolunmus : denge.bolunmus_ekran'i bu kosu icin ezer
#   --belirginlik N    : denge.karakter_belirginlik'i bu kosu icin ezer (0 / 1 / 2)
#   --kos              : sovalyeler ileri kosar, ruhlar arkalarindan gelir
#   --atil T / --sicra T : T. saniyede iki sovalye atilir / sicrar (--kos ile)
#   --kirp yol.png     : mavi sovalye + ruh cevresi 600x400, 2x buyutulmus
#   --kirp-takim 1     : kirpim mavi yerine kirmizi takimin cevresinden
#   --seri N ARALIK    : --kirp'i N kez ARALIK sn arayla alip yan yana koyar (kosu serisi)
#   --ab KLASOR        : simulasyonu dondurup ayni karede kip 0/1/2 icin tam ekran + kirpim kaydeder
#   --fps-olc          : dikey esitlemeyi kapatip --sure boyunca ortalama FPS'i olcer
func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var i := argv.find("--ekran")
	if i < 0 or i + 1 >= argv.size():
		return
	var sure := _arg_f(argv, "--sure", 4.0)
	if argv.has("--belirginlik"):
		denge.karakter_belirginlik = int(_arg_f(argv, "--belirginlik", 2.0))
	if argv.has("--fps-olc"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var k := argv.find("--v")
	if k >= 0 and k + 1 < argv.size():
		var hedef := float(argv[k + 1])
		var fark := _arg_f(argv, "--fark", 0.0)
		for t in 2:
			var tv := hedef + (fark if t == 0 else 0.0)
			sovalyeler[t].v = tv
			sovalyeler[t].u = parkur.serit_u[t] + _arg_f(argv, "--u", 0.0)
			ruhlar[t].v = tv - 1.5
			ruhlar[t].u = sovalyeler[t].u - 0.8
		if argv.has("--ruh-karsi"):
			ruhlar[0].u = parkur.serit_u[1] - 1.0
			ruhlar[0].v = sovalyeler[0].v + 2.0
			sovalyeler[0].u = parkur.serit_u[0] + 3.0
		if argv.has("--ruh-uzak"):
			ruhlar[0].u = sovalyeler[0].u
			ruhlar[0].v = sovalyeler[0].v + _arg_f(argv, "--ruh-uzak", 12.0)
		var lg := argv.find("--lav")
		lav_v = hedef - (float(argv[lg + 1]) if lg >= 0 and lg + 1 < argv.size() else 12.0)
		if lg >= 0:
			zaman = denge.lav_gecikmesi   # lav akiyor sayilsin
		durum = "oyun"
		geri_sayim = 0.0
		_onceki_geri_sayim = 0
		kamera_otur()
	if argv.has("--kos") or argv.has("--atil") or argv.has("--sicra"):
		_ekran_kos = argv.has("--kos")
		for g in 4:
			girdiler[g] = EkranGirdisi.new(g, -1)
		for t in 2:
			if _ekran_kos:
				girdiler[t * 2].cubuk = Vector2(0.0, -1.0)
		var atil := _arg_f(argv, "--atil", -1.0)
		if atil >= 0.0:
			get_tree().create_timer(atil).timeout.connect(func() -> void:
				girdiler[0].basilacak["b"] = true
				girdiler[2].basilacak["b"] = true)
		var sicra := _arg_f(argv, "--sicra", -1.0)
		if sicra >= 0.0:
			get_tree().create_timer(sicra).timeout.connect(func() -> void:
				girdiler[0].basilacak["a"] = true
				girdiler[2].basilacak["a"] = true)
	var olc := argv.has("--fps-olc")
	var kare := 0
	var baslangic := Time.get_ticks_usec()
	var en_uzun := 0
	var onceki := baslangic
	var seri := int(_arg_f(argv, "--seri", 0.0))
	var kirpimlar: Array = []
	var aralik := 0.0
	if seri > 0:
		var si := argv.find("--seri")
		aralik = float(argv[si + 2]) if si + 2 < argv.size() else 0.1
		sure = maxf(sure - aralik * (seri - 1), 0.1)
	while (Time.get_ticks_usec() - baslangic) / 1000000.0 < sure:
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		en_uzun = maxi(en_uzun, simdi - onceki)
		onceki = simdi
		kare += 1
	var gecen := (Time.get_ticks_usec() - baslangic) / 1000000.0
	await RenderingServer.frame_post_draw
	if olc:
		print("FPS olcumu: ortalama %.1f  (%d kare / %.2f sn)  en uzun kare %.1f ms  olcek %.1f  karakter cizimi %.2f ms" % [
				kare / gecen, kare, gecen, en_uzun / 1000.0, olcek, _karakterler.cizim_ms])
	print("FPS: %d  parcacik: %d  bolunmus: %s  olcek: %s" % [Engine.get_frames_per_second(),
			_karakterler._parcalar.size(), bolunmus, str(yari_olcek) if bolunmus else str(olcek)])
	get_viewport().get_texture().get_image().save_png(argv[i + 1])
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		if seri > 0:
			kirpimlar.append(_kirpim(300, 400))
			for n in seri - 1:
				await get_tree().create_timer(aralik).timeout
				await RenderingServer.frame_post_draw
				kirpimlar.append(_kirpim(300, 400))
			var serit := Image.create_empty(600 * seri, 800, false, kirpimlar[0].get_format())
			for n in seri:
				serit.blit_rect(kirpimlar[n], Rect2i(0, 0, 600, 800), Vector2i(600 * n, 0))
			serit.save_png(kirp)
		else:
			_kirpim(600, 400).save_png(kirp)
	var ab := _arg_s(argv, "--ab")
	if ab != "":
		ekran_dondur = true
		var adlar := ["0_eski", "A_neon", "B_kontur"]
		var onek := _arg_s(argv, "--ab-onek")
		for kip in 3:
			denge.karakter_belirginlik = kip
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if onek == "":
				get_viewport().get_texture().get_image().save_png(ab + "/tam_%s.png" % ["0", "A", "B"][kip])
			_kirpim(600, 400).save_png(ab + "/%skarakter_%s.png" % [onek, adlar[kip]])
	get_tree().quit()

# Mavi sovalye ile ruhunun ortasindan en x boy px kesit, 2x en yakin komsu buyutme.
func _kirpim(en: int, boy: int) -> Image:
	var img := get_viewport().get_texture().get_image()
	var kt := int(_arg_f(OS.get_cmdline_user_args(), "--kirp-takim", 0.0))
	var s: Sovalye = sovalyeler[kt]
	var r: Ruh = ruhlar[kt]
	var orta := (_izdusum(s.u, s.v, 1.1) + _izdusum(r.u, r.v, r.z)) * 0.5 * olcek - kam_px
	var x := clampi(int(orta.x) - en / 2, 0, 1920 - en)
	var y := clampi(int(orta.y) - boy / 2, 0, 1080 - boy)
	var parca := img.get_region(Rect2i(x, y, en, boy))
	parca.resize(en * 2, boy * 2, Image.INTERPOLATE_NEAREST)
	return parca


func _izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * 0.8660254)

# Bagli kol listesi. Test icin sahte_kollar doldurulursa o kullanilir.
func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(d: bool) -> void:
	if duraklatildi == d:
		return
	duraklatildi = d
	if d:
		_duraksama = 0.0
	duraklatildi_degisti.emit(d)

# Kisa duraksama (hit-stop): simulasyon kisa sure durur, kendiliginden devam eder.
func duraksat() -> void:
	if duraklatildi:
		return
	_duraksama = maxf(_duraksama, denge.duraksama_suresi)

func duraksiyor() -> bool:
	return _duraksama > 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 20.0)
	var donuk := _duraksama > 0.0 and not duraklatildi
	if donuk:
		# girdi okunmaz: duraksama sirasinda basilan tus bittiginde yeni basilmis sayilir
		_duraksama = maxf(0.0, _duraksama - dt)
	else:
		for g in girdiler:
			g.guncelle()
		# Options: dort oyuncudan herhangi biri, yalnizca oyun sirasinda (plan 2.8)
		if durum == "oyun":
			for g in girdiler:
				if g.yeni_basildi("options"):
					duraklat(not duraklatildi)
					break
	# Tekrar oyna: her an U (iki noktali), sonuc ekraninda dort oyuncudan birinin Carpi'si.
	# Turkce Q klavyede U tusu US duzeninin "[" yerindedir; ikisini de kabul ediyoruz.
	# (Test kolayligi; planda yok, takim isterse kaldirilir.)
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if durum == "sonuc" and _sonuc_zaman > 0.8 and not donuk:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()

	simule_edildi = not duraklatildi and not donuk and not ekran_dondur
	if _ekran_kos:
		# ekran araci: ruh sovalyesinin biraz arkasinda ve yaninda kalir
		for t in 2:
			var s: Sovalye = sovalyeler[t]
			var r: Ruh = ruhlar[t]
			var d := Vector2(s.u - 0.8 - r.u, s.v - 1.2 - r.v)
			var c := d.normalized() * clampf(d.length(), 0.0, 1.0) if d.length() > 0.05 else Vector2.ZERO
			girdiler[t * 2 + 1].cubuk = Vector2(c.x, -c.y)
	var oyun_acik := durum == "oyun" and simule_edildi
	if simule_edildi:
		zaman += dt
		match durum:
			"geri_sayim":
				geri_sayim -= dt
				var n := int(ceil(geri_sayim))
				if n != _onceki_geri_sayim and n > 0:
					geri_sayim_degisti.emit(n)
				_onceki_geri_sayim = n
				if geri_sayim <= 0.0:
					durum = "oyun"
					zaman = 0.0
					_kollari_izle()
					tur_basladi.emit()
			"oyun":
				parkur.guncelle(dt)
				_olaylar()
				_lav(dt)
			"sonuc":
				_sonuc_zaman += dt

	if simule_edildi:
		for t in 2:
			sovalyeler[t].guncelle(dt, girdiler[t * 2], parkur, denge, oyun_acik, lav_v)
			ruhlar[t].guncelle(dt, girdiler[t * 2 + 1], sovalyeler[t], parkur, denge, oyun_acik)
			if sovalyeler[t].bitirdi and not bitis_sirasi.has(t):
				bitis_sirasi.append(t)
				sovalyeler[t].bitis_suresi = zaman
				takim_bitirdi.emit(t, bitis_sirasi.size())
			if oyun_acik:
				_olay_sinyalleri(t)
			_onceki[t] = _durum_ozeti(t, sovalyeler[t])
		if durum == "oyun":
			_sonucu_kontrol()
	titresim.guncelle(dt, self)
	_kamera(dt)
	_cizim_guncelle()

# Onceki kareyle karsilastirip ses sinyallerini yayar; tutusma ve yanma kisa duraksama verir.
func _olay_sinyalleri(t: int) -> void:
	var s: Sovalye = sovalyeler[t]
	var r: Ruh = ruhlar[t]
	var o: Dictionary = _onceki[t]
	if s.yandi and not o["yandi"]:
		duraksat()
		takim_yandi.emit(t)
		return
	if o["z"] <= 0.0 and s.z > 0.0:
		sicradi.emit(t)
	elif o["z"] > 0.0 and s.z <= 0.0:
		indi.emit(t)
	if s.atilma_kalan > o["atilma"]:
		atildi.emit(t)
	if s.tutustu and not o["tutustu"]:
		_sars(t, 6.0)
		duraksat()
		odun_tutustu.emit(t)
	if r.kurtardi:
		odun_kurtarildi.emit(t)
	elif o["tutustu"] and not s.tutustu and s.diz_kalan > 0.0:
		odun_yandi.emit(t)
	if o["diz"] > 0.0 and s.diz_kalan <= 0.0:
		yeni_odun.emit(t)
	var isi := roundi(s.isi)
	if isi != o["isi"]:
		odun_isi_degisti.emit(t, isi)
	if r.sondurdu:
		sondurdu.emit(t)
	if r.enerji_yetmedi:
		enerji_yetersiz.emit(t)
	if r.ruzgar_verdi:
		ruzgar_verdi.emit(t)
	if r.birakti:
		alev_birakti.emit(t)
	var sunaklar: Array = parkur.sunak_yandi[t]
	for i in sunaklar.size():
		if sunaklar[i] and not o["sunak"][i]:
			sunak_yandi.emit(t, i)

func _sars(t: int, guc: float) -> void:
	_sarsinti[t] = maxf(_sarsinti[t], guc)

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
				_sars(t, 3.0 + 4.0 * guc)
				girdiler[t * 2].titret(0.25 * guc, 0.5 * guc, 0.3)

# Tur basladiginda bagli olan kollar izlenir; hic bagli olmayan kol oyunu durdurmaz.
func _kollari_izle() -> void:
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	var bagli := bagli_kollar()
	for g in girdiler:
		if bagli.has(g.cihaz) and not _izlenen_kollar.has(g.cihaz):
			_izlenen_kollar.append(g.cihaz)

# Izlenen bir kol koparsa (bir kez) duraklat; geri takilinca yeniden izlenir.
func _kol_kontrol() -> void:
	if durum != "oyun" or _izlenen_kollar.is_empty():
		return
	var bagli := bagli_kollar()
	for c in _izlenen_kollar:
		if not bagli.has(c):
			if not _kopuk_kollar.has(c):
				_kopuk_kollar.append(c)
				duraklat(true)
		else:
			_kopuk_kollar.erase(c)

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
	tur_bitti.emit(puan.duplicate())

# Turu bastan baslatir (test icin; planda yok).
func tur_sifirla() -> void:
	parkur = Parkur.new(denge)
	_karakterleri_kur()
	zaman = 0.0
	geri_sayim = 3.0
	durum = "geri_sayim"
	duraklat(false)
	lav_v = -4.0
	puan = [0, 0]
	sonuc_metni = ""
	bitis_sirasi.clear()
	_sarsinti = [0.0, 0.0]
	_duraksama = 0.0
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	titresim.hepsini_durdur(self)
	_karakterler.temizle()
	kamera_otur()

func _ad(t: int) -> String:
	return "MAVI" if t == 0 else "KIRMIZI"

func _sarsinti_ofseti(guc: float) -> Vector2:
	return Vector2(sin(zaman * 97.0) * guc, cos(zaman * 113.0) * guc)

# Kamerayi yumusatmadan hedefine oturtur (tur basi, test, ekran goruntusu).
func kamera_otur() -> void:
	if bolunmus:
		_kamera(1.0)
		return
	var kutu := kadraj_kutusu()
	_olcek_hedef = clampf(minf(TEK_ALAN.size.x / maxf(kutu.size.x, 0.001),
			TEK_ALAN.size.y / maxf(kutu.size.y, 0.001)), denge.kamera_uzak, denge.kamera_yakin)
	olcek = _olcek_hedef
	_kam_merkez = kutu.get_center()
	_kamera(0.0)

func _kamera(dt: float) -> void:
	for t in 2:
		_sarsinti[t] = maxf(0.0, _sarsinti[t] - dt * 14.0)
	if bolunmus:
		_kamera_bolunmus(dt)
		return
	var kutu := kadraj_kutusu()
	var hedef := kutu.get_center()
	var istenen := clampf(minf(TEK_ALAN.size.x / maxf(kutu.size.x, 0.001),
			TEK_ALAN.size.y / maxf(kutu.size.y, 0.001)), denge.kamera_uzak, denge.kamera_yakin)
	# Olu bolge: hedef olcek ancak belirgin fark olunca (iki yonde de) yenilenir; boylece
	# serit icindeki kucuk kaymalar ve ruhun gezinmesi olcegi oynatmaz. Kutunun 0,4 birimlik
	# payi ve TEK_ALAN'in ekran kenarina olan payi, uzaklasmadaki bu kucuk gecikmeyi karsilar.
	if istenen < _olcek_hedef * (1.0 - denge.kamera_olu_bolge) \
			or istenen > _olcek_hedef * (1.0 + denge.kamera_olu_bolge) \
			or (istenen != _olcek_hedef and (istenen <= denge.kamera_uzak or istenen >= denge.kamera_yakin)):
		_olcek_hedef = istenen
	var hiz := denge.kamera_uzaklasma_hizi if _olcek_hedef < olcek else denge.kamera_yakinlasma_hizi
	olcek = lerpf(olcek, _olcek_hedef, 1.0 - exp(-dt * hiz))
	if absf(olcek - _olcek_hedef) < 0.02:
		olcek = _olcek_hedef
	_kam_merkez = _kam_merkez.lerp(hedef, 1.0 - exp(-dt * denge.kamera_yumusatma))

	var sars := _sarsinti_ofseti(maxf(_sarsinti[0], _sarsinti[1]))
	kam_px = (_kam_merkez * olcek - TEK_ALAN.get_center() + sars).round()

# Tek ekran kadraji (izdusum biriminde): yanmamis sovalyeler (bas ustundeki isi gostergesi dahil),
# ruhlari, ondeki sovalyenin onundeki yol, arkadakinin biraz gerisi ve yakinsa lav.
# Ziplama ve ruhun suzulmesi kutuyu oynatmasin diye sabit yukseklikler kullanilir.
func kadraj_kutusu() -> Rect2:
	var izle := []
	for t in 2:
		if not sovalyeler[t].yandi:
			izle.append(t)
	if izle.is_empty():
		izle = [0, 1]
	var on := -INF
	var arka := INF
	var noktalar := []
	for t in izle:
		var s: Sovalye = sovalyeler[t]
		var r: Ruh = ruhlar[t]
		noktalar.append(_izdusum(s.u, s.v, 0.0))
		noktalar.append(_izdusum(s.u, s.v, 3.3))        # bas + isi cubugu + "ODUN YANIYOR"
		if not s.bitirdi:
			noktalar.append(_izdusum(r.u, r.v, denge.ruh_yuksekligi - 1.1))
			noktalar.append(_izdusum(r.u, r.v, denge.ruh_yuksekligi + 1.0))
		on = maxf(on, s.v)
		arka = minf(arka, s.v)
	if durum != "sonuc":
		# Ondeki yol ve arkadaki pay her seritte ayri, fark acildikca SUREKLI kuculur
		# (ondekine/arkadakine "esitse ekle" demek fark 0'dan ayrilinca kadraji ziplatiyordu).
		var lav_agirlik := 0.0
		if zaman >= denge.lav_gecikmesi and durum == "oyun":
			lav_agirlik = clampf((denge.kamera_lav_gorus - (arka - lav_v)) / 3.0, 0.0, 1.0)
		for t in izle:
			var sv: float = sovalyeler[t].v
			var ileri := sv + maxf(0.0, denge.kamera_ileri - (on - sv))
			noktalar.append(_izdusum(parkur.serit_u[t], minf(ileri, denge.parkur_uzunlugu + 3.0), 0.0))
			var geri := sv - maxf(0.0, denge.kamera_geri - (sv - arka))
			# lav yaklasinca (3 m'lik gecisle) kadraja alinir
			geri = lerpf(geri, minf(geri, lav_v - 1.0), lav_agirlik * clampf(1.0 - (sv - arka) / 3.0, 0.0, 1.0))
			noktalar.append(_izdusum(parkur.serit_u[t], geri, 0.0))
	var kutu := Rect2(noktalar[0], Vector2.ZERO)
	for p in noktalar:
		kutu = kutu.expand(p)
	return kutu.grow(0.4)

# Her yari kendi sovalyesini ve ruhunu, sovalyenin onundeki yolu ve yakinsa lavi kadrajlar.
# Takim yanmis / bitirmisse yalnizca sovalyenin kaldigi yer.
func _kamera_bolunmus(dt: float) -> void:
	for t in 2:
		var s: Sovalye = sovalyeler[t]
		var r: Ruh = ruhlar[t]
		var noktalar := [_izdusum(s.u, s.v, 0.0), _izdusum(s.u, s.v, 2.2)]
		if not (s.yandi or s.bitirdi):
			noktalar.append(_izdusum(r.u, r.v, 0.0))
			noktalar.append(_izdusum(r.u, r.v, r.z + 0.6))
			noktalar.append(_izdusum(s.u, s.v + denge.bolunmus_ileri_gorus, 0.0))
			var arka := s.v - denge.bolunmus_geri_gorus
			if zaman >= denge.lav_gecikmesi and s.v - lav_v < denge.bolunmus_lav_gorus:
				arka = minf(arka, lav_v - 1.0)
			noktalar.append(_izdusum(s.u, arka, 0.0))
		var kutu := Rect2(noktalar[0], Vector2.ZERO)
		for p in noktalar:
			kutu = kutu.expand(p)
		var hedef := kutu.get_center()
		var hedef_olcek := minf(YARI_ALAN.size.x / maxf(kutu.size.x, 0.001),
				YARI_ALAN.size.y / maxf(kutu.size.y, 0.001))
		hedef_olcek = clampf(hedef_olcek, denge.bolunmus_uzak, denge.bolunmus_yakin)
		yari_olcek[t] = lerpf(yari_olcek[t], hedef_olcek, minf(1.0, dt * 3.0))
		_yari_merkez[t] = _yari_merkez[t].lerp(hedef, minf(1.0, dt * denge.kamera_yumusatma))
		# kam_px kuresel ekran pikseli cinsinden: yarinin kadraj alaninin ortasina oturur
		var ekran_merkez := Vector2(YARI_EN * t, 0.0) + YARI_ALAN.get_center()
		yari_kam_px[t] = (_yari_merkez[t] * yari_olcek[t] - ekran_merkez
				+ _sarsinti_ofseti(_sarsinti[t])).round()
	# tek ekran degiskenleri de dolu kalsin (yari 0)
	olcek = yari_olcek[0]
	kam_px = yari_kam_px[0]

# Yarinin dunyada gordugu v araligi (engel listesini kisaltmak icin)
func _yari_v(t: int) -> Vector2:
	var ol: float = yari_olcek[t] if bolunmus else olcek
	var kp: Vector2 = yari_kam_px[t] if bolunmus else kam_px
	var en := YARI_EN if bolunmus else 1920.0
	var merkez_px := Vector2(en * t + en * 0.5, 540.0)
	var p := (merkez_px + kp) / ol
	var v_merkez := (p.x / IX - p.y / IY) * 0.5
	var menzil := (en * 0.5 / IX + 540.0 / IY) * 0.5 / ol + 6.0
	return Vector2(v_merkez, menzil)

func _cizim_guncelle() -> void:
	for i in _malzemeler.size():
		var m: ShaderMaterial = _malzemeler[i]
		var kutular: Array
		if bolunmus:
			var vm := _yari_v(i)
			kutular = _kutular(vm.x, vm.y)
			m.set_shader_parameter("kam_px", yari_kam_px[i])
			m.set_shader_parameter("olcek", yari_olcek[i])
		else:
			var vm0 := _yari_v(0)
			kutular = _kutular(vm0.x, vm0.y)
			m.set_shader_parameter("kam_px", kam_px)
			m.set_shader_parameter("olcek", olcek)
		_engelleri_yukle(kutular, _engel_imgler[i], _engel_doklar[i], m)
		m.set_shader_parameter("lav_v", lav_v)
		m.set_shader_parameter("zaman", zaman)

func _kutular(v_merkez: float, menzil: float) -> Array:
	var hedefler := [ruhlar[0].hedef, ruhlar[1].hedef]
	var kutular: Array = parkur.gorunur_kutular(v_merkez, hedefler, menzil)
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
	return kutular

func _engelleri_yukle(kutular: Array, img: Image, dok: ImageTexture, m: ShaderMaterial) -> void:
	var n := mini(kutular.size(), ENCOK_KUTU)
	for i in n:
		var k: Array = kutular[i]
		var renk: Color = k[9] if k.size() > 9 else Figur.TAKIM_RENGI[0]
		if k.size() <= 9 and k[8] > 0.5:
			# isaretli engel: hangi seritte oldugundan takim rengini bul
			renk = Figur.TAKIM_RENGI[1] if (k[1] + k[3]) * 0.5 > 0.0 else Figur.TAKIM_RENGI[0]
		img.set_pixel(0, i, Color(float(k[0]), k[1] + U_OFS, k[2] + V_OFS, k[3] + U_OFS))
		img.set_pixel(1, i, Color(k[4] + V_OFS, k[5], k[6], k[7]))
		img.set_pixel(2, i, Color(k[8], renk.r, renk.g, renk.b))
	dok.update(img)
	m.set_shader_parameter("engel_sayisi", n)

func _exit_tree() -> void:
	titresim.hepsini_durdur(self)
