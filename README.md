# D&D 5e DM Assistant

Офлайн-помощник Мастера D&D 5e (редакция 2014). Flutter, Android / iOS / Web.

- План этапов: [docs/ROADMAP.md](docs/ROADMAP.md)
- Проверки: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (запускаются в CI)

Платформенные папки `android/`, `ios/`, `web/` создаются командой
`flutter create --platforms=android,ios,web --project-name dnd_master_assistant .`
на машине с установленным Flutter 3.50.4.
