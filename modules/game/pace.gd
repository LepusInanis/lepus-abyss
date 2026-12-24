extends RefCounted
## Units are completed ranks, not the 1-based display level. Old ranks retain
## their paid price. Only the *future* slope changes at a migration boundary.
static func extra(n: int) -> int:
	var m := maxi(n-2,0)
	return m*m*(15+m)

static func threshold(n: int, origin: int=0) -> int:
	return 10*n*n+maxi(0,extra(n)-extra(origin))

static func level(xp: int, origin: int=0) -> int:
	if xp<40:return 1+int(xp>=10)
	var lo := maxi(2,origin)
	var hi := lo+1
	while threshold(hi,origin)<=xp:
		hi*=2
	while hi>lo+1:
		var middle := (hi+lo)>>1
		if threshold(middle,origin)<=xp:
			lo = middle
		else:
			hi = middle
	return lo+1

static func migrate(origins: Dictionary, key: String, amount: int, old: Variant) -> bool:
	var rank := floori(sqrt(amount/10.0))
	if old!=null:
		if not old is Dictionary:return false
		var n: Variant = old.get(key,0.0)
		if not n is float or not is_finite(n) or n!=floorf(n) or n<0 or n>rank:return false
		rank = int(n)
	if rank>2:
		origins[key]=rank
	return true
