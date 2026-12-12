class_name SavasSovalye
extends RefCounted

# Son Savas sovalyesi (kilic + kalkan; Figur.sovalye(s, true) ile cizilir).
# Iksir fazi: kazaninin basinda durur, Carpi ile karistirir (ritim son_savas.gd'de).
# Duello (12 Aralik hizli tempo taslagi):
#   sol cubuk kosu (ekrana gore), Carpi kisa = hafif vurus, Carpi basili = yuklu agir vurus,
#   Kare parry, R2 atilma, Kare+Carpi birlikte (bag dolu, ruh yakin) = bag hamlesi.
#   Erken basilan tus girdi_tamponu kadar saklanir. Isabet/parry cozumu son_savas.gd'de.
# Saldiri zaman cizelgesi: saldiri = "", hazirlik, yuk, etkin, toparlanma; saldiri_tur = hafif, agir, bag.
# Hafif vurus basista hemen baslar (hazirlik); tus hafif_tutma_esigi'nden uzun tutulursa yuklemeye
# gecer, birakilinca yuk >= agir_yuk_esigi ise agir vurus, degilse hafif vurus cikar.

var takim := 0
var u := 0.0
var v := 0.0
var z := 0.0
var yon := 0.0
var adim := 0.0
# Durum (Figur pozu): bekleme, dovus, kosu, hizli_kosu, hafif, agir_yuk, agir, savas_atilma, parry,
# bag, sendeleme, sersem, karistirma, olum, zafer
var durum := "bekleme"
# Figur / karakter_katmani uyumu (Alev Diyari alanlari; burada kullanilmaz)
var sarili := false
var isi := 0.0
var tutustu := false
var vurus_faz := 0.0     # Figur: hafif vurus 0..1 (gerilme 0,30, savurma 0,30-0,62, takip, durus)
var kalkan_faz := 0.0    # Figur: kalkan itisi (parry)
var guclu := false       # guclu kilic (Figur parlak namlu cizer)
# Son Savas poz verileri (Figur.sovalye s.get ile okur; diger oyunlarda yok)
var agir_faz := 0.0      # agir vurus 0..1 (tepe 0,25, inis 0,25-0,55, toparlanma)
var yuk_orani := 0.0     # yukleme 0..1 (1 = agir vurus hazir)
var bag_faz := 0.0       # bag hamlesi 0..1 (hazirlik 0..0,45, savurma 0,45-0,7)
var isabet_yerel := Vector2.ZERO   # son darbenin itme yonu, sovalyenin yerel ekseninde (x yan, y ileri)
var isabet_guc := 0.0    # sendeleme pozunun siddeti 0..1
var kilic_isik := 0      # 0 normal, 1 yuk (kor), 2 bag (takim renginde)
var titre := 0.0         # yuk hazirken kilic titremesi (m)

var can := 100.0
var olu := false
# saldiri
var saldiri := ""        # "", hazirlik, yuk, etkin, toparlanma
var saldiri_tur := ""    # hafif, agir, bag
var saldiri_t := 0.0
var saldiri_sureleri := Vector3.ZERO   # bu savurusun hazirlik, etkin, toparlanma sureleri (hiza gore)
var saldiri_cozuldu := false           # bu savurus isabet etti / savusturuldu / iskaladi
var saldiri_isabet := false            # bu savurus isabet etti (toparlanma iptal edilebilir)
var bonus_kalan := 0.0                 # mukemmel parry sonrasi bonus hasar penceresi
var tutma_t := -1.0      # Carpi basili tutuluyor: basildigindan beri gecen (-1 = birakildi)
var son_tutma := 0.0     # son birakilista ne kadar tutulmustu
var hamle_kalan := 0.0   # vurustaki ileri adim
var hamle_hiz := 0.0
# parry
var parry_t := -1.0      # pencere basindan beri gecen (-1 = pencere yok)
var parry_bekleme := 0.0
var d_parry_toplam := 0.2   # parry_t'nin silinecegi an (pencere); duello_guncelle denge'den yazar
# atilma
var atilma_kalan := 0.0
var atilma_yon := Vector2.ZERO
var atilma_hiz := 0.0
var atilma_bekleme := 0.0
var atilma_sonrasi := 99.0   # atilma bittiginden beri
var dokunulmaz_kalan := 0.0
# bag
var bag := 0.0
var bag_hazir_bildirildi := false
# girdi tamponu ve Kare+Carpi kombo saati (basildigindan beri gecen; -1 / 99 = yok)
var tampon := {"a": -1.0, "b": -1.0, "r2": -1.0}
var kombo_a := 99.0
var kombo_b := 99.0
# durumlar
var sendeleme_kalan := 0.0
var sersem_kalan := 0.0
var itme_hiz := Vector2.ZERO
var itme_kalan := 0.0
var hiz_kalan := 0.0     # hiz iksiri
var hiz_bonus := 0.0
var donma_kalan := 0.0   # dondurma iksiri
var donma := 0.0
var dikende := false
var karistirma_faz := 0.0   # muhurleme pozu (0..1), Carpi'da baslar (kod adi eski "karistirma")
# Dag olaylari (son_savas.gd her kare yazar)
var ruzgar := Vector2.ZERO       # esen ruzgarin surukleme hizi (m/sn)
var buzda := false               # buz bolgesinde: kayar, itme uzar
var kayma_v := Vector2.ZERO      # buzda tasinan hiz
# Ucurum: dusus ve ruhun geri getirmesi
var dusus_kalan := 0.0           # > 0: dusus + geri getirme suruyor
var dusus_t := 0.0
var dusus_bas := Vector2.ZERO    # dustugu yer
var dusus_hedef := Vector2.ZERO  # inis yeri
var dusus_olumcul := false       # dusus cani bitirdi: geri gelmez
var inis_kalan := 0.0            # indikten sonra dokunulmazlik
# Denetim #01 (Ali karari 3): ruh dusus aninda yakindaysa geri getirme kisalir (son_savas.gd yazar).
var geri_sure := 0.0             # bu dususun geri getirme suresi (kurtarmada yakin_geri_getirme_suresi)
var son_dusus_yakin := false     # bu dususu ruh Carpi'siyla kurtardi mi (efekt / HUD / olcum okur)
# Ali karari 8: kurtarma ruhun TUSUNA bagli. "" pencere acik, "ruh" kurtarildi, "uzak" pencere kapandi
# (tam 25 hasar, 0,75 sn), "kapandi" tur bitti / son vurus yuzunden karar gerekmedi.
var kurtarma_karari := ""
var dusus_a := 0.0               # dusus (ucuruma kayma) evresinin uzunlugu; kurtarmada kisalir
var donus_bas := Vector2.ZERO    # geri tasimanin basladigi yer
var donus_z := -3.2              # geri tasimanin basladigi yukseklik
var dusus_olay := false          # bu dusus dag olayi kaynakli (olay son cani almaz, karar 5 + 11)
# Ani olum (Ali karari 10): hasar bu cana kadar iner (kilic isabeti haric).
var can_tabani := 0.0
# Denetim #01 (Ali karari 5): son itmenin kaynagi ("oyuncu" varsayilan, "kilic", "nesne", "bag", "olay")
var son_itme_kaynak := ""
var son_itme_t := -99.0          # itmenin yapildigi an (saat)
var saat := 0.0                  # sovalyenin kendi saati (sayaclar toplar; son_itme_t ile kiyaslanir)
var _d: SavasDenge

# Bu karenin olaylari (son_savas.gd sinyale / efekte cevirir):
# savurdu, parry, atilma, yuk, yuk_hazir, agir_birakti, bag_basladi, bag_uzak, iska_agir, iska_bag
var olaylar: Array = []
var savurdu := false
var parry_basladi := false
var hareket_ediyor := false

const IX := 0.70710678
const IY := 0.35355339

func _init(p_takim: int, p: Vector2, d: SavasDenge) -> void:
	takim = p_takim
	u = p.x
	v = p.y
	can = d.can
	_d = d
	yon = atan2(-p.y, -p.x) if p.length() > 0.01 else 0.0

func p() -> Vector2:
	return Vector2(u, v)

func ileri() -> Vector2:
	return Vector2(cos(yon), sin(yon))

# Hareket ve saldiri hizi carpani (hiz iksiri, dondurma)
func hiz_carpani() -> float:
	var k := 1.0
	if hiz_kalan > 0.0:
		k *= 1.0 + hiz_bonus
	if donma_kalan > 0.0:
		k *= 1.0 - donma
	return k

func eylemsiz() -> bool:
	return sendeleme_kalan > 0.0 or sersem_kalan > 0.0 or olu or dusuyor()

# Atilma, dusus ve inisten sonraki koruma: kilic, nesne ve dag olaylari iskalar
func dokunulmaz() -> bool:
	return dokunulmaz_kalan > 0.0 or dusuyor() or inis_kalan > 0.0

func dusuyor() -> bool:
	return dusus_kalan > 0.0

# Ucurumdan dustu: ruhu onu hedef'e geri getirir (olumcul ise gelmez). Ali karari 8: dusus aninda yakinlik
# bakilmaz; ilk kurtarma_penceresi suresince ruh Carpi'ya basarsa kurtar() cagrilir, basmazsa pencere
# kapanir (pencere_kapat) ve varsayilan (uzun) geri getirme gecerli olur.
func dus(hedef: Vector2, d: SavasDenge, olumcul: bool) -> void:
	geri_sure = d.geri_getirme_suresi
	son_dusus_yakin = false
	kurtarma_karari = ""
	dusus_a = d.dusme_suresi
	dusus_bas = p()
	var disari := dusus_bas.normalized() * 0.7 if dusus_bas.length() > 0.01 else Vector2(0.7, 0.0)
	donus_bas = dusus_bas + disari
	donus_z = -3.2
	dusus_hedef = hedef
	dusus_olumcul = olumcul
	dusus_olay = false
	dusus_t = 0.0
	dusus_kalan = dusus_a + geri_sure
	saldiri_iptal()
	parry_t = -1.0
	tutma_t = -1.0
	atilma_kalan = 0.0
	itme_kalan = 0.0
	kayma_v = Vector2.ZERO
	sendeleme_kalan = 0.0
	sersem_kalan = 0.0
	for ad in tampon:
		tampon[ad] = -1.0
	isabet_yerel = Vector2(0.0, -1.0)
	isabet_guc = 1.0

# Olcum / test sozlesmesi: dusus_t anindaki pencere durumu
func kurtarma_durumu(t: float) -> Dictionary:
	var acik := dusuyor() and not dusus_olumcul and kurtarma_karari == "" and _d != null and t <= _d.kurtarma_penceresi
	return {"acik": acik, "kalan": maxf(0.0, _d.kurtarma_penceresi - t) if acik else 0.0}

# Ruhun kurtarma penceresi acik mi (dusus basladi, karar verilmedi, olumcul degil, pencere suruyor)
func kurtarma_acik(d: SavasDenge) -> bool:
	return dusuyor() and not dusus_olumcul and kurtarma_karari == "" and dusus_t <= d.kurtarma_penceresi

# Ruh Carpi'ya yakindan bastı: dusus o anda biter, kisa geri getirme o noktadan baslar.
func kurtar(d: SavasDenge) -> void:
	kurtarma_karari = "ruh"
	son_dusus_yakin = true
	geri_sure = d.yakin_geri_getirme_suresi
	dusus_a = dusus_t
	donus_bas = p()
	donus_z = z
	dusus_kalan = geri_sure

# Pencere kapandi (ruh basmadi ya da uzaktaydi): varsayilan geri getirme suresiyle devam; olumcul ise gelmez.
func pencere_kapat(_d: SavasDenge, olumcul: bool) -> void:
	kurtarma_karari = "uzak"
	if olumcul:
		dusus_olumcul = true

# Dusus animasyonu: once kenardan disari kayip ucuruma duser (z eksi), sonra ruhun isigiyla
# yay cizerek inis yerine tasinir. Doner: bu kare indi mi.
func _dusus_adimi(dt: float, d: SavasDenge) -> bool:
	dusus_t += dt
	var a := dusus_a
	var disari := donus_bas - dusus_bas
	if dusus_t < a or dusus_olumcul:
		var k := dusus_t / maxf(a, 0.001)
		var q := dusus_bas + disari * minf(k, 1.0)
		u = q.x
		v = q.y
		z = -3.2 * k * k
		durum = "sendeleme"
		adim += dt * 6.0
		if dusus_olumcul:
			dusus_kalan = maxf(dusus_kalan, 1.0)   # olen sovalye dusmeye devam eder (cizim)
			z = maxf(z, -8.0)
		else:
			dusus_kalan = maxf(0.0, a + geri_sure - dusus_t)
		return false
	var k2 := clampf((dusus_t - a) / maxf(geri_sure, 0.001), 0.0, 1.0)
	var e := k2 * k2 * (3.0 - 2.0 * k2)
	var q2 := donus_bas.lerp(dusus_hedef, e)
	u = q2.x
	v = q2.y
	z = lerpf(donus_z, 0.0, e) + sin(k2 * PI) * 2.2
	durum = "dovus"
	adim += dt * 1.5
	dusus_kalan = maxf(0.0, a + geri_sure - dusus_t)
	if dusus_kalan <= 0.0:
		u = dusus_hedef.x
		v = dusus_hedef.y
		z = 0.0
		inis_kalan = d.inis_dokunulmaz
		olaylar.append("indi")
		return true
	return false

func atiliyor() -> bool:
	return atilma_kalan > 0.0

func parry_penceresinde(d: SavasDenge) -> bool:
	return parry_t >= 0.0 and parry_t <= d.parry_penceresi

func bag_dolu(d: SavasDenge) -> bool:
	return bag >= d.bag_en_cok - 0.001

func bag_ekle(miktar: float, d: SavasDenge) -> void:
	bag = clampf(bag + miktar, 0.0, d.bag_en_cok)

func saldiri_iptal() -> void:
	saldiri = ""
	saldiri_tur = ""
	saldiri_t = 0.0
	vurus_faz = 0.0
	agir_faz = 0.0
	bag_faz = 0.0
	yuk_orani = 0.0
	hamle_kalan = 0.0
	saldiri_isabet = false

func sendelet(sure: float) -> void:
	sendeleme_kalan = maxf(sendeleme_kalan, sure)
	saldiri_iptal()
	parry_t = -1.0

func sersemlet(sure: float) -> void:
	sersem_kalan = maxf(sersem_kalan, sure)
	saldiri_iptal()
	parry_t = -1.0

func it(yon_v: Vector2, mesafe: float, sure: float, kaynak := "oyuncu") -> void:
	if yon_v.length() < 0.001 or dusuyor():
		return
	son_itme_kaynak = kaynak
	son_itme_t = saat
	# dag olaylari: buzda itme uzar; ruzgar yonundeki itme uzar
	if buzda and _d != null:
		mesafe *= _d.buz_itme_carpani
	if ruzgar.length() > 0.001 and _d != null:
		mesafe *= 1.0 + _d.ruzgar_itme_carpani * maxf(0.0, yon_v.normalized().dot(ruzgar.normalized()))
	itme_hiz = yon_v.normalized() * mesafe / maxf(sure, 0.001)
	itme_kalan = sure
	# sendeleme pozu: itme yonu yerel eksende (x yan, y ileri)
	var n := yon_v.normalized()
	var f := ileri()
	isabet_yerel = Vector2(n.x * -f.y + n.y * f.x, n.dot(f))
	isabet_guc = clampf(mesafe / 3.0, 0.45, 1.0)

# Cubuk (ekran) -> dunya yonu: ekranda yukari = (-u, +v). MahzenSovalye ile ayni.
static func ekran_yonu(c: Vector2) -> Vector2:
	if c.length() < 0.001:
		return Vector2.ZERO
	var h := Vector2((c.x / IX + c.y / IY) * 0.5, (c.x / IX - c.y / IY) * 0.5)
	return h.normalized() * minf(c.length(), 1.0)

# Zamanlayicilar (her fazda)
func sayaclar(dt: float) -> void:
	savurdu = false
	parry_basladi = false
	hareket_ediyor = false
	olaylar.clear()
	saat += dt
	bonus_kalan = maxf(0.0, bonus_kalan - dt)
	parry_bekleme = maxf(0.0, parry_bekleme - dt)
	sendeleme_kalan = maxf(0.0, sendeleme_kalan - dt)
	sersem_kalan = maxf(0.0, sersem_kalan - dt)
	hiz_kalan = maxf(0.0, hiz_kalan - dt)
	donma_kalan = maxf(0.0, donma_kalan - dt)
	atilma_bekleme = maxf(0.0, atilma_bekleme - dt)
	dokunulmaz_kalan = maxf(0.0, dokunulmaz_kalan - dt)
	inis_kalan = maxf(0.0, inis_kalan - dt)
	atilma_sonrasi += dt
	isabet_guc = maxf(0.0, isabet_guc - dt * 2.0)
	karistirma_faz = maxf(0.0, karistirma_faz - dt * 3.0)
	for ad in tampon:
		if tampon[ad] >= 0.0:
			tampon[ad] += dt
	kombo_a += dt
	kombo_b += dt
	if parry_t >= 0.0:
		parry_t += dt
		if parry_t > d_parry_toplam:
			parry_t = -1.0

# Iksir fazi: kazanin basinda durur, kazana bakar.
func iksir_guncelle(dt: float, kazan: Kazan) -> void:
	sayaclar(dt)
	yon = lerp_angle(yon, atan2(kazan.v - v, kazan.u - u), minf(1.0, dt * 10.0))
	durum = "karistirma"
	adim += dt * (1.2 + 6.0 * karistirma_faz)
	vurus_faz = 0.0
	kalkan_faz = 0.0

# Gecis: duello yerine yuru
func yuru(dt: float, hedef: Vector2, hiz: float) -> void:
	sayaclar(dt)
	var f := hedef - p()
	if f.length() > 0.05:
		var adim_v := f.normalized() * minf(f.length(), hiz * dt)
		u += adim_v.x
		v += adim_v.y
		yon = lerp_angle(yon, atan2(f.y, f.x), minf(1.0, dt * 10.0))
		durum = "hizli_kosu"
		adim += dt * (8.0 + hiz * 1.2)
	else:
		durum = "dovus"
		adim += dt * 1.2

func _tamponda(ad: String, d: SavasDenge) -> bool:
	return tampon[ad] >= 0.0 and tampon[ad] <= d.girdi_tamponu

func _tuket(ad: String) -> void:
	tampon[ad] = -1.0

# Duello hareketi ve girdileri. rakip: yonelme yardimi; ruh: bag hamlesi (yakinlik). Isabet cozumu disarida.
func duello_guncelle(dt: float, g: Girdi, d: SavasDenge, arena: SavasArena, rakip: SavasSovalye,
		ruh: SavasRuh = null) -> void:
	d_parry_toplam = d.parry_penceresi
	sayaclar(dt)
	if dusuyor():
		# ucurum: girdi yok, ruh geri getiriyor
		_dusus_adimi(dt, d)
		vurus_faz = 0.0
		kalkan_faz = 0.0
		kilic_isik = 0
		hareket_ediyor = false
		return
	z = 0.0
	if olu:
		durum = "olum"
		vurus_faz = 0.0
		kalkan_faz = 0.0
		kilic_isik = 0
		return
	var k := hiz_carpani()
	# --- girdi: tampon, kombo saati, Carpi'nin basili suresi ---
	for ad in ["a", "b", "r2"]:
		if g.yeni_basildi(ad):
			tampon[ad] = 0.0
			if ad == "a":
				kombo_a = 0.0
			elif ad == "b":
				kombo_b = 0.0
	if tutma_t >= 0.0:
		if g.basili("a"):
			tutma_t += dt
		else:
			son_tutma = tutma_t
			tutma_t = -1.0
	# --- saldiri zaman cizelgesi ---
	_cizelge(dt, d, rakip, k)
	# --- itme (isabet, sarkac) ---
	if itme_kalan > 0.0:
		var ad2 := minf(dt, itme_kalan)
		itme_kalan -= dt
		var q := arena.engelleri_coz(p() + itme_hiz * ad2, d.sovalye_yaricapi)
		u = q.x
		v = q.y
	# --- atilma ---
	if atilma_kalan > 0.0:
		var ad3 := minf(dt, atilma_kalan)
		atilma_kalan -= dt
		var q3 := arena.engelleri_coz(p() + atilma_yon * atilma_hiz * ad3, d.sovalye_yaricapi)
		u = q3.x
		v = q3.y
		yon = atan2(atilma_yon.y, atilma_yon.x)
		hareket_ediyor = true
		if atilma_kalan <= 0.0:
			atilma_kalan = 0.0
			atilma_sonrasi = 0.0
	# --- eylem secimi ---
	_girdiler(g, d, rakip, ruh, k)
	# --- kosu ---
	var serbest := not eylemsiz() and atilma_kalan <= 0.0
	var h := ekran_yonu(g.yon()) if serbest else Vector2.ZERO
	var hiz := d.sovalye_hizi * k
	if saldiri == "yuk":
		hiz *= d.agir_yuk_hiz_carpani
	elif saldiri != "":
		hiz *= d.saldiri_hareket_carpani
	if saldiri_tur == "bag":
		hiz = 0.0
	if parry_t >= 0.0:
		hiz = 0.0
	if dikende:
		hiz *= 1.0 - d.diken_yavaslatma
	var once := p()
	# buz: hiz istenene yavas yaklasir (kayar); buz disinda aninda
	var istenen := h * hiz
	if buzda and atilma_kalan <= 0.0:
		kayma_v = kayma_v.lerp(istenen, 1.0 - exp(-dt * d.buz_kavrama))
	else:
		kayma_v = istenen
	var hedef := once + kayma_v * dt
	# ruzgar surukler (atilmanin dokunulmazligi suresince degil)
	if dokunulmaz_kalan <= 0.0 and atilma_kalan <= 0.0:
		hedef += ruzgar * dt
	# vurustaki ileri adim
	if hamle_kalan > 0.0:
		var ad4 := minf(dt, hamle_kalan)
		hamle_kalan -= dt
		var on := ileri() * hamle_hiz * ad4
		# rakibin icine yurumesin: temas mesafesinde durur
		if rakip != null and not rakip.olu and (rakip.p() - hedef).length() < d.sovalye_yaricapi * 2.0 + 0.15 \
				and on.dot(rakip.p() - hedef) > 0.0:
			on = Vector2.ZERO
		hedef += on
	var q2 := arena.engelleri_coz(hedef, d.sovalye_yaricapi)
	u = q2.x
	v = q2.y
	if atilma_kalan <= 0.0:
		hareket_ediyor = q2.distance_to(once) > 0.001 and h.length() > 0.05
	# --- yon ---
	if atilma_kalan <= 0.0 and serbest:
		var rakip_yon := 99.0
		if rakip != null and not rakip.olu and rakip.p().distance_to(p()) < 9.0:
			var fr := rakip.p() - p()
			rakip_yon = atan2(fr.y, fr.x)
		if saldiri == "yuk":
			# yuklenirken nisan: cubuk varsa ona, yoksa rakibe
			if h.length() > 0.1:
				yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * 8.0))
			elif rakip_yon < 90.0:
				yon = lerp_angle(yon, rakip_yon, minf(1.0, dt * 6.0))
		elif saldiri == "" and parry_t < 0.0:
			if h.length() > 0.1:
				yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * d.donus_hizi))
			elif rakip_yon < 90.0:
				# dovus durusu: rakibe donuk
				yon = lerp_angle(yon, rakip_yon, minf(1.0, dt * 9.0))
	_poz(dt, d, hiz)

# Saldiri evreleri ilerler.
func _cizelge(dt: float, d: SavasDenge, rakip: SavasSovalye, k: float) -> void:
	if saldiri == "":
		return
	saldiri_t += dt
	if saldiri == "hazirlik":
		if saldiri_tur == "hafif":
			if tutma_t >= d.hafif_tutma_esigi:
				# uzun basis: yuklemeye gec
				saldiri = "yuk"
				saldiri_t = 0.0
				olaylar.append("yuk")
			elif saldiri_t >= saldiri_sureleri.x:
				if tutma_t < 0.0:
					_etkine_gec(saldiri_t - saldiri_sureleri.x, d)
				else:
					saldiri_t = saldiri_sureleri.x   # tus hala basili: esik ya da birakma beklenir
		elif saldiri_t >= saldiri_sureleri.x:
			_etkine_gec(saldiri_t - saldiri_sureleri.x, d)
	if saldiri == "yuk":
		var tutulan := tutma_t if tutma_t >= 0.0 else son_tutma
		var onceki := yuk_orani
		yuk_orani = clampf((tutulan - d.hafif_tutma_esigi) / maxf(d.agir_yuk_esigi - d.hafif_tutma_esigi, 0.001), 0.0, 1.0)
		if onceki < 1.0 and yuk_orani >= 1.0:
			olaylar.append("yuk_hazir")
		if tutma_t < 0.0 or tutma_t >= d.agir_yuk_en_cok:
			if tutulan >= d.agir_yuk_esigi:
				# agir vurus
				saldiri_tur = "agir"
				saldiri = "hazirlik"
				saldiri_t = 0.0
				saldiri_sureleri = Vector3(d.agir_hazirlik, d.agir_etkin, d.agir_toparlanma) / maxf(k, 0.05)
				_yonel(d, rakip, d.agir_menzil + 0.6)
				olaylar.append("agir_birakti")
			else:
				# kisa yuk: hafif vurus hemen cikar
				saldiri_tur = "hafif"
				_etkine_gec(0.0, d)
			yuk_orani = 0.0
			tutma_t = -1.0
	if saldiri == "etkin" and saldiri_t >= saldiri_sureleri.y:
		saldiri = "toparlanma"
		saldiri_t -= saldiri_sureleri.y
		hamle_kalan = 0.0
		if not saldiri_cozuldu:
			saldiri_cozuldu = true
			if saldiri_tur == "agir":
				olaylar.append("iska_agir")
			elif saldiri_tur == "bag":
				olaylar.append("iska_bag")
	if saldiri == "toparlanma" and saldiri_t >= saldiri_sureleri.z:
		saldiri_iptal()

func _etkine_gec(fazla: float, d: SavasDenge) -> void:
	saldiri = "etkin"
	saldiri_t = fazla
	savurdu = true
	olaylar.append("savurdu")
	var mesafe := 0.0
	match saldiri_tur:
		"hafif":
			mesafe = d.hamle_mesafesi
		"agir":
			mesafe = d.agir_hamle
	if mesafe > 0.0:
		hamle_kalan = saldiri_sureleri.y
		hamle_hiz = mesafe / maxf(saldiri_sureleri.y, 0.001)

# yonelme yardimi: rakip yakin ve kabaca ondeyse savurus ona doner
func _yonel(d: SavasDenge, rakip: SavasSovalye, menzil: float) -> void:
	if rakip != null and not rakip.olu:
		var f := rakip.p() - p()
		if f.length() <= menzil and absf(rad_to_deg(ileri().angle_to(f))) <= d.yonelme_acisi:
			yon = atan2(f.y, f.x)

func _girdiler(g: Girdi, d: SavasDenge, rakip: SavasSovalye, ruh: SavasRuh, k: float) -> void:
	if eylemsiz() or atilma_kalan > 0.0:
		return
	var bos := saldiri == "" and parry_t < 0.0
	var iptal := saldiri == "toparlanma" and saldiri_isabet      # isabetten sonra parry / atilma
	# 1) bag hamlesi: Kare ve Carpi bag_kombo icinde birlikte basildi
	if bag_dolu(d) and kombo_a <= d.bag_kombo and kombo_b <= d.bag_kombo:
		var bozulabilir := bos or iptal or (parry_t >= 0.0 and parry_t <= d.bag_kombo + 0.02) \
				or (saldiri_tur == "hafif" and not saldiri_cozuldu and saldiri != "toparlanma")
		if bozulabilir:
			kombo_a = 99.0
			kombo_b = 99.0
			if ruh != null and ruh.p().distance_to(p()) <= d.bag_ruh_menzili:
				_eylem_basladi()
				_tuket("a")
				_tuket("b")
				parry_t = -1.0
				saldiri_iptal()
				tutma_t = -1.0
				saldiri_tur = "bag"
				saldiri = "hazirlik"
				saldiri_t = 0.0
				saldiri_cozuldu = false
				saldiri_sureleri = Vector3(d.bag_hazirlik, d.bag_etkin, d.bag_toparlanma)
				bag = 0.0
				bag_hazir_bildirildi = false
				olaylar.append("bag_basladi")
				return
			# Emre'nin davranisi (Ali karari 13): ruh uzaktaysa olay eklenir ("RUH UZAKTA" yazisi) ve
			# basis normal akisa devam eder (parry / atilma / hafif vurus).
			olaylar.append("bag_uzak")
	# 2) atilma (R2)
	if (bos or iptal or saldiri == "yuk") and _tamponda("r2", d) and atilma_bekleme <= 0.0:
		_tuket("r2")
		_eylem_basladi()
		_atil(g, d)
		return
	# 3) parry (Kare); yuklenirken Kare yuku birakip savunur
	if (bos or iptal or saldiri == "yuk") and _tamponda("b", d) and parry_bekleme <= 0.0:
		_tuket("b")
		_eylem_basladi()
		saldiri_iptal()
		tutma_t = -1.0
		parry_t = 0.0
		parry_bekleme = d.parry_penceresi + d.parry_beklemesi
		parry_basladi = true
		olaylar.append("parry")
		return
	# 4) kilic (Carpi): basista hafif vurus baslar
	if bos and _tamponda("a", d):
		var yas: float = tampon["a"]
		_tuket("a")
		_eylem_basladi()
		saldiri_tur = "hafif"
		saldiri = "hazirlik"
		saldiri_t = 0.0
		saldiri_cozuldu = false
		saldiri_isabet = false
		var hz := d.hazirlik
		if atilma_sonrasi <= d.atilma_vurus_penceresi + yas:
			hz = d.atilma_vurus_hazirlik      # atilma vurusu: daha cabuk cikar
		saldiri_sureleri = Vector3(hz, d.etkin, d.toparlanma) / maxf(k, 0.05)
		tutma_t = yas if g.basili("a") else -1.0
		son_tutma = yas
		_yonel(d, rakip, d.yonelme_menzili)

# Denetim #01: inis dokunulmazligi ilk eylemle (hafif / agir hazirligi, parry, atilma, bag) biter;
# yuruyus bitirmez. VARSAYIM: inis_dokunulmaz suresi yalniz eylemsiz beklerken tam surer.
func _eylem_basladi() -> void:
	inis_kalan = 0.0

func _atil(g: Girdi, d: SavasDenge) -> void:
	saldiri_iptal()
	tutma_t = -1.0
	parry_t = -1.0
	var h := ekran_yonu(g.yon())
	atilma_yon = h.normalized() if h.length() > 0.1 else ileri()
	var mesafe := d.atilma_mesafesi
	if donma_kalan > 0.0:
		mesafe *= 1.0 - donma
	atilma_hiz = mesafe / maxf(d.atilma_suresi, 0.001)
	atilma_kalan = d.atilma_suresi
	dokunulmaz_kalan = d.atilma_dokunulmaz
	atilma_bekleme = d.atilma_beklemesi
	atilma_sonrasi = 99.0
	yon = atan2(atilma_yon.y, atilma_yon.x)
	olaylar.append("atilma")

func _poz(dt: float, d: SavasDenge, hiz: float) -> void:
	vurus_faz = 0.0
	agir_faz = 0.0
	bag_faz = 0.0
	kilic_isik = 0
	titre = 0.0
	var sx: float = maxf(saldiri_sureleri.x, 0.001)
	var sy: float = maxf(saldiri_sureleri.y, 0.001)
	var sz: float = maxf(saldiri_sureleri.z, 0.001)
	match saldiri_tur:
		"hafif":
			match saldiri:
				"hazirlik":
					vurus_faz = 0.001 + 0.299 * clampf(saldiri_t / sx, 0.0, 1.0)
				"etkin":
					vurus_faz = 0.30 + 0.32 * clampf(saldiri_t / sy, 0.0, 1.0)
				"toparlanma":
					vurus_faz = 0.62 + 0.38 * clampf(saldiri_t / sz, 0.0, 1.0)
		"agir":
			match saldiri:
				"hazirlik":
					agir_faz = 0.001 + 0.249 * clampf(saldiri_t / sx, 0.0, 1.0)
				"etkin":
					agir_faz = 0.25 + 0.30 * clampf(saldiri_t / sy, 0.0, 1.0)
				"toparlanma":
					agir_faz = 0.55 + 0.45 * clampf(saldiri_t / sz, 0.0, 1.0)
			kilic_isik = 1 if saldiri != "toparlanma" else 0
		"bag":
			match saldiri:
				"hazirlik":
					bag_faz = 0.001 + 0.449 * clampf(saldiri_t / sx, 0.0, 1.0)
				"etkin":
					bag_faz = 0.45 + 0.25 * clampf(saldiri_t / sy, 0.0, 1.0)
				"toparlanma":
					bag_faz = 0.70 + 0.30 * clampf(saldiri_t / sz, 0.0, 1.0)
			kilic_isik = 2 if saldiri != "toparlanma" or bag_faz < 0.85 else 0
	if saldiri == "yuk":
		kilic_isik = 1 if yuk_orani >= 1.0 else 0
		if yuk_orani >= 1.0:
			titre = sin(adim * 9.0) * 0.012
	if parry_t >= 0.0:
		kalkan_faz = 0.5          # kalkan tam onde
	else:
		kalkan_faz = 0.0
	if sersem_kalan > 0.0:
		durum = "sersem"
		adim += dt * 2.0
	elif sendeleme_kalan > 0.0:
		durum = "sendeleme"
		adim += dt * 2.0
	elif atilma_kalan > 0.0:
		durum = "savas_atilma"
		adim += dt * 6.0
	elif saldiri == "yuk":
		durum = "agir_yuk"
		adim += dt * (6.0 + 6.0 * yuk_orani)
	elif saldiri != "":
		durum = saldiri_tur
		adim += dt * 2.0
	elif parry_t >= 0.0:
		durum = "parry"
		adim += dt * 2.0
	elif hareket_ediyor:
		durum = "hizli_kosu"
		adim += dt * (8.0 + hiz * 1.3)
	else:
		durum = "dovus"
		adim += dt * 2.4

# Hasar uygula; doner: gercekten uygulanan
# can_tabani (ani olum) altina inmez; tabansiz = true yalnizca kilic isabeti icin (ani olumde oldurur).
func hasar_al(miktar: float, tabansiz := false) -> float:
	if olu or miktar <= 0.0:
		return 0.0
	var once := can
	var taban := 0.0 if tabansiz else minf(can_tabani, can)
	can = maxf(taban, can - miktar)
	return once - can
