<p align="right"><sub>🌐 <a href="../en/development.md">English</a> · <b>Українська</b></sub></p>

<sub>[← Fasol](../../README.uk.md) · [Посібник](guide.md) · [Встановлення](install.md) · [Якщо щось не так](troubleshooting.md) · **Розробка**</sub>

# 🛠 Розробка

## Збірка з коду

Потрібен Xcode або його Command Line Tools: `xcode-select --install`.

```bash
git clone https://github.com/nazarkhatsko/fasol.app.git
cd fasol.app
make install
```

| Команда | Що робить |
|---|---|
| `make install` | Зібрати, встановити в `~/Applications` і запустити |
| `make build` | Зібрати `build/Fasol.app` |
| `make run` | Зібрати й запустити з `build/` |
| `make test` | Запустити юніт-тести |
| `make package` | Релізні ZIP + DMG у `build/dist/` |
| `make strings` | Перегенерувати англійський шаблон рядків і перевірити всі переклади |
| `make uninstall` | Видалити застосунок (зірки зберігаються; `./scripts/uninstall.sh --purge` видаляє і їх) |
| `make clean` | Видалити кеші збірки |

Змінні середовища: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

Застосунок підписується з hardened runtime і правом `com.apple.security.device.audio-input`
([`Resources/Fasol.entitlements`](../../Resources/Fasol.entitlements)). Без нього macOS мовчки не дає застосунку мікрофон.

## Релізи

- **CI:** [`ci.yml`](../../.github/workflows/ci.yml) перевіряє переклади, запускає тести й збирає пакети для кожного пушу в `main` і кожного pull request.
- **Release:** [`release.yml`](../../.github/workflows/release.yml) запускається, коли пушиться тег `v*` або публікується реліз. Запускає тести, збирає універсальний застосунок і додає до релізу `Fasol.dmg`, `Fasol-<версія>.dmg`, `Fasol-<версія>.zip` та `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

Посилання на завантаження й однорядковий інсталятор завжди ведуть на найновіший реліз.

Вікно DMG (фон, розташування іконок, іконку диска) налаштовує [`dmgbuild`](https://github.com/dmgbuild/dmgbuild), який `package.sh` встановлює в `build/.dmgbuild`. Фон малює [`make_dmg_background.swift`](../../scripts/make_dmg_background.swift), а розкладка — у [`dmg_settings.py`](../../scripts/dmg_settings.py). Без `dmgbuild` збирається звичайний DMG.

## Повідомлення комітів

Один коміт — одна логічна зміна. Історія має читатися як список змін.

**Заголовок**

- Англійською, наказовим способом, з великої літери, без крапки в кінці: *Add a flashcard quiz*, а не *Added…* чи *adds…*.
- Без префіксів типу (`feat:`, `fix:`, `chore:`).
- Не довше 72 символів; краще до 65.
- Пишіть, що змінюється для користувача, а не як: *Bring windows to the front when opened from the menu bar*.
- Якщо зміна стосується одного екрана чи частини, можна почати з неї: *Settings: list each interface language once*.

**Тіло** (для дрібних змін необов’язкове) — після порожнього рядка, з переносом на 72 символах:

- **Текст** для виправлення чи однієї ідеї: що було не так, чому і що тепер.
- **Пункти** (`- `) для більшої зміни, по одному на модуль чи функцію, `Module: what changed`. Документацію, рядки чи скриншоти згадайте в останньому пункті.

**Підпис** — коміти, написані з Claude, закінчуються порожнім рядком і:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

Приклади:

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

## Архітектура

Fasol — Swift-пакет, поділений на шари. Кожен модуль залежить лише від шарів вище, тож модель нічого не знає про AppKit, а екран — про вікна.

```
Core ─────────────┐
  ├── Platform    │
  └── UI          │
        └── Features/Library · Practice · Settings
              └── Fasol (застосунок)
```

| Модуль | Шлях | Що всередині |
|---|---|---|
| `Core` | `Sources/Core` | `Pitch` (MIDI-номер, назви, частота), `Melody` і розбір компактного запису нот, `MelodyLibrary`, `PitchDetector` (YIN) та `OnsetDetector`, `PracticeSession` (режими «чекати» й «у темпі», влучання, помилки, пропуски) і `Score`, `ProgressStore` (JSON), `Preferences` (усі ключі UserDefaults). Лише Foundation, покрито юніт-тестами. |
| `Platform` | `Sources/Platform` | `PianoSynth` (AVAudioUnitSampler із вбудованим General MIDI піаніно Mac), `MelodyPlayer`, `MicrophoneListener` (відвід вхідного звуку AVAudioEngine → кадри висоти), `InterfaceLanguage`, вигляд. |
| `UI` | `Sources/UI` | Дизайн-система (`Palette`, паперові картки, кнопки, зірки), `StaffView`, `PianoKeyboard`, `TuningMeter`, усі рядки (`L10n`) і значення середовища: `appActions`, `playNote`. Без стану застосунку. |
| `LibraryFeature` | `Sources/Features/Library` | Бічна панель: мелодії за рівнями, з їхніми зірками. |
| `PracticeFeature` | `Sources/Features/Practice` | `PracticeModel` (демо, відлік, мікрофон, оцінювання), `PracticeView`, `ResultsCard`. Самі правила живуть у `Core.PracticeSession`. |
| `SettingsFeature` | `Sources/Features/Settings` | Форма налаштувань. |
| `Fasol` | `Sources/Fasol` | `AppEnvironment` (корінь композиції), `MainView` (бібліотека + практика), `WindowRouter` і контролери вікон, меню. |

**Як частини з’єднуються**

- **Один корінь композиції.** `AppEnvironment.live()` один раз створює сховище прогресу, налаштування, синтезатор і мікрофон. Більше їх ніхто не створює.
- **Залежності через середовище SwiftUI.** Observable-об’єкти передаються через `.environment(_:)`; екрани читають їх через `@Environment(ProgressStore.self)`.
- **Навігація як дії.** Екрани викликають `appActions` і ніколи не торкаються вікон; що це означає, вирішує `WindowRouter`.
- **Логіка в Core, з’єднання в моделях.** `PracticeSession` вирішує, що вважається влучанням; `PracticeModel` лише під’єднує її до мікрофона, динаміків і годинника.

**Як працює слухання.** Звук із мікрофона зводиться в моно й ріжеться на вікна по 2048 семплів кожні 40 мс. `PitchDetector` знаходить основний тон алгоритмом YIN; `OnsetDetector` помічає нове натискання клавіші за стрибком гучності. `PracticeSession` оцінює ноту лише після того, як вона прозвучала 3 кадри поспіль, і оцінює ту саму клавішу знову лише після нового натискання, тож повторні ноти (Мі Мі Мі) рахуються окремо. Поки грає демо чи підказка, мікрофон ігнорується, щоб Fasol не оцінював власні динаміки.

## Як додати мелодію

Додайте запис у [`MelodyLibrary.swift`](../../Sources/Core/MelodyLibrary.swift):

```swift
Entry(id: "my-tune", title: "My Tune", composer: "Traditional", level: .easy, tempo: 96,
      score: "C4 D E:0.5 F:0.5 | G:2 r:2")
```

- Нота — `C4`, `F#3` чи `Bb4` (бемоль і на нотному стані пишеться бемолем).
- `:2` — тривалість у долях (за замовчуванням 1): `0.25`, `0.5`, `0.75`, `1`, `1.5`, `2`, `3`, `4`.
- `r` — пауза; `|` ігнорується (зручно для тактів).
- Нота без октави бере октаву попередньої.

Потім додайте назву в `L10n.Melodies` у [`Strings.swift`](../../Sources/UI/Strings.swift) (і композитора, якщо він новий), перекладіть її та запустіть `make test` і `make strings`. Тести розбирають кожну мелодію й перевіряють, що вона не виходить за межі C3–C6.

## Переклад Fasol

Кожен рядок має стабільний ключ у [`Strings.swift`](../../Sources/UI/Strings.swift); англійський текст — значення за замовчуванням. Щоб додати мову інтерфейсу, наприклад іспанську:

1. Скопіюйте `Resources/en.lproj` у `Resources/es.lproj` і перекладіть `Localizable.strings`. Залишайте `%@` і `%lld` як є. `notes.solfege` — це сім назв через пробіл.
2. За бажання додайте `InfoPlist.strings` для запиту доступу до мікрофона (див. `Resources/uk.lproj`).
3. Додайте `es` у `CFBundleLocalizations` у [`Resources/Info.plist`](../../Resources/Info.plist).
4. Запустіть `make strings`. Він покаже пропущені ключі чи зламані підстановки; CI робить ту саму перевірку.

Нова мова автоматично з’явиться в Налаштуваннях → *Мова застосунку*.
