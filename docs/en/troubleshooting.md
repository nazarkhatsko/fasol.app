<p align="right"><sub>🌐 <b>English</b> · <a href="../uk/troubleshooting.md">Українська</a></sub></p>

<sub>[← Fasol](../../README.md) · [Guide](guide.md) · [Install](install.md) · **Troubleshooting** · [Development](development.md)</sub>

# 🩺 Troubleshooting

### “Fasol can't hear your piano”

Microphone access was declined. Open **System Settings → Privacy & Security → Microphone** (the button in the app takes you there) and turn Fasol on. Then press **Start Playing** again.

If Fasol isn't in that list, or the switch is on but nothing is heard, reset the permission and start Fasol again:

```bash
tccutil reset Microphone local.fasol.app
```

### The right note is counted as wrong

- **Another octave.** Laptop microphones often hear a piano an octave higher or lower. Turn on **Settings → Accept the right note in any octave**.
- **The piano is out of tune.** Set **Pitch accuracy** to *Gentle*, or set **Tuning (A4)** to your piano's pitch.

### Nothing happens when I play

- Watch **You played**: if it stays on “Play a key on your piano”, the microphone hears nothing — move the Mac closer to the piano or play a little louder.
- Check the input device in **System Settings → Sound → Input**.
- A note needs to sound for about a tenth of a second before it is judged — very short staccato notes may be skipped.

### A repeated note isn't counted

Strike the key again for each repetition. Holding a key counts it once, so the sustain pedal can blur repeated notes together.

### macOS says the app is damaged or from an unidentified developer

Builds from source are signed ad hoc. Right-click Fasol → **Open**, or run:

```bash
xattr -dr com.apple.quarantine ~/Applications/Fasol.app
```
