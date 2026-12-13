class_name OlumDansi
extends Node2D

# Olum Dansi (5. minigame): ortacag tavernasinin ortasindaki dans pistinde yerel 2v2 ritim oyunu, tek ekran.
# Takim karari (Emre, 12 Aralik): karakterler YURUMEZ, yalnizca tuslar; her oyuncunun kendi nota hatti
# (12 Aralik ikinci karar: yan seritler yok; notalar karakterin ustunden basinin ustundeki hedef halkasina
# yari saydam duser, bkz. hedef_yeri); esler farkli notalar alir, iki takimin dizisi AYNI.
# Hata (yanlis tus / kacan nota / bos basis) yalniz o oyuncunun carpanini 1'e indirir, puan dusmez.
# Carpan kisiye ozel (6 / 12 isabet: x2 / x3; 12 Aralik Ali karari). Esler ayni vurusa dusen ORTAK notalari
# (dizide "ortak" isaretli) ikisi de isabetle vurursa sayac artar; denge.bag_ortak_isabet (2) ortak vurusta
# BAG BONUSU: carpan x2 (bag_katsayi), toplam en cok denge.carpan_tavani (5); biri hata yapana kadar.
# Dort tus (Carpi, Kare, Daire, Ucgen); 12 Aralik'ta zorluk %10 azaldi (tempo, doluluk, pencere, aralik).
# Akis: geri sayim -> dans (60 sn, 3 asama, tempo 90 -> 126 BPM) -> final notasi ve kapanis pozu -> sonuc.
# Muzik yok (Emirhan'in isi): vurus gorsel metronomla (pist ve mesaleler nabiz atar) ve vurus(sayi) sinyaliyle.

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz; Emirhan baglar) ---
signal geri_sayim_degisti(kalan: int)               # 3, 2, 1
signal tur_basladi                                  # dans basladi (muzik burada baslamali)
signal vurus(sayi: int)                             # her vurusta (0'dan); tempo icin denge.bpm(t)
signal asama_degisti(asama: int)                    # 1, 2, 3
signal nota_isabet(takim: int, rol: int, tus: String, kalite: String)   # rol 0 sovalye 1 ruh; "mukemmel" / "iyi"
signal nota_kacti(takim: int, rol: int)
signal yanlis_tus(takim: int, rol: int)             # yanlis tus ya da bos basis
signal tutma_basladi(takim: int, rol: int)
signal tutma_bitti(takim: int, rol: int, basarili: bool)
signal carpan_degisti(takim: int, rol: int, carpan: int)   # etkin carpan (bag bonusu dahil)
signal bag_bonusu_basladi(takim: int)
signal bag_bonusu_bitti(takim: int)
signal esli_figur(takim: int, basarili: bool, tur: int)    # tur: 0 dondurme, 1 kaldirma, 2 egilme
signal final_pozu(takim: int, basarili: bool)
signal seyirci(takim: int, durum: String)           # "normal" / "tezahurat" / "sessiz" / "yuh"
signal takim_kazandi(takim: int)
signal tur_bitti(sonuc: Dictionary)
signal duraklatildi_degisti(durum: bool)

# Takim karari (12 Aralik): yalniz dort yuz tusu; omuz tuslari (L1/R1/L2/R2) Olum Dansi'nda yok.
const TUSLAR := ["a", "b", "daire", "ucgen"]
const TUS_ADI := {"a": "CARPI", "b": "KARE", "daire": "DAIRE", "ucgen": "UCGEN"}
const FIGUR_ADLARI := ["DONDURME", "KALDIRMA", "EGILME"]
const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const TUS_U_IKI_NOKTA := 0x00DC

@export var denge: DansDenge
@export var cihazlar: Array[int] = [0, 1, 2, 3]   # sovalye1, ruh1, sovalye2, ruh2
@export var klavyeler: Array[int] = [0, 1, 2, 3]  # tek basina test icin (Girdi.DUZEN); -1 kapali

var dizi: DansDizisi
var oyuncular: Array = []          # 0 mavi sovalye, 1 mavi ruh, 2 kirmizi sovalye, 3 kirmizi ruh
var girdiler: Array = []
var titresim := DansTitresim.new()
var tohum := -1                    # >= 0: sabit tohum (test, ekran araci)
var kullanilan_tohum := 0

var faz := "geri_sayim"            # geri_sayim, dans, final, sonuc
var faz_t := 0.0
var geri_sayim := 3.0
var muzik_t := 0.0                 # dansin basindan gecen oyun zamani (notalar bu saate gore)
var zaman := 0.0                   # animasyon saati
var son_dt := 1.0 / 60.0           # bu karenin adimi (bot icin)
var asama := 0
var vurus_sayisi := 0              # yayilan vurus sayisi
var nabiz := 0.0                   # 1 -> 0, her vurusta (metronom)
var duraklatildi := false
var bag_aktif := [false, false]
var takim_ortak: Array[int] = [0, 0]   # takimin ardisik ortak (ayni anda) isabet sayisi
var bonus_puan := [0.0, 0.0]       # esli figur ve final bonuslari
var seyirci_durum := ["normal", "normal"]
var kazanan := -1                  # 0 / 1, 2 = berabere
var turnuva_puani := [0, 0]
var sonuc := {}
var simule_edildi := false
var ekran_dondur := false
var efekt_olaylari: Array = []     # bu karenin tek seferlik efektleri (katman ve arayuz okur)
var sahte_kollar = null            # yalnizca test
var asama_bildirim_t := -99.0      # arayuz: "ASAMA 2" afisi
var montaj_etiket := ""            # ekran araci (montaj)
var montaj_yer := Vector2.ZERO
var zorla_poz := ""                # ekran araci (montaj): dort figur bu pozda

var olcek := 96.0
var kam_px := Vector2.ZERO
var _sarsinti := 0.0
var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _onceki_geri_sayim := -1
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []
var _yakala := Callable()          # ekran araci: dogru donerse (gecikme sonra) o kare cekilir
var _gecikme := 0.0                # ekran araci: kosuldan sonra gercek karelerle beklenen sure (efektler gorunsun)

var _malzeme: ShaderMaterial
var _katman: Node2D
var _arayuz: Control

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/dans_denge.tres")
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	_malzeme = $Zemin.material as ShaderMaterial
	_malzeme.set_shader_parameter("rampa", Dokular.rampa(DansMalzeme.LISTE))
	_katman = $Karakterler
	_katman.oyun = self
	_katman.dolgu_kademesi = 10
	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	tur_sifirla()
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, DansMalzeme.LISTE)
	_malzeme.set_shader_parameter("atlas", atlas)
	_ekran_al()

# --- tur ---

func tur_sifirla() -> void:
	if tohum >= 0:
		kullanilan_tohum = tohum
	else:
		kullanilan_tohum = randi() % 100000
	dizi = DansDizisi.uret(denge, kullanilan_tohum)
	oyuncular.clear()
	for t in 2:
		for rol in 2:
			oyuncular.append(DansOyuncu.new(t, rol, dizi.akis_kopyasi(rol)))
	faz = "geri_sayim"
	faz_t = 0.0
	geri_sayim = denge.geri_sayim
	muzik_t = 0.0
	zaman = 0.0
	asama = 0
	vurus_sayisi = 0
	nabiz = 0.0
	bag_aktif = [false, false]
	takim_ortak = [0, 0]
	bonus_puan = [0.0, 0.0]
	seyirci_durum = ["normal", "normal"]
	kazanan = -1
	turnuva_puani = [0, 0]
	sonuc = {}
	asama_bildirim_t = -99.0
	duraklat(false)
	efekt_olaylari.clear()
	_sarsinti = 0.0
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	olcek = denge.kamera_olcek
	_kamera(0.0)
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	if _katman != null:
		_katman.temizle()
	if _arayuz != null:
		_arayuz.temizle()

func oyunda() -> bool:
	return faz == "dans" or faz == "final"

# Notalar hala karara baglaniyor mu (bot ve girdi icin)
func dans_suruyor() -> bool:
	return faz == "dans"

func _ad(t: int) -> String:
	return "MAVI" if t == 0 else "KIRMIZI"

func takim_puani(t: int) -> int:
	return int(round(oyuncular[t * 2].puan + oyuncular[t * 2 + 1].puan + bonus_puan[t]))

# 12 Aralik Ali karari: bag dahil toplam carpan denge.carpan_tavani'ni asamaz (kartopu azaltma)
func etkin_carpan(o: DansOyuncu) -> int:
	return mini(denge.taban_carpan(o.seri) * (denge.bag_katsayi if bag_aktif[o.takim] else 1), denge.carpan_tavani)

# Nota kararlari bu saatle verilir (ses_gecikmesi: elle telafi, varsayilan 0); cizim ve metronom muzik_t'de kalir
func karar_t() -> float:
	return muzik_t - denge.ses_gecikmesi

func es(o: DansOyuncu) -> DansOyuncu:
	return oyuncular[o.takim * 2 + (1 - o.rol)]

# Ipucu (dansin ilk ipucu_suresi sn'si)
func ipucu_orani() -> float:
	if faz != "dans":
		return 0.0
	return clampf(denge.ipucu_suresi + 0.5 - muzik_t, 0.0, 1.0)

func kalan_sure() -> float:
	return maxf(0.0, dizi.final_t - muzik_t)

# --- duraklatma, kollar (diger oyunlarla ayni mantik) ---

func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(dd: bool) -> void:
	if duraklatildi == dd:
		return
	duraklatildi = dd
	duraklatildi_degisti.emit(dd)

func _kollari_izle() -> void:
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	var bagli := bagli_kollar()
	for g in girdiler:
		if bagli.has(g.cihaz) and not _izlenen_kollar.has(g.cihaz):
			_izlenen_kollar.append(g.cihaz)

func _kol_kontrol() -> void:
	if not oyunda() or _izlenen_kollar.is_empty():
		return
	var bagli := bagli_kollar()
	for c in _izlenen_kollar:
		if not bagli.has(c):
			if not _kopuk_kollar.has(c):
				_kopuk_kollar.append(c)
				duraklat(true)
		else:
			_kopuk_kollar.erase(c)

# --- ana dongu ---

func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 20.0)
	son_dt = dt
	efekt_olaylari.clear()
	for g in girdiler:
		g.guncelle()
	if oyunda():
		for g in girdiler:
			if g.yeni_basildi("options"):
				duraklat(not duraklatildi)
				break
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if faz == "sonuc" and _sonuc_zaman > 0.8:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()
	simule_edildi = not duraklatildi and not ekran_dondur
	if simule_edildi:
		zaman += dt
		nabiz = maxf(0.0, nabiz - dt * 3.5)
		match faz:
			"geri_sayim":
				_geri_sayim_adimi(dt)
			"dans":
				_dans_adimi(dt)
			"final":
				_final_adimi(dt)
			"sonuc":
				_sonuc_zaman += dt
				_vurus_ilerle()
				muzik_t += dt
		_pozlari_guncelle(dt)
	titresim.guncelle(self)
	_kamera(dt)
	_cizim_guncelle()

func _geri_sayim_adimi(dt: float) -> void:
	geri_sayim -= dt
	var n := int(ceil(geri_sayim))
	if n != _onceki_geri_sayim and n > 0:
		geri_sayim_degisti.emit(n)
	_onceki_geri_sayim = n
	if geri_sayim <= 0.0:
		_kollari_izle()
		faz = "dans"
		faz_t = 0.0
		muzik_t = 0.0
		tur_basladi.emit()
		_vurus_ilerle()
		_asama_kontrol()

func _vurus_ilerle() -> void:
	while vurus_sayisi < dizi.vuruslar.size() and dizi.vuruslar[vurus_sayisi] <= muzik_t + 0.00001:
		vurus.emit(vurus_sayisi)
		nabiz = 1.0
		vurus_sayisi += 1

func _asama_kontrol() -> void:
	var a := denge.asama(muzik_t)
	if a != asama:
		asama = a
		asama_bildirim_t = zaman
		asama_degisti.emit(a)

func _dans_adimi(dt: float) -> void:
	faz_t += dt
	muzik_t += dt
	_vurus_ilerle()
	_asama_kontrol()
	for o: DansOyuncu in oyuncular:
		_girdi_isle(o)
		_tutma_isle(o, dt)
		_kacanlari_isle(o)
	for t in 2:
		_seyirci_guncelle(t)
	# final notasi dort oyuncuda da karara baglaninca kapanis pozu
	var bitti := true
	for o: DansOyuncu in oyuncular:
		if o.final_sonuc == null:
			bitti = false
	if bitti:
		faz = "final"
		faz_t = 0.0

func _final_adimi(dt: float) -> void:
	faz_t += dt
	muzik_t += dt
	_vurus_ilerle()
	for t in 2:
		_seyirci_guncelle(t)
	if faz_t >= denge.final_poz_suresi:
		_bitir()

func _bitir() -> void:
	faz = "sonuc"
	faz_t = 0.0
	_sonuc_zaman = 0.0
	var p := [takim_puani(0), takim_puani(1)]
	if p[0] == p[1]:
		kazanan = 2
		turnuva_puani = [denge.turnuva_berabere, denge.turnuva_berabere]   # 12 Aralik Ali karari: 5-5
	else:
		kazanan = 0 if p[0] > p[1] else 1
		turnuva_puani = [denge.turnuva_kazanan, denge.turnuva_kaybeden] if kazanan == 0 else [denge.turnuva_kaybeden, denge.turnuva_kazanan]
	for t in 2:
		for rol in 2:
			var o: DansOyuncu = oyuncular[t * 2 + rol]
			o.sonuc_poz = "zafer" if (kazanan == t or kazanan == 2) else "yenilgi"
	var seri := []
	var yuzde := []
	for t in 2:
		var a: DansOyuncu = oyuncular[t * 2]
		var b: DansOyuncu = oyuncular[t * 2 + 1]
		seri.append(maxi(a.en_uzun_seri, b.en_uzun_seri))
		yuzde.append((a.isabet_yuzdesi() + b.isabet_yuzdesi()) * 0.5)
	var metin := "BERABERE" if kazanan == 2 else "%s CIFT KAZANDI" % _ad(kazanan)
	sonuc = {"kazanan": kazanan, "metin": metin, "skor": p, "puanlar": turnuva_puani.duplicate(),
		"en_uzun_seri": seri, "isabet_yuzdesi": yuzde}
	if kazanan != 2:
		takim_kazandi.emit(kazanan)
	tur_bitti.emit(sonuc)

# --- nota kararlari ---

func _girdi_isle(o: DansOyuncu) -> void:
	var g: Girdi = girdiler[o.girdi_i]
	for tus in TUSLAR:
		if g.yeni_basildi(tus):
			o.basis_flas[tus] = 0.12
			_basis(o, tus)

# Tusa basildi: ayni tusu iceren ve iyi penceresindeki en yakin nota isabet; pencere disi ama yakin
# nota KACTI; hic nota yoksa ya da yakindaki notada bu tus yoksa yanlis tus (hata).
func _basis(o: DansOyuncu, tus: String) -> void:
	var t := karar_t()
	if o.tutulan >= 0 and o.notalar[o.tutulan]["tuslar"][0] == tus:
		return
	var en_iyi := -1
	var en_iyi_f := INF
	var en_yakin := -1
	var en_yakin_f := INF
	for i in range(o.ilk, o.notalar.size()):
		var n: Dictionary = o.notalar[i]
		var f: float = t - float(n["t"])
		if f < -denge.pencere_bos:
			break
		if o.durum[i] != DansOyuncu.D.BEKLIYOR or absf(f) > denge.pencere_bos:
			continue
		var tuslar: Array = n["tuslar"]
		var kb: Dictionary = o.kombo_bas.get(i, {})
		if tuslar.has(tus) and not kb.has(tus) and absf(f) <= denge.pencere_iyi and absf(f) < en_iyi_f:
			en_iyi = i
			en_iyi_f = absf(f)
		if absf(f) < en_yakin_f:
			en_yakin = i
			en_yakin_f = absf(f)
	if en_iyi >= 0:
		var n2: Dictionary = o.notalar[en_iyi]
		if (n2["tuslar"] as Array).size() > 1:
			# kombo: iki tus da pencere icinde gelmeli; kalite kotu olanin
			var kb2: Dictionary = o.kombo_bas.get(en_iyi, {})
			kb2[tus] = en_iyi_f
			o.kombo_bas[en_iyi] = kb2
			if kb2.size() < (n2["tuslar"] as Array).size():
				return
			var kotu := 0.0
			for v in kb2.values():
				kotu = maxf(kotu, v)
			_isabet(o, en_iyi, kotu)
			return
		_isabet(o, en_iyi, en_iyi_f)
		return
	if en_yakin >= 0 and (o.notalar[en_yakin]["tuslar"] as Array).has(tus):
		# dogru tus ama zamanlama pencere disi
		_kacti(o, en_yakin)
		return
	o.yanlis += 1
	o.son_karar = "YANLIS"
	o.son_kalite = 0
	o.son_karar_t = zaman
	yanlis_tus.emit(o.takim, o.rol)
	efekt_olaylari.append({"tur": "yanlis", "oyuncu": o.girdi_i, "tus": tus})
	_hata(o)

func _isabet(o: DansOyuncu, i: int, fark: float) -> void:
	var n: Dictionary = o.notalar[i]
	var muk := fark <= denge.pencere_mukemmel
	o.kalite[i] = 2 if muk else 1
	o.kombo_bas.erase(i)
	o.isabet += 1
	if muk:
		o.mukemmel += 1
	else:
		o.iyi += 1
	var onceki := etkin_carpan(o)
	o.seri += 1
	o.en_uzun_seri = maxi(o.en_uzun_seri, o.seri)
	_bag_isabet(o, n)
	var c := etkin_carpan(o)
	o.puan += float(denge.puan_mukemmel if muk else denge.puan_iyi) * c
	o.son_kalite = 2 if muk else 1
	o.son_karar = "MUKEMMEL" if muk else "IYI"
	o.son_karar_t = zaman
	if n["tur"] == "tutma":
		o.durum[i] = DansOyuncu.D.TUTULUYOR
		o.tutulan = i
		o.tutma_t = 0.0
		tutma_basladi.emit(o.takim, o.rol)
	else:
		o.durum[i] = DansOyuncu.D.ISABET
		o.poz_tuslar = n["tuslar"]
		o.poz_kalan = minf(denge.poz_suresi, 60.0 / denge.bpm(muzik_t) * 0.75)
		o.tekle_kalan = 0.0
	nota_isabet.emit(o.takim, o.rol, DansDizisi.tus_metni(n["tuslar"]), "mukemmel" if muk else "iyi")
	titresim.tek(self, o.girdi_i, denge.titresim_isabet, "isabet")
	efekt_olaylari.append({"tur": "isabet", "oyuncu": o.girdi_i, "kalite": o.son_kalite,
		"tuslar": n["tuslar"], "nota": i})
	if c != onceki:
		_carpan_bildir(o, c, c > onceki)
	if n["tur"] == "esli":
		o.esli_sonuc[n["esli"]] = true
		_esli_kontrol(o.takim, n)
	elif n["tur"] == "final":
		o.final_sonuc = true
		_final_kontrol(o.takim)
	_ilk_ilerlet(o)

func _carpan_bildir(o: DansOyuncu, c: int, artti: bool) -> void:
	carpan_degisti.emit(o.takim, o.rol, c)
	if artti:
		titresim.tek(self, o.girdi_i, denge.titresim_kademe, "kademe")
		efekt_olaylari.append({"tur": "carpan", "oyuncu": o.girdi_i, "carpan": c})

func _kacti(o: DansOyuncu, i: int) -> void:
	var n: Dictionary = o.notalar[i]
	o.durum[i] = DansOyuncu.D.KACTI
	o.kombo_bas.erase(i)
	o.kacan += 1
	o.son_karar = "KACTI"
	o.son_kalite = 0
	o.son_karar_t = zaman
	nota_kacti.emit(o.takim, o.rol)
	efekt_olaylari.append({"tur": "kacti", "oyuncu": o.girdi_i, "nota": i})
	_hata(o)
	if n["tur"] == "esli":
		o.esli_sonuc[n["esli"]] = false
		_esli_kontrol(o.takim, n)
	elif n["tur"] == "final":
		o.final_sonuc = false
		_final_kontrol(o.takim)
	_ilk_ilerlet(o)

# Hata: yalniz bu oyuncunun carpani 1'e doner (puan dusmez), karakter tekler, takim bag bonusundaysa biter.
func _hata(o: DansOyuncu) -> void:
	var onceki := etkin_carpan(o)
	o.seri = 0
	o.tekle_kalan = denge.tekleme_suresi
	o.poz_kalan = 0.0
	o.hata_zamanlari.append(zaman)
	var e := es(o)
	var es_onceki := etkin_carpan(e)
	if bag_aktif[o.takim]:
		bag_aktif[o.takim] = false
		bag_bonusu_bitti.emit(o.takim)
		efekt_olaylari.append({"tur": "bag_bitti", "takim": o.takim})
	takim_ortak[o.takim] = 0
	o.son_ortak_t = -1.0
	e.son_ortak_t = -1.0
	if etkin_carpan(o) != onceki:
		_carpan_bildir(o, etkin_carpan(o), false)
	if etkin_carpan(e) != es_onceki:
		_carpan_bildir(e, etkin_carpan(e), false)
	titresim.tek(self, o.girdi_i, denge.titresim_hata, "hata")

# Bag bonusu (12 Aralik Ali karari): esin ayni vurusa dusen ORTAK notasini ikisi de isabetle (mukemmel / iyi)
# vurursa takim_ortak +1; denge.bag_ortak_isabet'e ulasinca bag baslar. Tutma notasinda yalniz basis sayilir,
# birakis sayilmaz; esli figur ve final notalarinda "ortak" isareti yoktur. bag_x2_sarti true ise yalniz iki
# esin taban carpani >= 2 iken sayilir. Hata sayaci sifirlar (_hata).
func _bag_isabet(o: DansOyuncu, n: Dictionary) -> void:
	if not n.get("ortak", false):
		return
	var t := o.takim
	var e := es(o)
	o.son_ortak_t = float(n["t"])
	if absf(e.son_ortak_t - o.son_ortak_t) >= 0.001:
		return
	if denge.bag_x2_sarti and not (denge.taban_carpan(o.seri) >= 2 and denge.taban_carpan(e.seri) >= 2):
		return
	takim_ortak[t] += 1
	if not bag_aktif[t] and takim_ortak[t] >= denge.bag_ortak_isabet:
		bag_aktif[t] = true
		bag_bonusu_basladi.emit(t)
		efekt_olaylari.append({"tur": "bag", "takim": t})
		for gi in [t * 2, t * 2 + 1]:
			titresim.tek(self, gi, denge.titresim_bag, "bag")
		# esin carpani da 2 katina cikti (isabet yapanin bildirimi _isabet'te)
		_carpan_bildir(e, etkin_carpan(e), true)

func _esli_kontrol(t: int, n: Dictionary) -> void:
	var sira: int = n["esli"]
	var a: DansOyuncu = oyuncular[t * 2]
	var b: DansOyuncu = oyuncular[t * 2 + 1]
	if not a.esli_sonuc.has(sira) or not b.esli_sonuc.has(sira):
		return
	var basarili: bool = a.esli_sonuc[sira] and b.esli_sonuc[sira]
	var tur: int = n["figur"]
	if basarili:
		var ort := (etkin_carpan(a) + etkin_carpan(b)) * 0.5
		bonus_puan[t] += denge.esli_bonus * ort
		for o: DansOyuncu in [a, b]:
			o.figur = tur
			o.figur_kalan = denge.figur_suresi
			o.figur_t = 0.0
			o.tekle_kalan = 0.0
			o.poz_kalan = 0.0
			titresim.tek(self, o.girdi_i, denge.titresim_figur, "figur")
	else:
		# figur bozulur: ikisi de tekler (yalniz kaciranin carpani sifirlandi; VARSAYIM)
		for o: DansOyuncu in [a, b]:
			o.tekle_kalan = denge.tekleme_suresi
			o.poz_kalan = 0.0
	esli_figur.emit(t, basarili, tur)
	efekt_olaylari.append({"tur": "figur", "takim": t, "basarili": basarili, "figur": tur})

func _final_kontrol(t: int) -> void:
	var a: DansOyuncu = oyuncular[t * 2]
	var b: DansOyuncu = oyuncular[t * 2 + 1]
	if a.final_sonuc == null or b.final_sonuc == null:
		return
	var basarili: bool = a.final_sonuc and b.final_sonuc
	if basarili:
		bonus_puan[t] += denge.final_bonus
	for o: DansOyuncu in [a, b]:
		o.final_poz = "final" if basarili else "basarisiz"
		o.tekle_kalan = 0.0
		o.poz_kalan = 0.0
		titresim.tek(self, o.girdi_i, denge.titresim_final, "final")
	final_pozu.emit(t, basarili)
	efekt_olaylari.append({"tur": "final", "takim": t, "basarili": basarili})

func _tutma_isle(o: DansOyuncu, dt: float) -> void:
	if o.tutulan < 0:
		return
	var n: Dictionary = o.notalar[o.tutulan]
	var bitis: float = n["bitis"]
	var g: Girdi = girdiler[o.girdi_i]
	var tus: String = n["tuslar"][0]
	o.tutma_t += dt
	if g.basili(tus):
		# tutarken puan akar (x etkin carpan)
		var akis := minf(dt, maxf(0.0, bitis - (muzik_t - dt)))  # cizim/puan akisi muzik_t'de
		o.puan += denge.tutma_puani_sn * akis * etkin_carpan(o)
		if karar_t() >= bitis:
			_tutma_bitir(o, true)
		return
	# birakildi: bitise iyi penceresi kadar yakinsa (ya da sonra) basarili, erken = hata
	_tutma_bitir(o, karar_t() >= bitis - denge.pencere_iyi)

func _tutma_bitir(o: DansOyuncu, basarili: bool) -> void:
	var i := o.tutulan
	o.tutulan = -1
	if basarili:
		o.durum[i] = DansOyuncu.D.ISABET
		var onceki := etkin_carpan(o)
		o.isabet += 1
		o.birakis += 1
		o.seri += 1
		o.en_uzun_seri = maxi(o.en_uzun_seri, o.seri)
		var c := etkin_carpan(o)
		if c != onceki:
			_carpan_bildir(o, c, c > onceki)
		o.poz_tuslar = o.notalar[i]["tuslar"]
		o.poz_kalan = 0.2
	else:
		o.durum[i] = DansOyuncu.D.KACTI
		o.erken_birakma += 1
		o.son_karar = "ERKEN"
		o.son_kalite = 0
		o.son_karar_t = zaman
		_hata(o)
	tutma_bitti.emit(o.takim, o.rol, basarili)
	efekt_olaylari.append({"tur": "tutma_bitti", "oyuncu": o.girdi_i, "basarili": basarili})
	_ilk_ilerlet(o)

# Penceresi gecen notalar KACTI (kombo: tek tus gelmisse de kacti)
func _kacanlari_isle(o: DansOyuncu) -> void:
	for i in range(o.ilk, o.notalar.size()):
		var n: Dictionary = o.notalar[i]
		if float(n["t"]) + denge.pencere_iyi >= karar_t():
			break
		if o.durum[i] == DansOyuncu.D.BEKLIYOR:
			_kacti(o, i)

func _ilk_ilerlet(o: DansOyuncu) -> void:
	while o.ilk < o.notalar.size() and (o.durum[o.ilk] == DansOyuncu.D.ISABET or o.durum[o.ilk] == DansOyuncu.D.KACTI):
		o.ilk += 1

# --- seyirci (yalniz gorsel, puana etkisi yok) ---

func _seyirci_guncelle(t: int) -> void:
	var yeni := "normal"
	var hata := 0
	var son_hata := -99.0
	var en_carpan := 1
	for rol in 2:
		var o: DansOyuncu = oyuncular[t * 2 + rol]
		for hz in o.hata_zamanlari:
			if zaman - hz <= denge.seyirci_yuh_sure:
				hata += 1
			son_hata = maxf(son_hata, hz)
		en_carpan = maxi(en_carpan, etkin_carpan(o))
	if faz == "final" and oyuncular[t * 2].final_poz == "final":
		yeni = "tezahurat"
	elif hata >= denge.seyirci_yuh_hata:
		yeni = "yuh"
	elif zaman - son_hata < denge.seyirci_sessiz_sure:
		yeni = "sessiz"
	elif bag_aktif[t] or en_carpan >= denge.seyirci_cosku_carpani:
		yeni = "tezahurat"
	if yeni != seyirci_durum[t]:
		seyirci_durum[t] = yeni
		seyirci.emit(t, yeni)

# --- pozlar (cizim durumu) ---

func _pozlari_guncelle(dt: float) -> void:
	for o: DansOyuncu in oyuncular:
		o.poz_kalan = maxf(0.0, o.poz_kalan - dt)
		o.tekle_kalan = maxf(0.0, o.tekle_kalan - dt)
		if o.figur_kalan > 0.0:
			o.figur_t += dt
			o.figur_kalan = maxf(0.0, o.figur_kalan - dt)
			if o.figur_kalan <= 0.0:
				o.figur = -1
		for k in o.basis_flas.keys():
			o.basis_flas[k] = maxf(0.0, o.basis_flas[k] - dt)
		if zorla_poz != "":
			o.poz = zorla_poz
			continue
		o.poz = _poz_sec(o)

func _poz_sec(o: DansOyuncu) -> String:
	if o.sonuc_poz != "" and faz == "sonuc":
		return o.sonuc_poz
	if o.final_poz != "":
		return o.final_poz
	if o.figur >= 0:
		return ["dondurme", "kaldirma", "egilme"][o.figur]
	if o.tekle_kalan > 0.0:
		return "tekle"
	if o.tutulan >= 0:
		return "tutma"
	if o.poz_kalan > 0.0 and not o.poz_tuslar.is_empty():
		return "+".join(o.poz_tuslar)
	if bag_aktif[o.takim]:
		return "bag"
	return "bekle"

# Kesirli vurus konumu (bekleme salinimi)
func vurus_konumu() -> float:
	if faz == "geri_sayim":
		return -geri_sayim * denge.bpm_bas / 60.0
	return dizi.vurus_konumu(muzik_t)

# --- izdusum ve kamera (sabit) ---

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek - kam_px

# (a, b) ekran eksenli metre -> (u, v)
static func uv(a: float, b: float) -> Vector2:
	return Vector2((a + b) * IX, (a - b) * IX)

func figur_yeri(o: DansOyuncu) -> Vector2:
	var y: Vector2 = denge.sovalye_yeri if o.rol == 0 else denge.ruh_yeri
	if o.takim == 1:
		y.x = -y.x
	return y

# Oyuncunun hedef halkasinin ekran yeri (takim karari 12 Aralik): karakterin DURUS yerinin tam ustunde,
# basin biraz yukarisinda. Yalniz figur_yeri ve kameraya baglidir; poz, ruhun esine yaklasmasi ya da
# tekleme titremesi halkayi oynatmaz (zamanlama okunur kalsin diye).
func hedef_yeri(oi: int) -> Vector2:
	var o: DansOyuncu = oyuncular[oi]
	var y := figur_yeri(o)
	var w := uv(y.x, y.y)
	var z: float = denge.pist_yuksekligi + (denge.hedef_z_sovalye if o.rol == 0 else denge.hedef_z_ruh)
	return ekran(w.x, w.y, z)

func _kamera(dt: float) -> void:
	_sarsinti = maxf(0.0, _sarsinti - dt * 30.0)
	var sars := Vector2(sin(zaman * 97.0), cos(zaman * 113.0)) * _sarsinti
	olcek = denge.kamera_olcek
	kam_px = (Vector2(-960.0 - denge.kamera_merkez.x, -denge.kamera_merkez.y) + sars).round()

func sars(px: float) -> void:
	_sarsinti = maxf(_sarsinti, px)

# --- golgelendirici verisi ---

func _cizim_guncelle() -> void:
	if _malzeme == null:
		return
	var m := _malzeme
	m.set_shader_parameter("kam_px", kam_px)
	m.set_shader_parameter("olcek", olcek)
	m.set_shader_parameter("zaman", zaman)
	m.set_shader_parameter("nabiz", nabiz)
	m.set_shader_parameter("oda", Vector2(denge.oda_yari, denge.duvar_boyu))
	m.set_shader_parameter("pist", Vector2(denge.pist_yaricapi, denge.pist_yuksekligi))
	m.set_shader_parameter("bag", Vector2(1.0 if bag_aktif[0] else 0.0, 1.0 if bag_aktif[1] else 0.0))
	var sp := PackedVector4Array()
	for t in 2:
		var s := uv(denge.sovalye_yeri.x * (1.0 if t == 0 else -1.0), denge.sovalye_yeri.y)
		var r := uv(denge.ruh_yeri.x * (1.0 if t == 0 else -1.0), denge.ruh_yeri.y)
		var o := (s + r) * 0.5
		var guc := 0.35
		if bag_aktif[t]:
			guc = 1.0
		elif seyirci_durum[t] == "tezahurat":
			guc = 0.6
		sp.append(Vector4(o.x, o.y, 2.2, guc))
	m.set_shader_parameter("spotlar", sp)
	var ms := PackedVector4Array()
	for v4 in denge.masalar:
		var p := uv(v4.x, v4.y)
		ms.append(Vector4(p.x, p.y, v4.z, v4.w))
	var ms_n := mini(ms.size(), 6)
	ms.resize(6)
	m.set_shader_parameter("masalar", ms)
	m.set_shader_parameter("masa_sayisi", ms_n)
	var fc := PackedVector4Array()
	for v4 in denge.ficilar:
		var p := uv(v4.x, v4.y)
		fc.append(Vector4(p.x, p.y, v4.z, v4.w))
	var fc_n := mini(fc.size(), 6)
	fc.resize(6)
	m.set_shader_parameter("ficilar", fc)
	m.set_shader_parameter("fici_sayisi", fc_n)

func _exit_tree() -> void:
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/olum_dansi.tscn -- --ekran yol.png [--sahne AD] [--sure N] [--tohum N]
#   --kirp-alan x,y,en,boy,yol.png : ekranin bir bolgesinin 2x yakin kirpimi (or. bir nota seridi)
#   --sahne: geri_sayim | ipucu | asama1 | isabet_mukemmel | kacti_tekleme | carpan_x3 | bag_bonusu | esli_gelen |
#            esli_figur | tutma | asama3_kombo | final_gelen | final_pozu | sonuc | seyirci | ortak_gelen | en_kotu | poz_montaj
#   --kirp yol.png [--kirp-oyuncu 0..3] : figurun 2x buyutulmus yakin kirpimi
#   --fps-olc : dikey esitleme kapali, --sure boyunca ortalama FPS
# Butun oyuncular DansBot ile oynar (kusursuz; sahneye gore bazilari hata yapar).
# ======================================================================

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

# Botlari kur (ekran araci ve test)
func botlari_kur(kusurlar := [0.0, 0.0, 0.0, 0.0], tohum_b := 1) -> void:
	for i in 4:
		var b := DansBot.new(self, i, tohum_b)
		b.kusur = kusurlar[i]
		girdiler[i] = b

# Oyunu cizimsiz hizla ilerlet (ekran araci): kosul dogru olana ya da sure dolana kadar.
func ileri_sar(sure: float, kosul := Callable()) -> void:
	var n := int(sure * 60.0)
	for i in n:
		_process(1.0 / 60.0)
		if kosul.is_valid() and kosul.call():
			return

func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var cikti := _arg_s(argv, "--ekran")
	if cikti == "":
		return
	if argv.has("--fps-olc"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	tohum = int(_arg_f(argv, "--tohum", 3.0))
	tur_sifirla()
	botlari_kur()
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "asama1"
	if sahne == "poz_montaj":
		await _montaj(cikti)
		get_tree().quit()
		return
	_sahne_kur(sahne)
	var sure := _arg_f(argv, "--sure", 0.6)
	if _yakala.is_valid():
		sure = maxf(sure, 6.0)
	var kare := 0
	var baslangic := Time.get_ticks_usec()
	var en_uzun := 0
	var onceki := baslangic
	var yakala_t := -1.0
	while (Time.get_ticks_usec() - baslangic) / 1000000.0 < sure:
		if _yakala.is_valid() and not argv.has("--fps-olc"):
			if yakala_t < 0.0 and _yakala.call():
				yakala_t = zaman
			if yakala_t >= 0.0 and zaman - yakala_t >= _gecikme:
				break
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		en_uzun = maxi(en_uzun, simdi - onceki)
		onceki = simdi
		kare += 1
	var gecen := (Time.get_ticks_usec() - baslangic) / 1000000.0
	ekran_dondur = true
	await RenderingServer.frame_post_draw
	if argv.has("--fps-olc"):
		print("FPS olcumu: ortalama %.1f  (%d kare / %.2f sn)  en uzun kare %.1f ms  karakter cizimi %.2f ms  arayuz %.2f ms  piksel efekt %.3f ms" % [
				kare / gecen, kare, gecen, en_uzun / 1000.0, _katman.cizim_ms, _arayuz.cizim_ms,
				$Efektler.cizim_ms if has_node("Efektler") else 0.0])
	print("sahne %s  faz %s  t %.2f  asama %d  puan %d / %d  bag %s" % [sahne, faz, muzik_t, asama,
			takim_puani(0), takim_puani(1), str(bag_aktif)])
	var img := get_viewport().get_texture().get_image()
	img.save_png(cikti)
	var alan := _arg_s(argv, "--kirp-alan")   # "x,y,en,boy,yol": ekran bolgesinin 2x yakin kirpimi
	if alan != "":
		var pa := alan.split(",")
		var bolge := img.get_region(Rect2i(int(pa[0]), int(pa[1]), int(pa[2]), int(pa[3])))
		bolge.resize(int(pa[2]) * 2, int(pa[3]) * 2, Image.INTERPOLATE_NEAREST)
		bolge.save_png(pa[4])
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		var oi := int(_arg_f(argv, "--kirp-oyuncu", 0.0))
		var o: DansOyuncu = oyuncular[oi]
		var y := figur_yeri(o)
		var w := uv(y.x, y.y)
		var p := ekran(w.x, w.y, 1.3)
		var en := 400
		var x := clampi(int(p.x) - en / 2, 0, 1920 - en)
		var yy := clampi(int(p.y) - en / 2, 0, 1080 - en)
		var parca := img.get_region(Rect2i(x, yy, en, en))
		parca.resize(en * 2, en * 2, Image.INTERPOLATE_NEAREST)
		parca.save_png(kirp)
	get_tree().quit()

# Bir oyuncunun t'den sonraki ilk notasi (tur filtresiyle)
func sonraki_nota(oi: int, t: float, tur := "") -> Dictionary:
	var o: DansOyuncu = oyuncular[oi]
	for n in o.notalar:
		if float(n["t"]) >= t and (tur == "" or n["tur"] == tur):
			return n
	return {}

func _son_olay(tur: String, oi := -1) -> bool:
	for e in efekt_olaylari:
		if e["tur"] == tur and (oi < 0 or e.get("oyuncu", -1) == oi):
			return true
	return false

func _sahne_kur(sahne: String) -> void:
	match sahne:
		"geri_sayim":
			ileri_sar(1.3)
		"asama1":
			ileri_sar(denge.geri_sayim + 8.6)
		"isabet_mukemmel":
			ileri_sar(denge.geri_sayim + 6.0)
			_yakala = func() -> bool: return _son_olay("isabet", 0) and oyuncular[0].son_kalite == 2
			_gecikme = 0.07
		"kacti_tekleme":
			ileri_sar(denge.geri_sayim + 7.0)
			(girdiler[0] as DansBot).zorla_kacir = 1
			_yakala = func() -> bool: return oyuncular[0].tekle_kalan > 0.0 and oyuncular[0].tekle_kalan < denge.tekleme_suresi - 0.12
		"carpan_x3":
			# mavi ruh arada kacirir (bag olusmasin), mavi sovalye 16. isabette x3 olur
			girdiler[1].kusur = 0.35
			girdiler[2].kusur = 0.25
			ileri_sar(50.0, func() -> bool: return oyuncular[0].seri >= 15)
			_yakala = func() -> bool: return etkin_carpan(oyuncular[0]) >= 3
			_gecikme = 0.25
		"bag_bonusu":
			girdiler[2].kusur = 0.2
			girdiler[3].kusur = 0.2
			ileri_sar(40.0, func() -> bool: return takim_ortak[0] >= 1)
			_yakala = func() -> bool: return bag_aktif[0]
			_gecikme = 0.4
		"esli_figur":
			var e := sonraki_nota(0, 20.0, "esli")
			ileri_sar(denge.geri_sayim + float(e["t"]) - 0.3)
			_yakala = func() -> bool: return oyuncular[0].figur >= 0 and oyuncular[0].figur_t > 0.32
		"tutma":
			var n := sonraki_nota(0, 21.0, "tutma")
			if n.is_empty():
				n = sonraki_nota(1, 21.0, "tutma")
			ileri_sar(denge.geri_sayim + float(n["t"]) - 0.4)
			_yakala = func() -> bool:
				for o: DansOyuncu in oyuncular:
					if o.tutulan >= 0 and o.tutma_t > 0.25:
						return true
				return false
		"ipucu":
			ileri_sar(denge.geri_sayim + 2.2)
		"asama_afisi":
			ileri_sar(denge.geri_sayim + denge.asama_sinirlari[0] + 0.4)
		"esli_gelen":
			# esli figur notasi henuz inerken (altin halka ve seritler arasi bag)
			var e2 := sonraki_nota(0, 20.0, "esli")
			ileri_sar(denge.geri_sayim + float(e2["t"]) - 0.9)
			_yakala = func() -> bool: return muzik_t >= float(e2["t"]) - 0.6
		"final_gelen":
			ileri_sar(denge.geri_sayim + dizi.final_t - 1.0)
			_yakala = func() -> bool: return muzik_t >= dizi.final_t - 0.7
		"asama3_kombo":
			var k := sonraki_nota(0, 44.0, "kombo")
			if k.is_empty():
				k = sonraki_nota(0, 40.0, "kombo")
			if k.is_empty():
				k = sonraki_nota(1, 40.0, "kombo")
			ileri_sar(denge.geri_sayim + float(k["t"]) - 0.75)
			_yakala = func() -> bool: return muzik_t >= float(k["t"]) - 0.32
		"final_pozu":
			# kirmizi sovalye finali kacirir: iki kapanis yan yana (basarili / bozuk)
			(girdiler[2] as DansBot)._karar[oyuncular[2].notalar.size() - 1] = "atla"
			ileri_sar(denge.geri_sayim + dizi.final_t - 1.0)
			_yakala = func() -> bool: return faz == "final" and faz_t > 0.6
		"sonuc":
			girdiler[2].kusur = 0.15
			girdiler[3].kusur = 0.15
			ileri_sar(denge.geri_sayim + dizi.final_t + denge.final_poz_suresi + 1.0)
		"seyirci":
			girdiler[2].kusur = 0.55
			girdiler[3].kusur = 0.55
			ileri_sar(40.0, func() -> bool: return bag_aktif[0] and seyirci_durum[1] == "yuh")
			_yakala = func() -> bool: return seyirci_durum[0] == "tezahurat"
			_gecikme = 1.2
		"ortak_gelen":
			# 13 Aralik: ortak notalar inerken (takim renginde ince bag + dis halka) ve bag ilerlemesi noktalari
			# (mavi: 1 dolu; kirmizi arada kacirir)
			girdiler[2].kusur = 0.3
			girdiler[3].kusur = 0.3
			ileri_sar(40.0, func() -> bool: return takim_ortak[0] == 1 and not bag_aktif[0] and muzik_t > 6.0)
			_yakala = func() -> bool:
				for c in _arayuz.ortak_ciftleri():
					var dt: float = float(oyuncular[0].notalar[c[0]]["t"]) - muzik_t
					if dt > 0.55 and dt < 0.95 and takim_ortak[0] == 1:
						return true
				return false
		"en_kotu":
			# FPS: 3. asama, iki takim bag bonusunda, seyirci tezahuratta
			ileri_sar(denge.geri_sayim + 47.0)

# Dans pozlarinin montaji: her poz icin mavi sovalye ve ruhun yakin kirpimi tek resimde.
const MONTAJ := ["bekle", "a", "b", "daire", "ucgen", "a+b", "a+daire", "ucgen+b", "ucgen+daire", "tutma", "tekle",
	"bag", "dondurme", "kaldirma", "egilme", "final", "basarisiz", "zafer", "yenilgi"]

func _montaj(cikti: String) -> void:
	ileri_sar(denge.geri_sayim + 1.0)
	for g in girdiler:
		g.acik = false
	var sutun := 5
	var en := 300
	var boy := 258
	var satir := ceili(MONTAJ.size() / float(sutun))
	var sonuc_img := Image.create_empty(en * sutun, boy * satir, false, Image.FORMAT_RGBA8)
	sonuc_img.fill(Color.BLACK)
	var o: DansOyuncu = oyuncular[0]
	var r: DansOyuncu = oyuncular[1]
	var sy := figur_yeri(o)
	var ry := figur_yeri(r)
	var orta := uv((sy.x + ry.x) * 0.5, sy.y)
	for i in MONTAJ.size():
		zorla_poz = MONTAJ[i]
		for oo: DansOyuncu in oyuncular:
			oo.figur_t = 0.45
			oo.tutma_t = 0.3
		montaj_etiket = MONTAJ[i]
		var p := ekran(orta.x, orta.y, 1.2)
		montaj_yer = p + Vector2(-150.0, -258.0)
		for k in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var x := clampi(int(p.x) - 280, 0, 1920 - 560)
		var y := clampi(int(p.y) - 280, 0, 1080 - 480)
		var parca := img.get_region(Rect2i(x, y, 560, 480))
		parca.resize(en, int(480.0 * en / 560.0), Image.INTERPOLATE_NEAREST)
		sonuc_img.blit_rect(parca, Rect2i(0, 0, parca.get_width(), mini(parca.get_height(), boy)),
				Vector2i((i % sutun) * en, (i / sutun) * boy))
	sonuc_img.save_png(cikti)
