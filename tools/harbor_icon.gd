extends SceneTree
## Generate a Windows icon outside the project from the same source as the game.
const Mark=preload("res://harbor_icon.gd")
const SIZES=[16,24,32,48,64,128,256]

func _initialize():
	var folder=OS.get_environment("SUNBEAM_ICON_DIR")
	if not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder):
		quit(1)
		return
	var file=FileAccess.open(folder.path_join("Harbor.ico"),FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_16(0)
	file.store_16(1)
	file.store_16(SIZES.size())
	var offset=6+16*SIZES.size()
	var layers=[]
	for size in SIZES:
		var img=Mark.image(size)
		if not img:
			quit(1)
			return
		var data=img.save_png_to_buffer() if size==256 else dib(img,size)
		for dim in 2:file.store_8(size%256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(data.size())
		file.store_32(offset)
		offset+=data.size()
		layers.append(data)
	for data in layers:file.store_buffer(data)
	file.close()
	if Mark.image(1024).save_png(folder.path_join("Harbor.png"))!=OK:
		quit(1)
		return
	print("Sunbeam Harbor Windows artwork ",SIZES)
	quit()

func dib(img:Image,size:int)->PackedByteArray:
	# 32-bit BGRA, bottom up. Legacy AND mask rows are DWORD aligned.
	var stride=ceili(size/32.)*4
	var mask=40+size*size*4
	var data=PackedByteArray()
	data.resize(mask+stride*size)
	data.encode_u32(0,40)
	data.encode_u32(4,size)
	data.encode_u32(8,size*2)
	data.encode_u16(12,1)
	data.encode_u16(14,32)
	data.encode_u32(20,size*size*4)
	for y in size:
		for x in size:
			var col=img.get_pixel(x,size-1-y)
			var index=40+4*(size*y+x)
			data[index]=col.b8
			data[index+1]=col.g8
			data[index+2]=col.r8
			data[index+3]=col.a8
			if not col.a8:data[mask+stride*y+x/8]|=128>>(x%8)
	return data
