extends RefCounted
## On-demand only. Android 11+ may retain deaths of an earlier APK. Never
## collect process names, descriptions or data from another package.
const REASONS := ["unknown","exit_self","signaled","low_memory","java_crash",
	"native_crash","anr","initialization_failure","permission_change","excessive_resource",
	"user_requested","user_stopped","dependency_died","other","freezer","package_state","package_updated"]

static func available(obj: Variant, name: String) -> bool:
	return obj is Object and obj.has_method("has_java_method") and obj.has_java_method(name)

static func collect() -> Dictionary:
	var found := recent()
	return summarize(found.items) if found.has("items") else found

static func recent() -> Dictionary:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return {"status":"unavailable"}
	var runtime := Engine.get_singleton("AndroidRuntime")
	var activity: Variant = runtime.call("getActivity")
	if not available(activity,"getSystemService") or not available(activity,"getPackageName"):
		return {"status":"no_service"}
	var manager: Variant = activity.getSystemService("activity")
	if not available(manager,"getHistoricalProcessExitReasons"):
		return {"status":"unsupported"}
	var items: Variant = manager.getHistoricalProcessExitReasons(activity.getPackageName(),0,8)
	if not available(items,"toArray"):
		return {"status":"unavailable"}
	var history: Variant = items.toArray()
	if not history is Array:
		return {"status":"unavailable"}
	return {"status":"ok","items":history.slice(0,8)}

static func summarize(values: Variant) -> Dictionary:
	if not values is Array:
		return {"status":"unavailable"}
	var entries: Array = []
	for item in values.slice(0,8):
		if not available(item,"getReason"):
			continue
		var reason := int(item.getReason())
		var row := {"code":reason,"reason":REASONS[reason] if reason>=0 and reason<REASONS.size() else "unmapped"}
		for field: String in ["Status","Pid","Timestamp","Importance","Pss","Rss"]:
			if available(item,"get"+field):
				row[field.to_lower()] = item.call("get"+field)
		entries.append(row)
	return {"status":"ok","memory_unit":"KiB","timestamp_unit":"unix_ms","entries":entries}
