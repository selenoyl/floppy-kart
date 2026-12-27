class_name Avi
## Writes a film as an AVI full of JPEG pictures, without sound. That is the one
## kind of film that needs nothing but Godot to make, and Windows plays it by
## itself.

var _file: FileAccess
var _size := Vector2i.ZERO
var _rate := 25
var _sizes := PackedInt32Array()


func open(path: String, size: Vector2i, rate: int) -> bool:
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		return false
	_size = size
	_rate = rate
	_write_head()
	return true


func add(jpeg: PackedByteArray) -> void:
	_file.store_string("00dc")
	_file.store_32(jpeg.size())
	_file.store_buffer(jpeg)
	if jpeg.size() % 2:
		_file.store_8(0)
	_sizes.append(jpeg.size())


## The list of pictures goes last, and then the head can say how many there are.
func close() -> void:
	_file.store_string("idx1")
	_file.store_32(_sizes.size() * 16)
	var at := 4
	for size in _sizes:
		_file.store_string("00dc")
		_file.store_32(0x10)
		_file.store_32(at)
		_file.store_32(size)
		at += 8 + size + size % 2
	_file.seek(0)
	_write_head()
	_file.close()


func _write_head() -> void:
	var film := 0
	var biggest := 0
	for size in _sizes:
		film += 8 + size + size % 2
		biggest = maxi(biggest, size)
	var index := 8 + _sizes.size() * 16
	_file.store_string("RIFF")
	_file.store_32(4 + 8 + 192 + 12 + film + index)
	_file.store_string("AVI LIST")
	_file.store_32(192)
	_file.store_string("hdrlavih")
	_file.store_32(56)
	@warning_ignore("integer_division")
	for number: int in [1000000 / _rate, biggest * _rate, 0, 0x10, _sizes.size(), 0, 1, biggest, _size.x, _size.y, 0, 0, 0, 0]:
		_file.store_32(number)
	_file.store_string("LIST")
	_file.store_32(116)
	_file.store_string("strlstrh")
	_file.store_32(56)
	_file.store_string("vidsMJPG")
	for number: int in [0, 0, 0, 1, _rate, 0, _sizes.size(), biggest, 0xffffffff, 0]:
		_file.store_32(number)
	for side: int in [0, 0, _size.x, _size.y]:
		_file.store_16(side)
	_file.store_string("strf")
	_file.store_32(40)
	for number: int in [40, _size.x, _size.y]:
		_file.store_32(number)
	_file.store_16(1)
	_file.store_16(24)
	_file.store_string("MJPG")
	for number: int in [_size.x * _size.y * 3, 0, 0, 0, 0]:
		_file.store_32(number)
	_file.store_string("LIST")
	_file.store_32(4 + film)
	_file.store_string("movi")
