<p align="right"><sub>🌐 <b>English</b> · <a href="../uk/development.md">Українська</a></sub></p>

<sub>[← Fasol](../../README.md) · [Guide](guide.md) · [Install](install.md) · [Troubleshooting](troubleshooting.md) · **Development**</sub>

# 🛠 Development

## Build from source

You need Xcode or its Command Line Tools: `xcode-select --install`.

```bash
git clone https://github.com/nazarkhatsko/fasol.app.git
cd fasol.app
make install
```

| Command | What it does |
|---|---|
| `make install` | Build, install into `~/Applications` and launch |
| `make build` | Build `build/Fasol.app` |
| `make run` | Build and run from `build/` |
| `make test` | Run the unit tests |
| `make package` | Release ZIP + DMG in `build/dist/` |
| `make strings` | Regenerate the English strings template and check every translation |
| `make uninstall` | Remove the app (your stars are kept; `./scripts/uninstall.sh --purge` removes them too) |
| `make clean` | Delete build caches |

Environment variables: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

The app is signed with the hardened runtime and the `com.apple.security.device.audio-input` entitlement
([`Resources/Fasol.entitlements`](../../Resources/Fasol.entitlements)). Without it macOS silently gives the app no microphone.

## Releases

- **CI:** [`ci.yml`](../../.github/workflows/ci.yml) checks the translations, runs the tests and builds the packages on every push to `main` and every pull request.
- **Release:** [`release.yml`](../../.github/workflows/release.yml) runs when a `v*` tag is pushed or a release is published. It runs the tests, builds a universal app and attaches `Fasol.dmg`, `Fasol-<version>.dmg`, `Fasol-<version>.zip` and `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

The download link and the one-line installer always point to the newest release.

The DMG window (background, icon positions, disk icon) is laid out by [`dmgbuild`](https://github.com/dmgbuild/dmgbuild), which `package.sh` installs into `build/.dmgbuild`. The background is drawn by [`make_dmg_background.swift`](../../scripts/make_dmg_background.swift) and the layout lives in [`dmg_settings.py`](../../scripts/dmg_settings.py). Without `dmgbuild` a plain DMG is made.

## Commit messages

One commit per logical change. The history should read like a changelog.

**Subject line**

- English, imperative mood, sentence case, no trailing period: *Add a flashcard quiz*, not *Added…* or *adds…*.
- No type prefixes (`feat:`, `fix:`, `chore:`).
- At most 72 characters; aim for 65.
- Say what changes for the user rather than how: *Bring windows to the front when opened from the menu bar*.
- When the change stays inside one screen or area, it may start with that area: *Settings: list each interface language once*.

**Body** (optional for small changes) after a blank line, wrapped at 72 characters:

- **Prose** for a fix or a single idea: what was wrong, why, and what happens now.
- **Bullets** (`- `) for a larger change, one per module or feature, `Module: what changed`. Mention docs, strings or screenshots in the last bullet.

**Trailer** — commits written with Claude end with a blank line and:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

Examples:

```
Show the quiz inside the main window

- MainView hosts the library and practice, switched from the title bar
- Drop the separate practice window
- Docs updated
```

```
Settings: list each interface language once

Bundle.localizations returned every language twice (Info.plist plus
.lproj folders), so the App language menu showed duplicates.
```

## Architecture

Fasol is a Swift package split into layers. Each module depends only on the layers above it, so the model knows nothing about AppKit and a screen knows nothing about windows.

```
Core ─────────────┐
  ├── Platform    │
  └── UI          │
        └── Features/Library · Practice · Settings
              └── Fasol (the app)
```

| Module | Path | What's inside |
|---|---|---|
| `Core` | `Sources/Core` | `Pitch` (MIDI number, names, frequency), `Melody` and its compact score parser, `MelodyLibrary`, `PitchDetector` (YIN) and `OnsetDetector`, `PracticeSession` (wait and tempo modes, hits, mistakes, misses) and `Score`, `ProgressStore` (JSON), `Preferences` (every UserDefaults key). Foundation only, covered by unit tests. |
| `Platform` | `Sources/Platform` | `PianoSynth` (AVAudioUnitSampler with the Mac's built-in General MIDI piano), `MelodyPlayer`, `MicrophoneListener` (AVAudioEngine input tap → pitch frames), `InterfaceLanguage`, appearance. |
| `UI` | `Sources/UI` | The design system (`Palette`, paper cards, buttons, stars), `StaffView`, `PianoKeyboard`, `TuningMeter`, every string (`L10n`) and environment values: `appActions`, `playNote`. No app state. |
| `LibraryFeature` | `Sources/Features/Library` | The sidebar: melodies by level, with their stars. |
| `PracticeFeature` | `Sources/Features/Practice` | `PracticeModel` (demo, count-in, microphone, scoring), `PracticeView`, `ResultsCard`. The rules themselves live in `Core.PracticeSession`. |
| `SettingsFeature` | `Sources/Features/Settings` | The Settings form. |
| `Fasol` | `Sources/Fasol` | `AppEnvironment` (composition root), `MainView` (library + practice), `WindowRouter` and window controllers, menus. |

**How the pieces meet**

- **One composition root.** `AppEnvironment.live()` creates the progress store, preferences, synth and microphone once. Nothing else creates them.
- **Dependency injection through the SwiftUI environment.** Observable objects are injected with `.environment(_:)`; screens read them with `@Environment(ProgressStore.self)`.
- **Navigation as actions.** Screens call `appActions` and never touch windows; `WindowRouter` decides what that means.
- **Logic in Core, wiring in models.** `PracticeSession` decides what counts as a hit; `PracticeModel` only connects it to the microphone, the speakers and the clock.

**How listening works.** The microphone input is mixed to mono and cut into 2048-sample windows every 40 ms. `PitchDetector` finds the fundamental with YIN; `OnsetDetector` notices a new key strike from a jump in loudness. `PracticeSession` judges a note only after it has sounded for 3 frames in a row, and judges the same key again only after a new strike, so repeated notes (E E E) count one by one. While the demo or a hint plays, the microphone is ignored so Fasol doesn't grade its own speakers.

## Adding a melody

Add an entry to [`MelodyLibrary.swift`](../../Sources/Core/MelodyLibrary.swift):

```swift
Entry(id: "my-tune", title: "My Tune", composer: "Traditional", level: .easy, tempo: 96,
      score: "C4 D E:0.5 F:0.5 | G:2 r:2")
```

- A note is `C4`, `F#3` or `Bb4` (a flat is written as a flat on the staff).
- `:2` is the length in beats (default 1): `0.25`, `0.5`, `0.75`, `1`, `1.5`, `2`, `3`, `4`.
- `r` is a rest; `|` is ignored (use it for bars).
- A note without an octave keeps the previous one.

Then add the title to `L10n.Melodies` in [`Strings.swift`](../../Sources/UI/Strings.swift) (and the composer, if new), translate it, and run `make test` and `make strings`. The tests parse every score and check it stays within C3–C6.

## Translating Fasol

Every string lives under a stable key in [`Strings.swift`](../../Sources/UI/Strings.swift); the English text is the default. To add an interface language, for example Spanish:

1. Copy `Resources/en.lproj` to `Resources/es.lproj` and translate `Localizable.strings`. Keep `%@` and `%lld` as they are. `notes.solfege` must stay seven space-separated names.
2. Optionally add `InfoPlist.strings` for the microphone prompt (see `Resources/uk.lproj`).
3. Add `es` to `CFBundleLocalizations` in [`Resources/Info.plist`](../../Resources/Info.plist).
4. Run `make strings`. It lists any missing keys or broken placeholders; CI runs the same check.

The new language appears in Settings → *App language* automatically.
