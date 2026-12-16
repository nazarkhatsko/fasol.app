<p align="right"><sub>🌐 <b>English</b> · <a href="../uk/install.md">Українська</a></sub></p>

<sub>[← Fasol](../../README.md) · [Guide](guide.md) · **Install** · [Troubleshooting](troubleshooting.md) · [Development](development.md)</sub>

# 🚀 Install

**Requires** macOS 15 Sequoia or later, on Apple silicon or Intel, and a microphone (the Mac's built-in one is fine).

## Download

1. Download **[Fasol.dmg](https://github.com/nazarkhatsko/fasol.app/releases/latest/download/Fasol.dmg)** from the latest release.
2. Open it and drag **Fasol** into *Applications*.
3. The app isn't notarized, so open it the first time with right-click → **Open**.

If macOS still blocks it, run:

```bash
xattr -dr com.apple.quarantine /Applications/Fasol.app
```

All versions are on the [Releases](https://github.com/nazarkhatsko/fasol.app/releases) page.

## One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/fasol.app/main/scripts/remote-install.sh | bash
```

This downloads the latest release, installs it into `~/Applications` and launches the app. Run it again any time to update.

## From source

See [Development](development.md).

## First run

1. Pick a melody in the library and press **Listen**.
2. Press **Start Playing** and allow microphone access when macOS asks.
3. Play the melody on your piano — see the [Guide](guide.md).

## Uninstall

```bash
rm -rf ~/Applications/Fasol.app /Applications/Fasol.app   # the app
rm -rf ~/Library/Application\ Support/Fasol               # your stars (optional)
```
