class_name Ayarlar
extends RefCounted

# Oyun ayarlari (13 Aralik, Emre istegi): ses duzeyleri, tam ekran, titresim. Statik; sahneler arasi kalir,
# diske yazilmaz (web export'ta ayar dosyasi yok). Ayarlar paneli (ana menu ve duraklatma) bunu degistirir.

static var genel_ses := 0.8        # Master
static var muzik_ses := 0.8        # Muzik veri yolu
static var efekt_ses := 0.9        # Efekt + EfektSol + EfektSag + Ortam
static var tam_ekran := false
static var titresim := true        # Girdi.titret bunu okur

static func _yol(ad: String, oran: float) -> void:
	var i := AudioServer.get_bus_index(ad)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, oran <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(oran, 0.001)))

static func uygula_ses() -> void:
	_yol("Master", genel_ses)
	_yol("Muzik", muzik_ses)
	for ad in ["Efekt", "Ortam"]:
		_yol(ad, efekt_ses)

static func uygula_ekran() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tam_ekran else DisplayServer.WINDOW_MODE_WINDOWED)

static func ekran_oku() -> void:
	tam_ekran = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
