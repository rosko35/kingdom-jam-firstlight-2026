class_name MenuSesYonetici
extends Node
## Lobi (kol_menusu) ve yukleme ekraninin sesleri. Emirhan, 13 Aralik.
##
## `Akis` (autoload) bunu kendi cocugu olarak kurar; kalici oldugu icin sahne degisse de muzik kesilmez,
## yumusakca gecer. Menu ve yukleme dosyalarina DOKUNMAZ: sahnenin kendi durum degiskenlerine bakar.
## - Lobi sahnesi (`kol_menusu.tscn`): `menu_lobi_muzik` (dongu). Gezinme: ana menu / oyun listesi secimi ve taraf
##   secimi yer degistirme. Onay: ekran ileri gecer (ana -> taraf -> oyun), ana menu butonuna basilir, taraf
##   secimde hazir olunur, ayarlar acilir. Geri: ekran geri gecer, hazirdan cikilir, ayarlar kapanir.
## - Yukleme ekrani (`yukleme_ekrani.tscn`): `menu_yukleme_muzik` (dongu). Ek ses yok.
## - Baska sahnede (oyunlar, akis kartlari): muzik 1 sn'de kapanir.
## Muzik "Muzik" veriyolundan, efektler efekt veriyolundan calar (ayarlar panelindeki kaydiricilar gecerli).
## Seviyeler ve eslemeler Claude'un ilk denemesi (ses duyulamadi, olcume dayali); kulakla ayarlanir.
## Dosyasi olmayan ses `eksik` sozlugune sayilir, sessiz gecilir.

signal caldi(ad: StringName)

const LOBI := "kol_menusu.tscn"
const YUKLEME := "yukleme_ekrani.tscn"

## Butun menu efektlerinin ortak ayari (dB).
@export var efekt_db := 3.0
## Ayni ses bu sureden sik calmaz.
@export var en_kisa_aralik := 0.05
## Muzigin acilis / kapanis suresi (sn).
@export var gecis_suresi := 1.0

var eksik := {}
var muzik_adi: StringName = &""

var _muzik: AudioStreamPlayer = null
var _sahne: Node = null
var _durum := {}
var _son_calis := {}
var _zaman := 0.0


func _process(dt: float) -> void:
	_zaman += dt
	var s := get_tree().current_scene
	if s != _sahne:
		_sahne = s
		_durum = {}
		_muzik_sec(_sahne_muzigi(s))
	if s != null and is_instance_valid(s) and _sahne_muzigi(s) == &"menu_lobi_muzik":
		_lobi_izle(s)


func _sahne_muzigi(s: Node) -> StringName:
	if s == null or not is_instance_valid(s):
		return &""
	var yol := s.scene_file_path
	if yol.ends_with(LOBI):
		return &"menu_lobi_muzik"
	if yol.ends_with(YUKLEME):
		return &"menu_yukleme_muzik"
	return &""


# ---------------------------------------------------------------- muzik

func _muzik_sec(ad: StringName) -> void:
	if ad == muzik_adi:
		return
	_kapat(_muzik)
	_muzik = null
	muzik_adi = ad
	if ad == &"":
		return
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return
	var p := SesBankasi.cal(self, ad, SesCalar.Serit.ORTA)
	if p == null:
		return
	if "loop" in p.stream:
		p.stream.loop = true
	var hedef := p.volume_db
	p.volume_db = -60.0
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", hedef, gecis_suresi)
	_muzik = p

func _kapat(m: AudioStreamPlayer) -> void:
	if m != null and is_instance_valid(m):
		var tw := m.create_tween()
		tw.tween_property(m, "volume_db", -60.0, gecis_suresi)
		tw.tween_callback(m.queue_free)


# ---------------------------------------------------------------- lobi efektleri

func _lobi_izle(s: Node) -> void:
	var ekran: String = str(s.get("ekran"))
	var onceki = _durum.get("ekran")
	if onceki != null and onceki != ekran:
		var ileri := _ileri(str(onceki), ekran)
		# ana menu butonuna basinca onay zaten calindi (animasyon bitince ekran gecer): ikinci kez calma
		if not (ileri and str(onceki) == "ana" and _zaman - float(_son_calis.get(&"menu_onay", -99.0)) < 1.5):
			_cal(&"menu_onay" if ileri else &"menu_geri")
	_durum["ekran"] = ekran
	match ekran:
		"ana":
			_degisti("ana_sec", s.get("ana_sec"), &"menu_gezinme")
			var kilit = s.get("_ana_kilit")
			if kilit == true and _durum.get("kilit") != true:
				_cal(&"menu_onay")
			_durum["kilit"] = kilit
		"oyun":
			_degisti("oyun_sec", s.get("oyun_sec"), &"menu_gezinme")
		"taraf":
			var konum = s.get("konum")
			if konum is Dictionary:
				_degisti("konum", konum.duplicate(), &"menu_gezinme")
			var hazir = s.get("hazir")
			if hazir is Dictionary:
				var say := _say(hazir)
				var onceki_say = _durum.get("hazir")
				if onceki_say != null and say != onceki_say:
					_cal(&"menu_onay" if say > onceki_say else &"menu_geri")
				_durum["hazir"] = say
	var ayar = s.get("_ayar")
	if ayar is Control:
		var acik: bool = ayar.visible
		var eski_acik = _durum.get("ayar")
		if eski_acik != null and acik != eski_acik:
			_cal(&"menu_onay" if acik else &"menu_geri")
		_durum["ayar"] = acik

# Ekran sirasi: ana -> taraf -> oyun.
func _ileri(eski: String, yeni: String) -> bool:
	var sira := ["ana", "taraf", "oyun"]
	var a := sira.find(eski)
	var b := sira.find(yeni)
	if a < 0 or b < 0:
		return true
	return b > a

func _degisti(anahtar: String, deger, ad: StringName) -> void:
	if _durum.has(anahtar) and _durum[anahtar] != deger:
		_cal(ad)
	_durum[anahtar] = deger

func _say(h: Dictionary) -> int:
	var n := 0
	for k in h:
		if h[k]:
			n += 1
	return n


func _cal(ad: StringName) -> AudioStreamPlayer:
	if _zaman - float(_son_calis.get(ad, -99.0)) < en_kisa_aralik:
		return null
	_son_calis[ad] = _zaman
	caldi.emit(ad)
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	return SesBankasi.cal(self, ad, SesCalar.Serit.ORTA, efekt_db)
