# Manual Smoke Test — Livingstone Museum Kiosk

This is a **manual checklist**, not an automated test. Run before the user commits.

- [ ] Connect an Android tablet (Android 9+) via USB; `flutter devices` shows it
- [ ] `flutter run --release -d <device-id>` — verify the APK installs and launches
- [ ] First-run screen appears; pick **Entomology**
- [ ] Section home loads, **Entomology video plays full-bleed with audio**
- [ ] Top bar fades after 5s; tap anywhere brings it back
- [ ] Tap **Beetles** card → smooth shared-axis forward transition
- [ ] Swipe slides; pagination dots animate
- [ ] Tap back → smooth shared-axis backward transition to section home
- [ ] Tap **Snakes** in the bottom rail → fade-through transition; Snakes video plays
- [ ] Tap **Insects** in the bottom rail → returns to Entomology
- [ ] Long-press logo → PIN pad → enter 4321 → admin form
- [ ] Change idle timeout to 30s, save
- [ ] Return to section home; do nothing for 30s — confirm the app resets to **Entomology** (the configured home) even though we were viewing Snakes last
- [ ] Rotate the tablet 90° mid-video — layout reflows, video continues
- [ ] Plug tablet into computer; verify `/storage/emulated/0/Android/data/zm.org.livingstonemuseum.livingstone_museum/files/content/` is visible and editable via the Files app
