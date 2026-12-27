extends RefCounted
# Build-only recorder. The shipped strip contains values, never a save or Journey.
static var labels:Dictionary={}
static func enabled()->bool:return OS.has_environment("LEPUS_PAIRS")
static func put(id:String,a:Variant,b:Variant,metric:String="",subject:String="",rank:int=1)->void:
	if not enabled():return
	if a==b:return
	var key:=id+"@"+str(rank)
	if key in labels:return
	labels[key]=[a,b,metric,subject]
	print("PAIR ",JSON.stringify([id,rank,a,b,metric,subject]))

static func delta(id:String,a:Variant,b:Variant,metric:String="",subject:String="",rank:int=1)->void:
	if a==b:return
	if a is Dictionary and b is Dictionary:
		for key:String in b:
			delta(id,a.get(key,0),b[key],metric,str(key),rank)
		for key:String in a:
			if key not in b:put(id,a[key],0,metric,str(key),rank)
	elif a is Array and b is Array:
		for i in mini(a.size(),b.size()):
			delta(id,a[i],b[i],metric.get_slice("|",i) if "|" in metric else metric,subject,rank)
	else:put(id,a,b,metric,subject,rank)
