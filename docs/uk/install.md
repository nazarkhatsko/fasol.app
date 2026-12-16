<p align="right"><sub>🌐 <a href="../en/install.md">English</a> · <b>Українська</b></sub></p>

<sub>[← Fasol](../../README.uk.md) · [Посібник](guide.md) · **Встановлення** · [Якщо щось не так](troubleshooting.md) · [Розробка](development.md)</sub>

# 🚀 Встановлення

**Потрібно:** macOS 15 Sequoia або новіша, Apple silicon чи Intel, і мікрофон (вбудований у Mac підійде).

## Завантаження

1. Завантажте **[Fasol.dmg](https://github.com/nazarkhatsko/fasol.app/releases/latest/download/Fasol.dmg)** з останнього релізу.
2. Відкрийте його й перетягніть **Fasol** у *Програми*.
3. Застосунок не нотаризований, тож першого разу відкрийте його через правий клік → **Відкрити**.

Якщо macOS однаково блокує, виконайте:

```bash
xattr -dr com.apple.quarantine /Applications/Fasol.app
```

Усі версії — на сторінці [Releases](https://github.com/nazarkhatsko/fasol.app/releases).

## Встановлення однією командою

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/fasol.app/main/scripts/remote-install.sh | bash
```

Команда завантажує останній реліз, встановлює його в `~/Applications` і запускає застосунок. Щоб оновитися, просто виконайте її ще раз.

## З коду

Див. [Розробка](development.md).

## Перший запуск

1. Оберіть мелодію в бібліотеці й натисніть **Прослухати**.
2. Натисніть **Почати грати** і дозвольте доступ до мікрофона, коли macOS попросить.
3. Грайте мелодію на піаніно — див. [Посібник](guide.md).

## Видалення

```bash
rm -rf ~/Applications/Fasol.app /Applications/Fasol.app   # застосунок
rm -rf ~/Library/Application\ Support/Fasol               # ваші зірки (за бажанням)
```
