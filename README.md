# Kredsløb

Et stiliseret 3D-flipperspil med seks baner: Rummet, Månen, Mars, Neonbyen, Skoven og Maskinen til Android i højformat, lavet i Godot 4.4 og GDScript. Helt offline, uden reklamer og konti.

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

## Projektets opbygning

| Sti | Indhold |
| --- | --- |
| `game/scripts/tuning.gd` | Alle tal for fysik, tempo og point. Start her, hvis noget skal føles anderledes. |
| `game/scripts/sim.gd` | Fysikken: kugler, flippere, rampe, ormehuller. Kender ikke til grafik. |
| `game/scripts/tables.gd` | Banernes navne, farver og missioner. |
| `game/scripts/main.gd` | Regler, missioner, touch og menuer. |
| `game/scripts/table_view.gd` | Alt det, man ser på banen. |
| `game/scripts/arena/` | Neonbyen, Skoven og Maskinen: ekstra fysik og én regelfil pr. bane. |
| `game/scripts/sfx.gd` | Lyd og vibration. |
| `game/tests/` | Automatiske tests og en bot, der spiller hele spil. |
| `tools/` | Python-scripts, der laver bane, 3D-modeller, banekunst og lyde. |

Fysikken er skrevet til spillet og bruger ikke Godots indbyggede. Den regner i faste trin (480 pr. sekund ved tempo 1,0), så kuglen ikke ryger gennem vægge.

### Ændr banen

`tools/layout.py` er kilden til både kollisioner og 3D-modeller, så de altid passer sammen.
Hver bane har sin egen mappe i `game/assets/`. Rummet, Månen og Mars laves af `layout.py`, `meshes.py` og `art_themes.py`. Neonbyen, Skoven og Maskinen laves af `arena.py`, og deres spilleregler ligger i `game/scripts/arena/`. Alle baner har en post i `tables.gd`.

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
