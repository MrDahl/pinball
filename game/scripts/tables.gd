class_name Tables
## One entry per table: names, colours, missions. Geometry lives in assets/<id>/layout.json.
## To add a table: extend tools/layout.py, run tools/build.sh and add an entry here.
enum {BUMP, RAMP, BANK, STAR, ORBIT, DROP, HOLE, SPIN, TOY, STORM}
## The menu shows the tables in this order; the first one is on screen when the app opens.
## Tables with `rules` are arena tables: own outline, own physics elements and own rules.
const ALL := [
	{id="blockforge", name="Blockforge", tag="Saml, smed og overlev natten", bg="1c2a3c", ambient="c4d2e6", sun="fff1d8", lamp_off="39434f", storm_col="ffb84d", rules="res://scripts/arena/blockforge_rules.gd", missions=[[BUMP,"","",1]]},
	{id="space", name="Rummet", tag="Den store galakserejse", bg="21183f", ambient="a9a4ea", sun="ffeedd", lamp_off="39347f", sling="ff6b5e", swirl="b48cff",
	 hues=["38e0d0","38e0d0","38e0d0","b48cff","b48cff"], lens=["6ff5ff","ffd9ff"],
	 orbit="Kredsløb", hole="Ormehul", star="stjerner", storm="Solstorm", storm_col="ffd166",
	 toy="", missions=[
		[BUMP,"Reaktorladning","Ram bumperne",15],[RAMP,"Hyperdrive","Skyd rampen",2],[BANK,"Signallås","Ram de tre gule mål",3],[STAR,"Stjernestøv","Rul over stjernerne",5],
		[ORBIT,"Kredsløbssekvens","Skyd begge blå baner",2],[DROP,"Meteorregn","Vælt meteorerne",3],[HOLE,"Ormehul","Rejs gennem ormehullet",2],[SPIN,"Turbine","Drej snurrerne",25],[STORM,"Solstorm","",30]]},
	{id="forest", name="Skoven", tag="Et år på en bane", bg="1d3323", ambient="cfe6c8", sun="fff4d8", lamp_off="3f5f38", storm_col="ffe14d", rules="res://scripts/arena/forest_rules.gd", missions=[[BUMP,"","",1]]},
	{id="moon", name="Månen", tag="Let tyngdekraft og en lander", bg="161822", ambient="cfd3e2", sun="fff6e6", lamp_off="3a3e54", sling="ff8a3c", swirl="ffb35c",
	 hues=["7fd0ff","7fd0ff","7fd0ff","ffb35c","ffb35c"], lens=["dff3ff","ffe2b8"],
	 orbit="Månebane", hole="Krater", star="månesten", storm="Solvind", storm_col="ffd166",
	 toy="Landeren", missions=[
		[BUMP,"Nedtælling","Ram bumperne",10],[RAMP,"Opsendelse","Skyd rampen",2],[TOY,"Månelanding","Skub landeren ned",5],[STAR,"Månesten","Saml månesten",5],
		[ORBIT,"Månebane","Skyd begge blå baner",2],[DROP,"Antenner","Vælt antennerne",3],[BANK,"Radiokontakt","Ram de tre gule mål",3],[HOLE,"Månekrater","Rejs gennem krateret",2],[STORM,"Solvind","",30]]},
	{id="machine", name="Maskinen", tag="Slå Vogteren", bg="15171c", ambient="aab6cc", sun="ffeedd", lamp_off="2a2e37", storm_col="ffc23d", rules="res://scripts/arena/machine_rules.gd", missions=[[BUMP,"","",1]]},
	{id="neon", name="Neonbyen", tag="Riv muren ned", bg="0b0920", ambient="8a7cff", sun="dfe0ff", lamp_off="221a4e", storm_col="ffe14d", rules="res://scripts/arena/neon_rules.gd", missions=[[BUMP,"","",1]]},
	{id="mars", name="Mars", tag="Pas på de grønne", bg="1c1024", ambient="d8a9c4", sun="ffe2c4", lamp_off="4a2040", sling="ff6b3c", swirl="7dff8a",
	 hues=["c4f04a","c4f04a","c4f04a","ff8a5c","ff8a5c"], lens=["eaffb0","ffd9c4"],
	 orbit="Marsbane", hole="Tunnel", star="krystaller", storm="Støvstorm", storm_col="ffb070",
	 toy="UFO'en", missions=[
		[BUMP,"Kontakt","Ram bumperne",15],[DROP,"Invasion","Ram rumvæsnerne",3],[TOY,"UFO-jagt","Skyd UFO'en ned",3],[RAMP,"Flugtvej","Skyd rampen",2],
		[STAR,"Krystaljagt","Saml krystallerne",5],[HOLE,"Rumvæsnernes tunnel","Rejs gennem tunnelen",2],[ORBIT,"Marsbaner","Skyd begge grønne baner",2],[BANK,"Laserkanon","Ram de tre gule mål",3],[STORM,"Støvstorm","",30]]},
]
