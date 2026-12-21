extends RefCounted
## PBKDF2-HMAC-SHA256, one 32-byte output block. Use Godot for HMAC and comparison.
const COST=600000

static func derive(pin:String,salt:PackedByteArray,rounds:int)->PackedByteArray:
	var crypto:=Crypto.new()
	var key:=pin.to_utf8_buffer()
	var u:=crypto.hmac_digest(HashingContext.HASH_SHA256,key,salt+PackedByteArray([0,0,0,1]))
	var block:=u.duplicate()
	for count in range(1,rounds):
		u=crypto.hmac_digest(HashingContext.HASH_SHA256,key,u)
		for i in range(0,32,8):
			block.encode_s64(i,block.decode_s64(i)^u.decode_s64(i))
	return block

static func create(pin:String)->String:
	var salt:=Crypto.new().generate_random_bytes(16)
	return "p1:"+salt.hex_encode()+":"+derive(pin,salt,COST).hex_encode()

static func matches(pin:String,saved:String)->bool:
	var parts:=saved.split(":")
	if parts.size()!=3 or parts[0]!="p1" or parts[1].length()!=32 or parts[2].length()!=64: return false
	return Crypto.new().constant_time_compare(parts[2].hex_decode(),derive(pin,parts[1].hex_decode(),COST))
