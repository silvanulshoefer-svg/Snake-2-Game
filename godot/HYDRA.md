# Chaos-Hydra – Finale in Runde 20

**Allgemeine Nutzerfreigabe28.10.2026:** «commit push and merge» bestätigt gemäss AGENTS Prüfung/Zufriedenheit mit beiden Bossen und Wurmreparatur und beauftragt GIT-09. HYDRA-04 für die allgemeine Abnahme abgeschlossen; konkrete Personen/Geräte/Dauer/Einzelmethoden nicht genannt. Die folgenden früher offenen Prüfstände und manuellen Checklisten bleiben historische Nachweise beziehungsweise Anleitungen.

Stand: **27.10.2026**, HYDRA-01 bis HYDRA-04. Der konkrete Nutzerauftrag ergänzt ausschliesslich den Endboss; Maschinenwurm, normale Gegner, klassisches Snake, Raster und Speichertechnologie bleiben erhalten. Menschliche Fairness-/Gestaltungsbeurteilung ist separat unter HYDRA-04 offen.

## Ausprobieren und Ablauf

**Hauptmenü → Teststart: Runde wählen → Runde 20** startet einen frischen Testdurchlauf mit normaler Dreier-Schlange und Guthaben null. Im regulären Durchlauf wird derselbe Kampf nach Runde19 erreicht; dessen Guthaben bleibt erhalten. Äpfel wachsen und zählen wie bisher.

Vor dem Kampf läuft ein **3-s-Intro**: Abdunklung, Warnsymbol, **FINAL BOSS / CHAOS-HYDRA**, nacheinander erscheinende Köpfe und materialisierender Körper. Die Schlange steht still, Eingaben werden nicht vorgemerkt und Kollisionen sind inaktiv. **Enter/Leertaste** oder der Button überspringen das Intro. Anschliessend beginnen volle **60 Sekunden**; Introüberschuss wird nicht von der Kampfzeit abgezogen.

**P/Esc** und Fokusverlust pausieren Intro, aktiven Kampf und auch die spätere Auflösung. Rundentimer, Angriffe, Warnzeiten, Kreaturen und Präsentationsanimationen stehen dabei. Neustart beginnt wie bisher bei Runde1, mit neuem Guthaben und vollständig geleerten Bosszuständen.

## Körper, Köpfe und drei Phasen

Der zentrale Körper belegt jetzt **6×6 Zellen** (im Extremmodus **7×6**), jeder der drei unabhängig beweglichen Köpfe weiterhin **2×2**. Das sind **48 beziehungsweise 54 echte Kollisionsfelder**, vollständig innerhalb der bestehenden 24×20 Zellen. Ganze Rasterbewegungen werden vorher markiert. Kern und Kopfdetails werden gleichmässig um **1,5×** vergrössert; ihre sichtbaren Aussenflächen folgen den tatsächlichen Rasterfeldern. Ganze Spawn-Silhouetten werden vor der Platzierung gegen Brett, Schlange und sichere Distanz geprüft. Die transparent gerippten Hälse verbinden die Köpfe mit dem Körper und sind **dekorativ und ungefährlich**. Angriffsmuster und Timings bleiben unverändert.

| Kopf | Erkennungsmerkmal | Angriff |
|---|---|---|
| 1 – Zerstörung | Hörner, aggressive Energie | Kreuz-, Linien- oder kleine zusammenhängende Flächen: zunächst hohl markiert, danach kurz tödlich, anschliessend entfernt. |
| 2 – Projektile | Geschützmaul, Ladesensor | Zielt bei der Warnung auf die aktuelle Kopfposition der Schlange. Vollständige feste Rasterflugbahn sichtbar; einzelne Schüsse beziehungsweise spätere Salven folgen ihr geradlinig ohne Nachführen. |
| 3 – Beschwörung | Runenkrone, Beschwörungslicht | Gelb vorgewarntes Erscheinen kleiner Kreaturen auf freien Feldern, langsame Verfolgung ohne normale Bewegungsvorschau und begrenzte Lebensdauer. Ab Phase2 zusätzlich gelb angekündigte temporäre einzelne Blockfelder. |

Der Projektilkopf hält seine Position während einer angekündigten Salve. So bleiben sichtbarer Emitter und festgelegter Schussursprung zusammen; andere Köpfe können sich unabhängig bewegen. Alle Angriffswarnflächen bleiben gelb. Normale Körper-, Kopf- und Kreaturbewegungen besitzen seit ADJUST-01 keine Ziel-/Kollisionsraster oder Richtungspfeile; Interpolation und Kollisionsflächen sind unverändert. Projektile verschwinden nach der letzten gültigen Flugbahnzelle. Kontakt mit Körper, Köpfen oder aktiven Angriffen verwendet die bestehende Todesanimation und Game-Over-Logik.

| Restzeit | Phase | Koordination und Steigerung |
|---|---|---|
| 60–40 s | 1 – Erwachen | Köpfe wechseln sich ab; höchstens eine grössere Kopfgruppe, einzelne Kugel/Kreatur und lange Warnzeiten. |
| 40–20 s | 2 – Chaos | Bis zwei Köpfe gleichzeitig, grössere Flächen, Zweiersalven, mehrere Kreaturen und Blockfelder; etwas schnellere Bewegung. |
| 20–0 s | 3 – Totales Chaos | Bis drei Köpfe gleichzeitig, kürzere Intervalle/Warnungen, Dreiersalven, mehr Beschwörungsdruck und stärkere Energieanimationen. |

Das HUD zeigt **FINAL BOSS**, **CHAOS-HYDRA**, verbleibende Zeit, Phase, Rundenäpfel und Guthaben. **ÜBERLEBEN** leert sich von voll bei60s bis leer bei0s; der Boss hat keine Lebenspunkte und kann nicht beschädigt werden. Jeder Phasenwechsel erhält einen kurzen Lichtakzent.

## Gemeinsame Sicherheitsprüfung

Ein zentraler Koordinator verwaltet die drei Kopfgruppen statt unabhängiger unbeschränkter Angriffstimer. Er berücksichtigt bereits angekündigte/aktive Angriffe, vollständige zukünftige Projektilbahnen, aktuelle/nächste Körper- und Kopfpositionen sowie Kreaturenpositionen und deren angekündigte Ziele. Gleichzeitige Gruppen, Projektile, Kreaturen und Gefahrenfelder besitzen feste Obergrenzen. Neue Angriffe dürfen Nahrung, belegte Spawnfelder und reservierte fremde Flächen nicht überdecken.

Die begrenzte Fluchtsuche simuliert die tatsächliche Snake-Länge, vorgemerkte FIFO-Turns, den beweglichen Schwanz und mögliches Wachstum. Sie sucht über mindestens16 Schritte beziehungsweise die längere tatsächliche Warn-/Lebensdauer. Nach maximal1000 Suchzuständen pro Prüfung und insgesamt2000 pro Actoroperation gilt ein nicht nachgewiesener Ausweg als unsicher: Angriff auslassen und später erneut versuchen. Vor Aktivierung und jedem Salvenschuss wird erneut geprüft. Auf entfernten angekündigten Projektilbahnzellen darf die Schlange bei der Warnung noch stehen; am tatsächlichen Schussursprung darf keine Kugel unter einem Segment entstehen.

Das ist eine konservative Prüfung des aktuellen Zustands. Sie beweist keine Fairness für beliebige spätere Spielerentscheidungen, alle denkbaren langen Schlangen oder den gesamten Kampf. Menschliche Prüfung der Schwierigkeit und Fluchtwege bleibt erforderlich; bei engem Brett können Angriffe bewusst ausfallen.

## Sechs Weltformen und Animationen

| Welt | Körper/Köpfe und Angriffe |
|---|---|
| Cyber Neon | Mechanischer Cyberdrache mit Panzerplatten, Reaktor und Neonenergie; Energieflächen, Geschosse und Drohnen. |
| Dschungel | Schuppen-/Pflanzenhydra mit Blattpanzer und Ranken; Dornenflächen und Waldkreaturen. |
| Weltraum | Kosmische Hydra mit Alienköpfen und leuchtendem Kern; Plasma und Anomalien. |
| Retro Pixel | Kantiger Pixel-Endboss mit Arcade-Sensoren und Pixelgeschossen. |
| Vulkan | Lavadämon mit Felsplatten und glühenden Spalten; Feuer-/Lavaangriffe. |
| Unterwasser | Tiefseemonster mit Flossen, Tentakeln und Lichtorganen; Wasserenergie und Tiefseekreaturen. |

Jede Form hat eigene Silhouette und Details; die drei Kopfrollen bleiben erkennbar. Hälse bewegen sich weich, Köpfe haben unabhängige Drehung, Augen und Rollenanimationen. Materialisierung, Idle-Energie, Bewegungsimpulse, Flächenladung, Geschützladung/Schuss, Beschwörung, Phasenlicht und Phase3-Überlastung sind reine pausierbare Präsentation. Feste Effektbudgets und gezeichnete Energieakzente verhindern unbegrenzt wachsende Partikellisten. Es werden keine externen Assets oder neuen Abhängigkeiten verwendet.

## Spielabschluss

Bei **00:00** setzt der vorhandene RoundManager den Durchlauf auf Sieg. Körper, Projektile, Kreaturen und Gefahren werden **sofort logisch entfernt**. Für **1,2 Sekunden** bleibt nur eine harmlose Darstellung: die Köpfe verschwinden nacheinander, der Kern löst sich mit Energiefragmenten auf. Auch diese Sequenz lässt sich pausieren; sie führt weder Eingaben noch Angriffe aus.

Danach erscheint **ROGUELIKE ABGESCHLOSSEN / ALLE 20 RUNDEN ÜBERLEBT!**, mit gesamter Apfelsammlung und verbleibendem Guthaben. **Erneut spielen** startet Runde1; **Hauptmenü** beendet den Durchlauf. Es gibt keinen Nächste-Runde-Button und keine Runde21. Roguelike-Ergebnisse werden weiterhin nicht als klassische Highscores gespeichert.

## Zentrale Werte und Architektur

Alle Hydra-Parameter stehen in `scripts/enemies/hydra_balance.gd`. Wichtige Startwerte:

| Bereich | Phase1 / Phase2 / Phase3 beziehungsweise feste Grenze |
|---|---|
| Intro / Auflösung / Kampf | 3s / 1,2s / 60s |
| Phasenbeginn | 20 / 40 vergangene Sekunden |
| Körper- / Kopfbewegung | 2,8 / 2,2 / 1,7s; Köpfe1,6 / 1,3 / 1,05s |
| Angriffsintervall / Gruppenlimit | 1,5 / 1,05 / 0,65s; maximal1 / 2 / 3 Gruppen |
| Flächenwarnung / aktiv | 1,25 / 1,10 / 0,95s; aktiv1,4 / 1,65 / 1,8s |
| Projektilwarnung / Zellschritt | 1,20 / 1,05 / 0,90s; Schritt0,18 / 0,15 / 0,12s |
| Salve / Projektilobergrenze | 1 / 2 / 3 Schüsse; maximal5 Kugeln |
| Beschwörungswarnung | 1,35 / 1,20 / 1,05s |
| Kreaturen | 5s Lebensdauer, Schritt0,95 / 0,80 / 0,65s, maximal4 |
| Blockfelder | maximal6, aktiv2,2s |
| Angriffsflächen | maximal64 reservierte künftige Angriffszellen,36 aktive Angriffszellen; Körper zählt separat |
| Fluchtsuche | mindestens16 Schritte, maximal1000 Suchzustände pro Prüfung und2000 pro Actoroperation |

Die tatsächliche Rundendauer bleibt im bestehenden `scripts/roguelike/round_schedule.gd` bei60s. `DURATION_SECONDS` im Hydrabalance-Modul beschreibt dieselbe feste HUD-Vorgabe; spätere bewusste Änderungen müssten Dauer und Phasengrenzen konsistent halten.

`chaos_hydra_boss.gd` besitzt Rasterzustände/Koordinator, `enemy_director.gd` die Rundenauswahl. Der Controller nutzt das vorhandene Bossintro/HUD mit Hydra-spezifischen Werten und dem Zustand `final_boss_finish` vor `victory`. `chaos_hydra_art.gd`, der getrennte Hydra-Zweig in `enemy_view.gd` und sechs Katalogeinträge zeichnen die Figur. `snake_menus.gd` zeigt Intro, Überlebensanzeige und finalen Sieg. Die Hydrabearbeitung änderte weder Maschinenwurm-Logik/-Balance noch dessen Art; ein anschliessender eigener Nutzerauftrag repariert dessen Navigation separat unter WORM-01/WORM-02, bei unveränderter Grafik.

## Prüfung und offene menschliche Abnahme

Tatsächlich ausgeführte Tests, Befehle und Leistungsgrenzen werden in [TESTING.md](TESTING.md) nachgewiesen. Für HYDRA-04:

1. Teststart20 in allen sechs Welten und allen Schwierigkeiten spielen. Intro abwarten/überspringen, dort und im Kampf pausieren; volle60s nach Intro prüfen.
2. Jeden Kopf und alle drei Phasen mit echten Eingaben beobachten. Warnungen, feste Schussrichtung, Salven und Fluchtwege besonders mit langer Schlange/engen Situationen beurteilen.
3. Körper-/Kopf-/Projektil-/Flächen-/Kreaturkontakt, Neustart und Guthaben prüfen. Finale Auflösung auch pausieren; nach Sieg nur Replay/Hauptmenü, keine21.
4. Eigene Fenster/Vollbild/F11/DPI/Monitore auf Lesbarkeit und Flüssigkeit prüfen. Maschinenwurm10→11 und Klassisch anschliessend kurz gegenprüfen. Automatische Fixtures sind kein menschlicher Echtzeitdurchlauf oder Exportnachweis.
