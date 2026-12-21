extends RefCounted
## Disposable input only. The runtime has no default credentials.
var base:=int(Time.get_ticks_usec()%10000)

func code(offset:int)->String:
	return "%04d"%((base+offset*137)%10000)
