class_name Updater
extends Node
## Asks GitHub for the newest release. Runs only when the player presses the button, never by itself.
## The app does not install anything: it opens the download, and Android checks the signature.
signal done(result: Dictionary)      # {state = "new" | "latest" | "none" | "error", version, url, notes}
const REPO := "MrDahl/pinball"
const PAGE := "https://github.com/MrDahl/pinball/releases/"
var api := "https://api.github.com/repos/%s/releases/latest" % REPO
var http: HTTPRequest

func _ready() -> void:
	http = HTTPRequest.new(); http.timeout = 12.0; http.body_size_limit = 1000000; add_child(http)
	http.request_completed.connect(func(res, code, _h, body): done.emit(read(res,code,body.get_string_from_utf8(),current())))
static func current() -> String: return str(ProjectSettings.get_setting("application/config/version","0"))
func check() -> void:
	http.cancel_request()
	if http.request(api,["Accept: application/vnd.github+json","User-Agent: Kredsloeb/"+current()]) != OK: done.emit.call_deferred({state="error"})
func cancel() -> void: http.cancel_request()

## True when version a is newer than b. "v0.10" is newer than "0.9".
static func newer(a: String, b: String) -> bool:
	var x := a.lstrip("vV").split("."); var y := b.lstrip("vV").split(".")
	for i in maxi(x.size(),y.size()):
		var p := x[i].to_int() if i < x.size() else 0; var q := y[i].to_int() if i < y.size() else 0
		if p != q: return p > q
	return false
static func read(res: int, code: int, body: String, now: String) -> Dictionary:
	if res != HTTPRequest.RESULT_SUCCESS: return {state="error"}
	if code == 404: return {state="none"}
	if code != 200: return {state="error"}
	var j := JSON.new()
	if j.parse(body) != OK or not j.data is Dictionary: return {state="error"}
	var d: Dictionary = j.data; var v := str(d.get("tag_name","")).lstrip("vV")
	if v == "": return {state="error"}
	if not newer(v,now): return {state="latest",version=v}
	var assets = d.get("assets",[])
	if assets is Array:
		for a in assets:
			if not a is Dictionary: continue
			var u := str(a.get("browser_download_url",""))
			if u.ends_with(".apk") and u.begins_with(PAGE): return {state="new",version=v,url=u,mb=float(a.get("size",0))/1048576.0}      # only ever our own release files
	return {state="none"}
