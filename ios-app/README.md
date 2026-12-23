# Jet-Zeit als iOS-App (iPhone, iPad, Mac mit Apple-Chip)

Dieser Ordner ist die **App-Hülle** für Jet-Zeit. Das Programm selbst bleibt die eine
HTML-Datei (`www/index.html`). Die Hülle zeigt sie als echte App an und ergänzt:

- **Teilen / Sichern:** Sicherung, PDF und Excel öffnen das iOS-Teilen-Fenster
  („In Dateien sichern“, AirDrop, Mail …).
- **Drucken:** öffnet den iOS-Druckdialog (AirPrint oder „Als PDF sichern“).
- **Bildschirm bleibt an**, solange die App offen ist (Stempel-Terminal).

Technik: Capacitor 9 (erzeugt das Xcode-Projekt), eigener Code nur in
`ios/App/App/CapacitorView.swift`. Bundle-ID: `at.fritz.jetzeit2`.

---

## 1. Einmalig: was du brauchst

| Was | Hinweis |
|---|---|
| **Mac mit Apple-Chip** (M1 oder neuer) | Der iMac 2012 reicht nicht: Apple verlangt Xcode 26, das läuft dort nicht. |
| **Xcode** | kostenlos im Mac App Store, ca. 15 GB. Einmal starten, „iOS“ mit installieren lassen. |
| **Node.js LTS** (Version 24) | https://nodejs.org → „LTS“ herunterladen und installieren. |
| **Apple Developer Program** | https://developer.apple.com/programs/enroll – 99 €/Jahr. Am einfachsten über die App „Apple Developer“ am iPhone. Als **Einzelperson** geht es in 1–2 Tagen; als Firma braucht es eine D-U-N-S-Nummer (dauert länger). Ein späterer Wechsel auf Firma ist über den Apple-Support möglich. |
| iPhone/iPad mit der App **TestFlight** | aus dem App Store, zum Testen. |

## 2. Projekt auf den Mac holen (Terminal, 4 Befehle)

Programm **Terminal** öffnen (Spotlight: ⌘ + Leertaste, „Terminal“) und eingeben:

```
git clone https://github.com/josfri24/jet-zeit.git
cd jet-zeit/ios-app
npm install
npx cap sync ios
```

(Falls `git` fragt, ob die „Command Line Developer Tools“ installiert werden sollen: Ja.
Alternativ auf github.com beim Repo „Code → Download ZIP“, entpacken, im Terminal mit
`cd` in den Ordner `ios-app` wechseln und ab `npm install` weitermachen.)

Dann Xcode öffnen mit:

```
npx cap open ios
```

## 3. In Xcode: anmelden und am Simulator testen

1. **Xcode → Settings → Accounts → „+“ → Apple ID**: mit der Apple-ID des Entwicklerkontos anmelden.
2. Links oben auf **App** (blaues Symbol) → Reiter **Signing & Capabilities** →
   „Automatically manage signing“ an, bei **Team** dein Konto wählen.
   Meldet Xcode, dass die Bundle-ID vergeben ist: z. B. `at.fritz.jetzeit2` eintragen.
3. Oben in der Mitte ein Gerät wählen (z. B. „iPad (A16)“ Simulator) → **▶** drücken.
   Jet-Zeit startet im Simulator. Beim ersten Mal lädt Xcode noch Capacitor nach (1–2 Minuten).
4. Optional am echten Gerät: iPhone per Kabel anschließen, am iPhone
   *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten, Gerät in Xcode wählen, ▶.

## 4. App in App Store Connect anlegen (einmalig)

https://appstoreconnect.apple.com → **Apps → „+“ → Neue App**
- Plattform: iOS · Name: z. B. „Jet-Zeit“ (muss im Store eindeutig sein; sonst „Jet-Zeit Stempeluhr“)
- Primäre Sprache: Deutsch · Bundle-ID: die aus Schritt 3 · SKU: `jetzeit01`
- Zugriff: Vollständig

## 5. Testversion hochladen

1. In Xcode oben als Gerät **„Any iOS Device (arm64)“** wählen.
2. Menü **Product → Archive**. Nach dem Bauen öffnet sich der **Organizer**.
3. **Distribute App → App Store Connect → Upload** → immer „Weiter“.
4. Nach 10–30 Minuten erscheint der Build in App Store Connect unter **TestFlight**.
   Die Frage zur Verschlüsselung ist schon beantwortet (keine).

## 6. Tester einladen

- **Intern** (du selbst, bis 100 Personen mit Zugang zu deinem App-Store-Connect-Konto):
  TestFlight → Interne Tests → „+“ → Tester wählen. Sofort verfügbar, keine Prüfung.
- **Extern** (z. B. Kunde mit eigener Apple-ID): TestFlight → Externe Tests → Gruppe anlegen,
  E-Mail-Adresse eintragen, Build hinzufügen. Beim ersten Build prüft Apple kurz (meist ≤ 1 Tag).
  Dafür werden eine kurze Beschreibung, eine Kontakt-E-Mail und ggf. eine Test-PIN verlangt.
- Tester installieren die App **TestFlight** und öffnen den Link aus der Einladung.
  Testversionen laufen 90 Tage.

## 7. Neue Jet-Zeit-Version in die App bringen

Ja, Änderungen gehen jederzeit weiter. Für jede neue Version:

1. Neue `index.html` (z. B. aus `C:\Claude\GitHub-Upload\index.html` bzw. dem Repo) nach
   `ios-app/www/index.html` kopieren. (Wenn sie im Repo liegt: `git pull` und
   `cp ../index.html www/index.html`.)
2. Terminal im Ordner `ios-app`: `npx cap sync ios`
3. Xcode: App → Reiter **General** → **Build** um 1 erhöhen (1 → 2 → 3 …).
   „Version“ (z. B. 1.0) nur bei größeren Ständen ändern.
4. Product → Archive → Distribute → Upload (wie Schritt 5). Tester bekommen das Update in TestFlight.

## Wichtig zu den Daten

Die App hat **eigene Daten**, getrennt von Safari bzw. dem Home-Bildschirm-Symbol.
Beim ersten Start also in der Browser-Version eine Sicherung machen und in der App
„Sicherung wiederherstellen“ wählen.

## Mac-Version

Eine iPad-App läuft auf jedem Mac mit Apple-Chip („Designed for iPad“). In App Store
Connect unter *Preise und Verfügbarkeit → Mac-Verfügbarkeit* kann das ein- oder
ausgeschaltet werden; eigener Aufwand ist dafür nicht nötig.
