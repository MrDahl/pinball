extends SceneTree
## Tests the update check: version compare, GitHub answers, and the screen itself.
var m; var t := 0; var step := 0; var srv := TCPServer.new(); var con: StreamPeerTCP; var body := ""; var code := 200; var got := {}
func ck(n,ok): print("PRINT ","OK   " if ok else "FAIL ",n)
func rel(v,u): return JSON.stringify({tag_name=v,assets=[{browser_download_url="https://github.com/MrDahl/pinball/releases/x.txt"},{browser_download_url=u,size=37000000}]})
func texts(n: Node) -> String:
	var s := ""
	for c in n.get_children(): s += (c.text+"|" if (c is Label or c is Button) and not c.is_queued_for_deletion() else "")+("" if c.is_queued_for_deletion() else texts(c))
	return s
func _initialize():
	m = load("res://main.tscn").instantiate(); root.add_child(m)
	ck("0.10 er nyere end 0.9", Updater.newer("v0.10","0.9")); ck("samme version er ikke nyere", not Updater.newer("v0.7","0.7")); ck("0.7.1 er nyere end 0.7", Updater.newer("0.7.1","0.7")); ck("aeldre er ikke nyere", not Updater.newer("0.6","0.7"))
	var good := Updater.PAGE+"download/v9.0/kredsloeb-pinball.apk"
	ck("ny version findes", Updater.read(0,200,rel("v9.0",good),"0.7").state=="new"); ck("fremmed adresse afvises", Updater.read(0,200,rel("v9.0","https://evil.example/a.apk"),"0.7").state=="none")
	ck("nyeste", Updater.read(0,200,rel("v0.7",good),"0.7").state=="latest"); ck("ingen udgivelser", Updater.read(0,404,"{}","0.7").state=="none"); ck("ugyldigt svar", Updater.read(0,200,"<html>","0.7").state=="error"); ck("graense naaet", Updater.read(0,403,"{}","0.7").state=="error"); ck("intet net", Updater.read(HTTPRequest.RESULT_CANT_CONNECT,0,"","0.7").state=="error")
	srv.listen(18099,"127.0.0.1"); body = rel("v9.0",good)
func _process(_d):
	t += 1
	if srv.is_connection_available(): con = srv.take_connection()
	if con: 
		con.poll()
		if con.get_available_bytes() > 0: con.get_data(con.get_available_bytes()); con.put_data(("HTTP/1.1 %d OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [code,body.length(),body]).to_utf8_buffer())
	if t == 3: m.updater.api = "http://127.0.0.1:18099/"; m._settings(m._menu); ck("knappen findes", "Se efter opdateringer" in texts(m.ui)); m._updates(m._menu); ck("viser at den spoerger", "Spørger GitHub" in texts(m.ui))
	if t > 3 and step == 0 and "Hent" in texts(m.ui): step = 1; ck("skaermen tilbyder 9.0", "Version 9.0 er klar" in texts(m.ui)); con = null; srv.stop(); m._updates(m._menu); t = 10
	if step == 1 and "Prøv igen" in texts(m.ui): step = 2; ck("uden net: proev igen", true); m._updates(m._menu); m._menu(); t = 1000
	if step == 2 and t > 1060: ck("forlade skaermen er sikkert", m.state == 0); step = 3; m.updater.done.connect(func(q): got = q); m.updater.api = "https://api.github.com/repos/%s/releases/latest" % Updater.REPO; m.updater.check(); t = 2000
	if step == 3 and not got.is_empty(): print("PRINT rigtig GitHub svarer: ",got); quit()
	if t > 6000 or (step < 3 and t > 900 and t < 1000): print("PRINT FAIL timeout trin ",step," ",texts(m.ui)); quit()
	return false
