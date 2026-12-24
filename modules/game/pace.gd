extends RefCounted
## Units are completed ranks, not the 1-based display level. Old ranks retain
## their paid price. Only the *future* slope changes at a migration boundary.
static func threshold(n: int, origin: int=0) -> int:
	# Keep ranks 1 and 2 attainable at 10 and 40 XP. The next four steps
	# each carry a small flat cost. At higher ranks a softer cubic takes
	# over. Factor the difference of cubes before multiplying, since saves
	# can have very large historical XP where each cube alone exceeds int64.
	var m := maxi(n-2,0)
	var a := mini(m,maxi(origin-2,0))
	var study := 50*(mini(m,4)-mini(a,4))
	var practice := 15*(m-a)*(m+a)
	var depth := (2.0/3.0)*(m-a)*(m*m+m*a+a*a)
	return 10*n*n+study+practice+roundi(minf(depth,4e18))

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
