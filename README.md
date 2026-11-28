<img src="StarBattle/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Star-Battle-App-Icon" width="104">

# Star Battle

Ein deutschsprachiges Logikrätsel für iPhone und iPad. Setze genau zwei Sterne in jede Zeile, jede Spalte und jedes Gebiet. Sterne dürfen sich auch diagonal nicht berühren.

<p>
  <img src="AppStore/screenshots/iphone/01-Spiel.png" alt="Spielbrett mit gesetzten Sternen und Kreuzen" width="245">
  <img src="AppStore/screenshots/iphone/02-Hinweis.png" alt="Ein Hinweis erklärt den nächsten Zug und markiert die passenden Felder" width="245">
</p>

- Vier handverlesene Rätsel in 9 × 9 und 10 × 10 mit jeweils genau einer Lösung
- Hinweise zum aktuellen Spielfeld mit Erklärung, hervorgehobenen Feldern und optionaler Übernahme
- Sterne, Kreuze, Rückgängig und automatisch gespeicherter Spielstand
- Offline spielbar, ohne Konto, Werbung oder Analyse-SDK

## Lokal starten

Öffne `StarBattle.xcodeproj` in Xcode, wähle das Schema **StarBattle** und einen iPhone- oder iPad-Simulator. Starte mit **⌘R** und führe die Modell- und UI-Tests mit **⌘U** aus. Die App unterstützt iOS und iPadOS ab Version 17. Sie verwendet SwiftUI und benötigt keine externen Pakete.

Die Xcode-Projektdatei liegt im Repository. Wenn du die Projekteinstellungen in `project.yml` änderst, aktualisiere sie mit `xcodegen generate`.

## Veröffentlichung

[App-Store-Metadaten und Screenshots](AppStore/README.md) · [Datenschutz](PRIVACY.md) · [Support](SUPPORT.md)
