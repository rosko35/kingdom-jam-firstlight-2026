class_name KosuKosucu
extends RefCounted

# Hayat Kosusu kosucusu: ayakli ruh kadin (takim karari: roller ters doner, kadinlar kosar).
# Sol cubuk 8 yonlu kosu (ekrana gore), Carpi ziplama (sabit yukseklik, havada yon kontrolu),
# Kare atilma (kisa hizli hamle, havada bir kez; dokunulmazlik VERMEZ).
# Bosluga dusen ya da olduren tuzaga yakalanan kosucu SON CHECKPOINT'te yeniden belirir (takim karari).
# Konumlar metre: u yanal, v parkur boyunca, z ayak yuksekligi (kaya ustu 0).

const IX := 0.70710678
const IY := 0.35355339

var takim := 0
var u := 0.0
var v := 0.0
var z := 0.0
var vz := 0.0
var yon := PI * 0.5            # bakis (u, v duzleminde aci)
var adim := 0.0
var hiz := Vector2.ZERO        # bu karenin yatay hizi (cizim, bot)
var yerde := true
var kaya := 0                  # ustunde durulan kaya (-1 havada)
var son_kaya := 0              # en son basilan kaya (yakalama, catal)
var cayote := 0.0

var atilma_kalan := 0.0
var atilma_bekleme := 0.0
var atilma_yonu := Vector2(0.0, 1.0)
var havada_hakki := 1

var itme_hiz := Vector2.ZERO   # itilen / firlatilan kosucu yere inene kadar kontrolsuz
var itilme_kalan := 0.0
var itildi := false

var durum := "bekle"           # bekle, kosu, havada, atilma, itildi, dusus, olu, dogma, yakalandi, zafer, yenilgi
var dusus_kalan := 0.0
var olum_kalan := 0.0
var dokunulmaz_kalan := 0.0
var hiz_odulu_kalan := 0.0     # kandirma odulu (13 Aralik): kalan +hiz suresi (sn)
var yakalama_kalan := 0.0
var _yakalama_bas := Vector3.ZERO
var _yakalama_son := Vector3.ZERO
var yakalama_kaya := -1

var olum_sayisi := 0
var cp := 0                    # gecilen son checkpoint (parkur.cpler indeksi)
var bitirdi := false
var bitis_suresi := 0.0
var son_tuzak := -1            # son etkileyen tuzak turu (olum nedeni)
var son_tuzak_t := -99.0
var hayalet := {}              # olunen yerdeki soluk iz: u, v, z, yon, durum, t
var olum_nedeni := ""
var dogma_t := 0.0             # yeniden belirmeden bu yana (cizim)

# Oyun hissi (yalniz cizim ve "kil payi" algisi)
var kalkis_t := 99.0           # ziplamadan bu yana (esneme pozu)
var inis_t := 99.0             # inisten bu yana (cokme pozu)
var kaya_cikis_t := -99.0      # en son bir kayadan ayrilma ani (oyun saati)
var cikilan_kaya := -1         # o anda ayrilinan kaya
var kenarda_durdu := false     # bu karede yerde atilma kenarda durdu
var denge_yonu := 0.0          # 0: kenarda degil; +-1: kenarda denge topluyor (cizim)
var iz: Array = []             # atilma / kil payi icin son konumlar {u, v, z, yon, durum, adim, t}

# Ortak karakter katmani uyumu (odun yok)
var isi := 0.0
var tutustu := false

func _init(p_takim: int) -> void:
	takim = p_takim

func yerlestir(p_u: float, p_v: float) -> void:
	u = p_u
	v = p_v
	z = 0.0
	vz = 0.0
	yerde = true
	hiz = Vector2.ZERO
	itme_hiz = Vector2.ZERO
	itilme_kalan = 0.0
	itildi = false
	atilma_kalan = 0.0
	havada_hakki = 1
	yon = PI * 0.5
	iz.clear()
	denge_yonu = 0.0

func canli() -> bool:
	return durum != "olu" and durum != "dogma" and durum != "dusus" and durum != "yakalandi"

func kontrolde() -> bool:
	return canli() and not bitirdi

# Ekrana gore cubuk -> dunya yonu (Alev Diyari ekran_gorece_kontrol ile ayni)
static func dunya_yonu(c: Vector2) -> Vector2:
	if c.length() <= 0.0:
		return Vector2.ZERO
	var h := Vector2((c.x / IX + c.y / IY) * 0.5, (c.x / IX - c.y / IY) * 0.5)
	return h.normalized() * minf(1.0, c.length())

# Dunya yonu -> cubuk (bot ve test)
static func cubuk(h: Vector2) -> Vector2:
	if h.length() <= 0.0:
		return Vector2.ZERO
	var c := Vector2((h.x + h.y) * IX, (h.x - h.y) * IY)
	return c.normalized() * minf(1.0, h.length())

# Bir kare. Donus: olay listesi ("zipla", "atil", "indi", "dusus", "olum", "dogdu", "yerde_kaya")
func guncelle(dt: float, g: Girdi, p: KosuParkur, d: KosuDenge, zaman: float, aktif: bool) -> Array:
	var olaylar := []
	dokunulmaz_kalan = maxf(0.0, dokunulmaz_kalan - dt)
	hiz_odulu_kalan = maxf(0.0, hiz_odulu_kalan - dt)
	atilma_bekleme = maxf(0.0, atilma_bekleme - dt)
	dogma_t += dt
	kalkis_t += dt
	inis_t += dt
	kenarda_durdu = false
	var onceki_kaya := kaya if yerde else -1
	if bitirdi:
		_bitis_yuru(dt, d)
		return olaylar
	match durum:
		"olu", "dogma":
			olum_kalan -= dt
			if durum == "olu" and olum_kalan <= d.olum_suresi * 0.55:
				# dagilma bitti: son checkpoint'te belirmeye baslar
				var y := p.cp_yeri(takim, cp)
				yerlestir(y.x, y.y)
				kaya = p.cpler[cp]
				son_kaya = kaya
				durum = "dogma"
				dogma_t = 0.0
			if durum == "dogma" and olum_kalan <= 0.0:
				durum = "bekle"
				dokunulmaz_kalan = d.dokunulmazlik
				olaylar.append("dogdu")
			return olaylar
		"dusus":
			dusus_kalan -= dt
			vz -= d.yercekimi() * 0.6 * dt
			z += vz * dt
			u += itme_hiz.x * dt * 0.5
			v += itme_hiz.y * dt * 0.5
			if dusus_kalan <= 0.0:
				_ol(zaman, d, "bosluk")
				olaylar.append("olum")
			return olaylar
		"yakalandi":
			yakalama_kalan -= dt
			var k := 1.0 - clampf(yakalama_kalan / d.yakalama_suresi, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			var pp := _yakalama_bas.lerp(_yakalama_son, e)
			u = pp.x
			v = pp.y
			z = pp.z + sin(k * PI) * 1.2
			if yakalama_kalan <= 0.0:
				u = _yakalama_son.x
				v = _yakalama_son.y
				z = _yakalama_son.z
				vz = 0.0
				yerde = true
				kaya = yakalama_kaya
				son_kaya = kaya
				itme_hiz = Vector2.ZERO
				itilme_kalan = 0.0
				itildi = false
				havada_hakki = d.havada_atilma
				durum = "bekle"
				dokunulmaz_kalan = maxf(dokunulmaz_kalan, d.dokunulmazlik * 0.5)
				olaylar.append("indi")
			return olaylar
	if not aktif:
		hiz = Vector2.ZERO
		durum = "bekle"
		adim += dt * 1.2
		return olaylar

	# --- girdi ---
	var hareket := dunya_yonu(g.yon())
	var onceki_kayma := p.kaya_kayma(kaya, zaman - dt) if kaya >= 0 else 0.0

	# --- ziplama ---
	if (yerde or cayote > 0.0) and itilme_kalan <= 0.0 and g.yeni_basildi("a"):
		vz = d.kalkis_hizi()
		yerde = false
		cayote = 0.0
		z += 0.001
		kaya = -1
		kalkis_t = 0.0
		olaylar.append("zipla")
	cayote = maxf(0.0, cayote - dt)

	# --- atilma (tarif: kisa hizli hamle; havada bir kez) ---
	if atilma_kalan > 0.0:
		atilma_kalan -= dt
	elif atilma_bekleme <= 0.0 and not itildi and g.yeni_basildi("b") and (yerde or havada_hakki > 0):
		atilma_kalan = d.atilma_suresi
		atilma_bekleme = d.atilma_beklemesi
		atilma_yonu = hareket.normalized() if hareket.length() > 0.1 else Vector2(cos(yon), sin(yon))
		if not yerde:
			havada_hakki -= 1
			vz = maxf(vz, 0.0)
		olaylar.append("atil")

	# --- yatay ---
	var surus := hareket * d.kosu_hizi
	if hiz_odulu_kalan > 0.0:
		surus *= 1.0 + d.kandirma_hiz_orani      # kandirma odulu: yalniz kosu (atilma / itilme degil)
	if itildi:
		surus = itme_hiz
		itilme_kalan -= dt
	elif atilma_kalan > 0.0:
		surus = atilma_yonu * d.atilma_hizi()
	u += surus.x * dt
	v += surus.y * dt
	hiz = surus
	# sallanan kayadaki kosucu kayayla tasinir
	if yerde and kaya >= 0:
		u += p.kaya_kayma(kaya, zaman) - onceki_kayma
	if surus.length() > 0.1 and not itildi:
		yon = lerp_angle(yon, atan2(surus.y, surus.x), minf(1.0, dt * 14.0))

	# --- serit siniri (yalniz dag duzluklerinde etkili; kayalar seritten dar) ---
	var su := p.serit_u(takim)
	u = clampf(u, su - d.serit_yari, su + d.serit_yari)
	v = maxf(v, -d.dag_derinligi + 1.0)

	# --- yerde atilma bosluga TASMAZ (takim karari): kayanin kenarinda durur (sahte adim / yem araci).
	# Genis bosluk ancak ziplayip havada atilarak gecilir.
	if yerde and atilma_kalan > 0.0 and kaya >= 0:
		var kk0 := p.zemin_bul(takim, u, v, zaman)
		if kk0 < 0 or p.kaya_ust(takim, kk0) < -d.dusus_esigi:
			var r := p.kaya_kutu(takim, kaya, zaman).grow(-d.kenar_payi)
			u = clampf(u, r.position.x, maxf(r.position.x, r.end.x))
			v = clampf(v, r.position.y, maxf(r.position.y, r.end.y))
			atilma_kalan = 0.0
			kenarda_durdu = true
			olaylar.append("kenar")

	# --- dikey ---
	if not yerde:
		if atilma_kalan > 0.0:
			vz = 0.0                 # atilma havada yuksekligi korur
		else:
			# tam parabol adimi (kare hizindan bagimsiz yukseklik ve mesafe)
			z += vz * dt - 0.5 * d.yercekimi() * dt * dt
			vz -= d.yercekimi() * dt

	# --- zemin ---
	var kk := p.zemin_bul(takim, u, v, zaman)
	var ust := p.kaya_ust(takim, kk) if kk >= 0 else -INF
	if yerde:
		if kk < 0 or ust < -d.dusus_esigi:
			yerde = false
			cayote = d.cayote_suresi if kk < 0 else 0.0
			vz = minf(vz, 0.0)
			kaya = -1
		else:
			z = ust                  # kaya iniyorsa kosucu da iner (dusus esigini gecince duser)
			kaya = kk
			son_kaya = kk
	elif vz <= 0.0 and kk >= 0 and ust > -d.dusus_esigi and z <= ust + 0.001 and z >= ust - 0.35:
		z = ust
		vz = 0.0
		yerde = true
		kaya = kk
		son_kaya = kk
		havada_hakki = d.havada_atilma
		if itildi:
			itildi = false
			itilme_kalan = 0.0
			itme_hiz = Vector2.ZERO
		inis_t = 0.0
		olaylar.append("indi")
	if onceki_kaya >= 0 and (not yerde or kaya != onceki_kaya):
		kaya_cikis_t = zaman
		cikilan_kaya = onceki_kaya
	_iz_ekle(zaman)
	if not yerde and z < -d.dusus_esigi:
		durum = "dusus"
		dusus_kalan = d.dusus_suresi
		kaya = -1
		atilma_kalan = 0.0
		if not itildi:
			itme_hiz = hiz * 0.4
		itildi = false
		olaylar.append("dusus")
		return olaylar

	# --- animasyon durumu ---
	if itildi:
		durum = "itildi"
	elif atilma_kalan > 0.0:
		durum = "atilma"
	elif not yerde:
		durum = "havada"
	elif surus.length() > 0.2:
		durum = "kosu"
		adim += dt * (7.0 + surus.length() * 1.3)
	else:
		durum = "bekle"
		adim += dt * 1.2
		# kaya kenarinda duruyorsa denge toplar (yalniz poz)
		denge_yonu = 0.0
		if kaya >= 0 and p.kayalar[kaya]["tip"] != "dag":
			var rk := p.kaya_kutu(takim, kaya, zaman)
			var kenar_m := minf(minf(u - rk.position.x, rk.end.x - u), minf(v - rk.position.y, rk.end.y - v))
			if kenar_m < d.denge_mesafesi:
				denge_yonu = 1.0
				durum = "denge"
	return olaylar

# Son ~0,3 sn'nin konumlari (atilma silik izi, kil payi agir cekim izi; yalniz cizim)
func _iz_ekle(zaman: float) -> void:
	iz.append({"u": u, "v": v, "z": z, "yon": yon, "durum": durum, "adim": adim, "t": zaman})
	while iz.size() > 0 and zaman - float(iz[0]["t"]) > 0.3:
		iz.pop_front()

# Tuzak darbesi: yatay hizla itilir / firlatilir, yere inene kadar kontrolsuz
func it(yatay: Vector2, yukari: float, d: KosuDenge, tur: int, zaman: float) -> void:
	itme_hiz = yatay
	itilme_kalan = d.itilme_suresi
	itildi = true
	vz = yukari
	yerde = false
	kaya = -1
	z += 0.01
	atilma_kalan = 0.0
	son_tuzak = tur
	son_tuzak_t = zaman

# Dogrudan olum (ruh alevi)
func oldur(zaman: float, d: KosuDenge, neden: String) -> void:
	_ol(zaman, d, neden)

func _ol(zaman: float, d: KosuDenge, neden: String) -> void:
	if neden == "bosluk" and son_tuzak >= 0 and zaman - son_tuzak_t <= d.olum_nedeni_suresi:
		neden = KosuTuzak.AD[son_tuzak]
	olum_nedeni = neden
	hayalet = {"u": u, "v": v, "z": maxf(z, -1.2), "yon": yon, "durum": "olum", "t": zaman}
	durum = "olu"
	olum_kalan = d.olum_suresi
	olum_sayisi += 1
	hiz_odulu_kalan = 0.0         # VARSAYIM: olumde odul biter
	hiz = Vector2.ZERO
	atilma_kalan = 0.0
	itildi = false
	itme_hiz = Vector2.ZERO
	son_tuzak = -1

# Esin sovalyesi dusen kosucuyu yakalar ve kayaya geri tasir
func yakala(hedef: Vector3, hedef_kaya: int, d: KosuDenge) -> void:
	durum = "yakalandi"
	yakalama_kalan = d.yakalama_suresi
	_yakalama_bas = Vector3(u, v, z)
	_yakalama_son = hedef
	yakalama_kaya = hedef_kaya
	dusus_kalan = 0.0
	itme_hiz = Vector2.ZERO
	son_tuzak = -1

# Bitirdikten sonra bitis dagi ustunde zafer pozunda bekler
func _bitis_yuru(dt: float, _d: KosuDenge) -> void:
	z = 0.0
	vz = 0.0
	hiz = Vector2.ZERO
	durum = "zafer"
	adim += dt * 1.5
