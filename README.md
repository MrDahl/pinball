# Kredsløb

Et stiliseret 3D-flipperspil til Android i højformat med syv baner: Blockforge, Rummet, Skoven, Månen, Maskinen, Neonbyen og Mars, lavet i Godot 4.4 og GDScript. Spilles helt offline, uden reklamer og konti. Appen bruger kun internettet, når du selv trykker på "Se efter opdateringer".

Af Marc Sonne Dahl, bygget sammen med Claude.

![Skærmbillede](docs/skaermbillede.png)

## Sådan spiller du

- **Flippere:** hold venstre eller højre halvdel af skærmen nede.
- **Affyring:** træk ned i højre side og slip.
- **Pause:** tryk på pointtallet, eller brug tilbage-knappen.
- **På computer:** piletaster eller A/D, mellemrum (affyring) og Esc (pause).

Alle regler står i [docs/spilleregler.md](docs/spilleregler.md).

## Åbn projektet

1. Hent [Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) (standardudgaven).
2. Importér `game/project.godot`, og tryk F5.

## Byg en APK

1. Installér Godots eksportskabeloner, Android SDK (build-tools og platform-tools) og et JDK, og angiv stierne i Godots Editor Settings.
2. Lav din egen signeringsnøgle med `keytool`. Nøglen må ikke lægges i repoet.
3. Sæt `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` og `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`.
4. Kør i `game/`: `godot --headless --export-release Android ../kredsloeb-pinball.apk`

En app kan kun opdateres med en APK, der er signeret med samme nøgle som den installerede.

## Udgiv en ny version

Knappen "Se efter opdateringer" i spillets indstillinger spørger GitHub efter den nyeste udgivelse og åbner filen i browseren.

1. Hæv `version/code` og `version/name` i `game/export_presets.cfg` og `config/version` i `game/project.godot`. De to versionsnavne skal være ens.
2. Byg APK'en med samme signeringsnøgle som før.
3. Lav en udgivelse under Releases med et tag som `v0.8`, og vedhæft APK'en. Den må ikke være markeret som "pre-release", for så finder appen den ikke.

## Projektets opbygning

| Sti | Indhold |
| --- | --- |
| `game/scripts/tuning.gd` | Alle tal for fysik, tempo og point. Start her, hvis noget skal føles anderledes. |
| `game/scripts/sim.gd` | Fysikken: kugler, flippere, rampe, ormehuller. Kender ikke til grafik. |
| `game/scripts/tables.gd` | Banernes navne, farver og missioner. |
| `game/scripts/main.gd` | Regler, missioner, touch og menuer. |
| `game/scripts/table_view.gd` | Alt det, man ser på banen. |
| `game/scripts/arena/` | Blockforge, Skoven, Maskinen og Neonbyen: ekstra fysik og én regelfil pr. bane. |
| `game/scripts/updater.gd` | Spørger GitHub efter nye versioner. |
| `game/scripts/sfx.gd` | Lyd og vibration. |
| `game/tests/` | Automatiske tests og en bot, der spiller hele spil. |
| `tools/` | Python-scripts, der laver bane, 3D-modeller, banekunst og lyde. |

Fysikken er skrevet til spillet og bruger ikke Godots indbyggede. Den regner i faste trin (480 pr. sekund ved tempo 1,0), så kuglen ikke ryger gennem vægge.

### Ændr banen

`tools/layout.py` er kilden til både kollisioner og 3D-modeller, så de altid passer sammen.
Hver bane har sin egen mappe i `game/assets/`. Rummet, Månen og Mars laves af `layout.py`, `meshes.py` og `art_themes.py`. Blockforge, Skoven, Maskinen og Neonbyen laves af `arena.py` (Blockforges figurer og banekunst ligger i `blockforge.py`), og deres spilleregler ligger i `game/scripts/arena/`. Alle baner har en post i `tables.gd`, og rækkefølgen dér er rækkefølgen i menuen. Den første bane vises, når appen åbner.

```
pip install numpy scipy shapely mapbox_earcut cairosvg pillow
tools/build.sh              # alle baner
tools/build.sh moon mars    # kun nogle af dem
```

## Test

```
GODOT=/sti/til/godot game/tests/run.sh
TABLE=mars GAMES=5 GODOT=/sti/til/godot game/tests/run.sh play
TABLE=neon GAMES=30 GODOT=/sti/til/godot game/tests/run.sh balance
```

`balance` lader en bot spille hele spil og måler, hvor længe de varer. Brug den til at holde banerne lige svære. Hullet mellem flipperne styres af `FL` i `layout.py` og `arena.py`.

## Kendte begrænsninger

- Afprøvet på Google Pixel 9 Pro, Google Pixel 11 Pro og Samsung Galaxy Tab 10+ (version 0.5). APK'en er til 64-bit ARM.
- Der er ingen baggrundsmusik og intet valg af grafikkvalitet.

## Skrifttyper

Righteous og Exo 2 er under SIL Open Font License. Licenserne ligger i `docs/`. Modeller, banekunst og lyde er lavet til spillet af scripts i `tools/`.
