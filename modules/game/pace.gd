extends RefCounted
## Units are completed ranks, not the 1-based display level. Old ranks retain
## their paid price. Only the *future* slope changes at a migration boundary.
# Schema 3. Preserve already earned ranks, then price the incremental
# training. Factored differences avoid a large historical cube overflowing.
static func threshold(n:int,origin:int=0)->int:
	var paid:=mini(origin,n)
	var trail:=float(n-paid)*(n*n+n*paid+paid*paid)
	return 10*paid*paid+32*(n-paid)*(n+paid)+roundi(minf(3.0*trail,4e18))

static func previous(n: int, origin: int=0) -> int:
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

static func level(xp: int, origin: int=0, legacy:=false) -> int:
	var lo:=origin
	var hi := lo+1
	while (previous(hi,origin) if legacy else threshold(hi,origin))<=xp:
		hi*=2
	while hi>lo+1:
		var middle := (hi+lo)>>1
		if (previous(middle,origin) if legacy else threshold(middle,origin))<=xp:
			lo = middle
		else:
			hi = middle
	return lo+1

static func migrate(origins: Dictionary, key: String, amount: int, old: Variant, legacy:=false) -> bool:
	var rank := floori(sqrt(amount/10.0))
	if old!=null:
		if not old is Dictionary:return false
		var n: Variant = old.get(key,0.0)
		if not n is float or not is_finite(n) or n!=floorf(n) or n<0 or n>rank:return false
		rank = int(n)
	if legacy:rank=level(amount,rank,true)-1
	if rank>0:
		origins[key]=rank
	return true
