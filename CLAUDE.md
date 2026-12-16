# Fasol

A macOS app for learning the piano (Swift package, SwiftUI + AppKit). Architecture, build commands
and conventions: [docs/en/development.md](docs/en/development.md).

- Build and test with `make test` and `make build`; check translations with `make strings`.
- Every user-facing string goes through `L10n` in `Sources/UI/Strings.swift`, translated in
  `Resources/uk.lproj/Localizable.strings`.
- Keep the layering: `Core` is Foundation-only and unit-tested; screens never touch windows.
- Update the docs in both `docs/en` and `docs/uk` when behaviour, shortcuts or settings change.

## Commit messages

Follow the rules in [docs/en/development.md → Commit messages](docs/en/development.md#commit-messages). In short:

- Subject: English, imperative, sentence case, no trailing period, no `feat:`/`fix:` prefixes,
  at most 72 characters (aim for 65). Say what changes for the user.
- An optional `Area: ` prefix when the change stays inside one screen or area (`Settings: …`).
- Body after a blank line, wrapped at 72: prose for why (the bug and the fix), or `- ` bullets
  for a larger change, one per module or feature. Tiny changes may have no body.
- End with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` when Claude wrote the change.
