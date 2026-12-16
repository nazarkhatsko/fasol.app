<p align="right"><sub>🌐 <b>English</b> · <a href="../uk/guide.md">Українська</a></sub></p>

<sub>[← Fasol](../../README.md) · **Guide** · [Install](install.md) · [Troubleshooting](troubleshooting.md) · [Development](development.md)</sub>

# 📖 Guide

## The window

- **Library** (left) — the melodies, grouped as *First Steps*, *Easy Pieces* and *A Little Harder*, with the stars you have earned on each. Click a melody, or use ↑ / ↓ after clicking the list.
- **Staff** — the melody in notes, with each note's name underneath. The note to play is highlighted in rose. Scroll the notes with the trackpad, with ⇧ + mouse wheel, or by dragging them; when the next note changes, the staff glides back to it.
- **Next note** — the note to play, large. 🔈 plays it for you.
- **You played** — what the microphone hears, and a meter that shows whether it is a little low or high.
- **Keyboard** — the next note is marked with a rose dot; the key you play turns green when it's right and terracotta when it isn't. Click any key to hear it.

## Practising

1. Pick a melody and press **Listen** (⌘L) to hear it.
2. Press **Start Playing** (space). The first time, macOS asks for microphone access — allow it.
3. Play the melody on your piano. Fasol checks every note.

Two modes, switched at the top right:

| Mode | How it works |
|---|---|
| **Wait for me** | The music waits for each right note, however long it takes. Wrong notes are counted, but you can always try again. |
| **Keep tempo** | Four clicks count you in, then the melody moves at its tempo. A note may come half a beat early; a note not played in time is missed. |

**Speed** (50 %–125 %) slows down or speeds up both the demo and *Keep tempo*.

To play the same note several times in a row (Mi Mi Mi), strike the key again each time — a held key counts once.

## Stars

| | Accuracy |
|---|---|
| ★★★ | 95 % and above |
| ★★ | 80 % and above |
| ★ | 50 % and above |

A note right on the first try counts fully; a note found after a wrong one counts half; a missed note counts nothing. The library keeps your best result for each melody.

## Shortcuts

| Keys | Action |
|---|---|
| <kbd>Space</kbd> | Start / stop playing |
| <kbd>⌘</kbd> <kbd>L</kbd> | Listen to the melody |
| <kbd>⌘</kbd> <kbd>R</kbd> | Start over |
| <kbd>⌘</kbd> <kbd>N</kbd> | Play the next note for me |
| <kbd>⌘</kbd> <kbd>0</kbd> | Show the library |
| <kbd>⌘</kbd> <kbd>,</kbd> | Settings |

## Settings

| Setting | What it does |
|---|---|
| **Note names** | *Do Re Mi* (in the app's language) or *C D E*. |
| **Mode**, **Speed** | The same as on the practice screen. |
| **Show note names on the keyboard** | Labels on every key, or only on the C keys. |
| **Pitch accuracy** | *Gentle* accepts anything closer to the right key than to its neighbours (±50 cents) — best for home pianos. *Normal* is ±35 cents, *Strict* ±20. |
| **Accept the right note in any octave** | On by default: laptop microphones often hear a piano an octave off. |
| **Tuning (A4)** | 440 Hz by default; change it if your piano is tuned differently (415–466 Hz). |
| **Appearance**, **App language** | Light, dark or automatic; English or Ukrainian. |
| **Reset Stars…** | Clears the stars of every melody. |

Your stars are saved in `~/Library/Application Support/Fasol/progress.json`.
