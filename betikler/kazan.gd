class_name Kazan
extends RefCounted

# Son Savas: takimin iksir sunagi. Kod adi "kazan" kaldi; ekranda RUNLU TAS SUNAGI (kurban tasi,
# takim karari 12 Aralik). Ruh otlari sunaga birakir; bir tarifin iki otu da sunaktaysa runler
# parlamaya baslar ("kaynama", iki ot harcanir) ve denge.kaynama_suresi sn sonra iksir hazir olur
# (sunagin ustunde sise). Her iksirden en cok 1. Ise yaramayan fazla ot sunakta bekler.
# Sovalye sunaktaki rune ritimle vurarak MUHURLER (mekanik eski karistirmayla ayni):
# denge.ritim_araligi'nda bir vurus; vurusun +-ritim_toleransi icindeki ilk Carpi "iyi".
# Kalite = iyi / gecen vurus sayisi.

const CAN := 0
const HIZ := 1
const DONDURMA := 2
const IKSIR_ADLARI := ["CAN", "HIZ", "DONDURMA"]
const IKSIR_RENKLERI := [Color("#ff5a6a"), Color("#d8ff4a"), Color("#8ae8ff")]

var takim := 0
var u := 0.0
var v := 0.0
var otlar := [0, 0, 0, 0, 0, 0]   # cesit -> adet
var kaynayan := [0.0, 0.0, 0.0]   # iksir -> kalan kaynama (0 = kaynamiyor)
var hazir := [false, false, false]

# karistirma
var isabet := 0
var vurus_sayisi := 0             # gecen vurus (karar penceresi baslamis olsun olmasin, vurus ani gecmis)
var _karar := {}                  # vurus sirasi -> true/false (ilk basis karar verir)
var son_karar := 0                # 1 iyi, -1 iska, 0 yok (cizim icin)
var son_karar_t := 9.0            # son karardan beri gecen sure
var kaynama_gorsel := 0.0         # kabarcik efekti (0..1)

func _init(p_takim: int, p: Vector2) -> void:
	takim = p_takim
	u = p.x
	v = p.y

func kalite() -> float:
	if vurus_sayisi <= 0:
		return 0.0
	return clampf(float(isabet) / float(vurus_sayisi), 0.0, 1.0)

func guc(d: SavasDenge) -> float:
	return lerpf(d.guc_en_az, d.guc_en_cok, kalite())

# Iksir yapildi mi ya da kaynuyor mu (bir daha yapilamaz)
func yapildi(i: int) -> bool:
	return hazir[i] or kaynayan[i] > 0.0

func ot_at(cesit: int) -> void:
	otlar[cesit] += 1

# Tarifleri kontrol eder, kaynamayi ilerletir. Bu cagrida hazir olan iksirlerin listesi doner.
# baslayanlar (cikti): bu cagrida kaynamaya baslayan iksirler.
func guncelle(dt: float, d: SavasDenge, baslayanlar: Array = []) -> Array:
	son_karar_t += dt
	for i in d.tarifler.size():
		var tr: Vector2i = d.tarifler[i]
		if not yapildi(i) and otlar[tr.x] > 0 and otlar[tr.y] > 0:
			otlar[tr.x] -= 1
			otlar[tr.y] -= 1
			kaynayan[i] = d.kaynama_suresi
			baslayanlar.append(i)
	var biten := []
	var kayniyor := false
	for i in 3:
		if kaynayan[i] > 0.0:
			kaynayan[i] -= dt
			kayniyor = true
			if kaynayan[i] <= 0.0:
				kaynayan[i] = 0.0
				hazir[i] = true
				biten.append(i)
	kaynama_gorsel = move_toward(kaynama_gorsel, 1.0 if kayniyor else 0.0, dt * 3.0)
	return biten

func hazir_sayisi() -> int:
	var n := 0
	for h in hazir:
		if h:
			n += 1
	return n

# --- karistirma ritmi ---

# Faz zamani p'de gecen vurus sayisini gunceller (vurus k, (k+1)*T aninda).
func ritim_say(p: float, d: SavasDenge) -> void:
	vurus_sayisi = maxi(vurus_sayisi, int(floor(p / d.ritim_araligi + 0.0001)))

# Faz zamani p'de Carpi. Doner: 1 iyi, -1 iska, 0 yok sayildi (vurus zaten karara baglanmis / cok erken).
func karistir(p: float, d: SavasDenge) -> int:
	var T := d.ritim_araligi
	var k := int(round(p / T)) - 1
	if k < 0 or _karar.has(k):
		return 0
	var iyi := absf(p - (k + 1) * T) <= d.ritim_toleransi
	_karar[k] = iyi
	if iyi:
		isabet += 1
	son_karar = 1 if iyi else -1
	son_karar_t = 0.0
	return son_karar

# 0..1: daralan halkanin bir sonraki vurusa ilerlemesi (1 = vurus ani)
static func ritim_ilerleme(p: float, d: SavasDenge) -> float:
	return fposmod(p, d.ritim_araligi) / d.ritim_araligi
