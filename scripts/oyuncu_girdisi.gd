class_name OyuncuGirdisi extends Node
# Girdiyi dogrudan cihaz numarasindan okur (Giris Haritasi kullanilmaz).

const OLU_BOLGE := 0.2
const TETIK_ESIGI := 0.5
const EKRAN_SAGI := Vector3(0.7071068, 0.0, -0.7071068)
const EKRAN_YUKARISI := Vector3(-0.7071068, 0.0, -0.7071068)

@export var cihaz := 0

var _simdi := {"carpi": false, "kare": false, "r2": false, "options": false}
var _once := {"carpi": false, "kare": false, "r2": false, "options": false}


func _init() -> void:
	process_physics_priority = -100  # digerlerinden once guncellensin
	process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatilmisken de Options okunur (devam icin)


func _physics_process(_delta: float) -> void:
	_once = _simdi.duplicate()
	_simdi["carpi"] = Input.is_joy_button_pressed(cihaz, JOY_BUTTON_A)
	_simdi["kare"] = Input.is_joy_button_pressed(cihaz, JOY_BUTTON_X)
	_simdi["r2"] = Input.get_joy_axis(cihaz, JOY_AXIS_TRIGGER_RIGHT) > TETIK_ESIGI
	_simdi["options"] = Input.is_joy_button_pressed(cihaz, JOY_BUTTON_START)


func yon() -> Vector2:
	var v := Vector2(Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_Y))
	return v.limit_length(1.0) if v.length() > OLU_BOLGE else Vector2.ZERO


# Cubuk yukari = ekranda yukari (izometrik kameraya gore)
func dunya_yonu() -> Vector3:
	var v := yon()
	var d := EKRAN_SAGI * v.x + EKRAN_YUKARISI * (-v.y)
	return d.limit_length(1.0)


func carpi_basili() -> bool:
	return _simdi["carpi"]

func carpi_basildi() -> bool:
	return _simdi["carpi"] and not _once["carpi"]

func kare_basili() -> bool:
	return _simdi["kare"]

func kare_basildi() -> bool:
	return _simdi["kare"] and not _once["kare"]

func r2_basili() -> bool:
	return _simdi["r2"]

func r2_basildi() -> bool:
	return _simdi["r2"] and not _once["r2"]

func options_basili() -> bool:
	return _simdi["options"]

func options_basildi() -> bool:
	return _simdi["options"] and not _once["options"]


func titret(zayif: float, guclu: float, sure: float) -> void:
	Input.start_joy_vibration(cihaz, zayif, guclu, sure)
