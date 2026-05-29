# The Livingstone Museum — Tablet Kiosk App

**Date:** 2026-05-16
**Status:** Draft for review
**Platform:** Flutter (Android tablets, API 28+)

## 1. Purpose

A touchscreen kiosk application installed on Android tablets placed throughout The Livingstone Museum in Zambia. Each tablet sits in a specific gallery (e.g., Entomology, Plant Diversity) and offers visitors an interactive experience covering both that gallery in depth and the rest of the museum at a glance. When not in use, each tablet plays its section's video on loop as ambient signage, with controls always visible to invite interaction.

## 2. Scope (v1)

- 5 sections, one per gallery: **David Livingstone, Entomology, Ethnography, Plant Diversity, Snakes Gallery**
- Two-level navigation: Section → Sub-topic → swipeable story slides
- Auto-rotating layout (landscape + portrait), both must look intentional
- Fully offline — no backend, no network dependency
- English only at launch (architecture supports i18n later)
- No analytics in v1

Explicitly out of scope: multilingual content, remote content sync, visitor accounts, search, ticketing, or wayfinding maps.

## 3. Key Design Decisions

| Decision | Choice | Rationale |
|---|---|---|
| Tablet identity | Location-aware (per-section) | Tablet defaults to *its* gallery's content; visitors can still browse all sections |
| Section content shape | Hybrid (topic hub + story slides) | Clear menu for short attention spans; real depth without walls of text |
| Content pipeline | Pptx/docx extraction script + manual cleanup | Fast start, image extraction is the big win, text cleanup is unavoidable either way |
| Orientation | Auto-rotate, adaptive layout | Tablets may be mounted in either orientation |
| Audio | Sound on by default, low volume | Galleries are physically separated; ambient audio adds atmosphere |
| Idle timeout | 120 seconds, hard reset to section home | Next visitor sees a clean default state |
| Languages | English only v1 | Lower scope; structure (`content.<lang>.json`) leaves the door open |
| Sub-topic depth | Capped at 2 levels (section → sub-topic) | Fewer dead-ends, easier for tourists passing through |
| First-launch setup | PIN-protected admin screen | One APK, no per-section build pipeline |
| Content updates | Drop-in folder on tablet storage | No IT infrastructure required; USB sideload |
| Analytics | None | Out of scope for v1 |

## 4. Architecture

### 4.1 Tech stack

- **Flutter** stable channel, single APK, target Android 9+ (API 28)
- **State management:** Riverpod (2.x) — small surface area, testable, idiomatic
- **Navigation:** `go_router` — declarative, restores state cleanly on idle reset
- **Video:** `video_player` (official) for full-bleed looping playback
- **Motion:** `animations` package for Material 3 shared-axis + fade-through transitions
- **Storage:** `path_provider` to locate the external content directory
- **PPTX/DOCX extraction (build-time only):** Python with `python-pptx`, `python-docx`, `Pillow`

### 4.2 Component layout (logical, not directory)

```
┌────────────────────────────────────────────────────────────┐
│ App                                                         │
│ ┌──────────────────┐  ┌────────────────────────────────┐   │
│ │  Theme           │  │  Router (go_router)            │   │
│ │  · tokens        │  │  · /section/:sectionId         │   │
│ │  · per-section   │  │  · /section/:sectionId/:topic  │   │
│ └──────────────────┘  │  · /admin                      │   │
│                       │  · /first-run                  │   │
│                       └────────────────────────────────┘   │
│ ┌────────────────────────────────────────────────────────┐ │
│ │  Providers (Riverpod)                                  │ │
│ │  · tabletConfigProvider   — current section ID, PIN    │ │
│ │  · contentProvider        — parsed sections.json tree  │ │
│ │  · idleTimerController    — global 120s timer          │ │
│ │  · videoControllerCache   — keeps one VideoPlayer warm │ │
│ └────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────────────────────────────────┐ │
│ │  ContentRepository                                     │ │
│ │  · resolves app-external content dir + bundled fallback│ │
│ │  · falls back to bundled assets/content/ on first run  │ │
│ │  · validates JSON shape, surfaces friendly errors      │ │
│ └────────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────┘
```

Each unit has one job:

- **ContentRepository** — knows where content lives, validates it, hands typed models to the UI. Nothing else.
- **IdleTimerController** — receives touch events from a root `Listener`, resets timer, dispatches `goHome` after 120s. UI doesn't manage its own idleness.
- **VideoControllerCache** — keeps the current section's `VideoPlayerController` alive across navigation so returning to the section home doesn't re-buffer.
- **TabletConfig** — persists the section ID and admin PIN via `shared_preferences`.

### 4.3 Data flow

Two distinct concepts to keep clear:

- **Tablet's home section** — set once at first-run (or in admin), persisted in `SharedPreferences`. Determines what idle reset returns to. Doesn't change as visitors browse.
- **Currently viewed section** — derived from the route (`/section/:sectionId`). A visitor can navigate from the Entomology tablet's home into the Plant Diversity section via the bottom rail; the URL becomes `/section/plant_diversity`. The tablet's home section remains `entomology`.

Flow:

1. App launches → `TabletConfig` loads home section ID from `SharedPreferences`. If unset, route to `/first-run`.
2. `ContentRepository.load()` resolves the content path (external folder → bundled fallback), parses `sections.json` and each section's `section.json`. Models are cached in memory.
3. Router resolves initial route to `/section/<homeSectionId>`. Section home renders, video starts, idle timer starts.
4. Any touch resets the idle timer:
   - Tap a sub-topic card → `/section/<sectionId>/<topicId>` with shared-axis forward transition.
   - Tap a different section in the bottom rail → `/section/<otherSectionId>` with fade-through transition. The tablet's home section is unchanged.
   - Long-press the logo + PIN → `/admin`.
5. After 120s of no touch, idle controller clears the nav stack and re-routes to `/section/<homeSectionId>`. Video resumes from frame 0.

## 5. Content model

### 5.1 Folder layout

```
content/
  sections.json                       # ordered list of all 5 sections
  david_livingstone/
    section.json                      # title, intro, video path, accent color
    video.mp4
    poster.jpg                        # shown before video first-frame loads
    sub_explorer_years/
      topic.json                      # title, intro paragraph
      slides.json                     # ordered list of slide entries
      images/01.jpg, 02.jpg, ...
    sub_missionary_work/
      ...
  entomology/
    section.json
    video.mp4
    poster.jpg
    sub_beetles/
      ...
  ethnography/
  plant_diversity/
  snakes_gallery/
```

### 5.2 JSON shapes

`sections.json` (top level — defines order and basic metadata):
```json
{
  "version": 1,
  "sections": [
    {"id": "david_livingstone", "title": "David Livingstone", "shortTitle": "Livingstone"},
    {"id": "entomology",        "title": "Entomology",        "shortTitle": "Insects"},
    {"id": "ethnography",       "title": "Ethnography",       "shortTitle": "Peoples"},
    {"id": "plant_diversity",   "title": "Plant Diversity",   "shortTitle": "Botany"},
    {"id": "snakes_gallery",    "title": "Snakes Gallery",    "shortTitle": "Snakes"}
  ]
}
```

`<section>/section.json`:
```json
{
  "id": "entomology",
  "title": "Entomology",
  "intro": "The insects of southern Africa, their roles in ecosystems, and the JICA-supported research collection.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#C8581F",
  "subTopics": ["sub_beetles", "sub_butterflies", "sub_dragonflies"]
}
```

`<section>/<subtopic>/topic.json`:
```json
{
  "id": "sub_beetles",
  "title": "Beetles",
  "intro": "Order Coleoptera — the largest order of insects, with over 5,000 species recorded in Zambia."
}
```

`<section>/<subtopic>/slides.json` (the story):
```json
{
  "slides": [
    {"image": "images/01.jpg", "title": "The Jewel Beetle",      "body": "Family Buprestidae..."},
    {"image": "images/02.jpg", "title": "Dung Beetles",          "body": "Scarabaeidae..."},
    {"image": "images/03.jpg", "title": "Collecting in the Field", "body": "Museum researchers..."}
  ]
}
```

### 5.3 First-run seeding

On launch, `ContentRepository`:
1. Resolves the content root: `getExternalStorageDirectory()` from `path_provider`, then `/content/` underneath. On Android this maps to `/storage/emulated/0/Android/data/<package>/files/content/` — the app's package-scoped external storage, USB-accessible via the tablet's Files app, **no runtime permissions required** on Android 10+ (unlike a shared `/sdcard/...` folder which would need `MANAGE_EXTERNAL_STORAGE`).
2. Checks for `<content-root>/sections.json`.
3. If missing or unreadable, copies the entire `assets/content/` bundle from the APK into that folder, then proceeds.
4. If present, uses the external folder as the source of truth.

This means: a fresh tablet works out of the box; museum staff updating content can drop replacement files into the folder over USB without rebuilding the APK.

### 5.4 Content extraction script (build-time only)

`scripts/extract_content.py` runs once during initial content authoring. For each pptx/docx in the source folder, it produces a rough draft of the JSON + image bundle. Output is committed to `assets/content/` after manual cleanup. **The script is not part of the app runtime.**

Inputs: `/path/to/source/*.pptx` + `*.docx` + the videos folder.
Outputs: a populated `assets/content/` tree mirroring the structure above.

Heuristics:
- Slide title → topic or slide title
- Embedded images → `images/NN.jpg`
- Slide notes / body bullets → `body` text (will read poorly until hand-cleaned)
- One pptx maps to one section; each major slide cluster maps to a sub-topic (the script can't fully decide — output a flat draft and let the human regroup)

## 6. Screens

### 6.1 Section Home (`/section/:sectionId`) — the idle and default state

When the URL's `sectionId` matches the tablet's home section, this is the idle state. When it matches a different section (visitor browsed there via the bottom rail), it behaves identically but isn't where idle reset returns to.

Full-bleed looping video plays continuously. Over the video:

- **Top bar (auto-fading after 5s of no touch, returning on touch):** museum logo (left), section title (center), no other controls. Logo is also the admin trigger (long-press).
- **Center-bottom card stack:** Section intro paragraph (~2 sentences) + a horizontal row of large tappable **sub-topic cards** (image thumbnail + title). 3–6 cards typical; scrolls horizontally if more.
- **Thin bottom rail:** horizontal strip of the other 4 sections as smaller cards — tapping switches sections (but does NOT change which section this tablet "belongs to"; that's admin-only).

The video keeps playing under everything. Touch anywhere wakes the auto-fading top bar.

### 6.2 Sub-topic Story (`/section/:sectionId/:topicId`)

A horizontally swipeable PageView of story slides:

- Each slide: hero image (top half / left half depending on orientation), title, body paragraph. Typography breathes — generous padding, no walls of text.
- Pagination dots at the bottom indicate position.
- Back affordance (top-left) returns to section home with shared-axis backward transition.
- Reaching the last slide reveals a "Back to [Section]" button.

Swipe and tap both work; arrow buttons also appear on the left/right edges for those who don't realize they can swipe.

### 6.3 Admin (`/admin`)

Hidden — reached by long-pressing the museum logo for 3 seconds, then entering a PIN (default `4321`, configurable here).

Fields:
- **This tablet represents:** dropdown of the 5 sections
- **Idle timeout (seconds):** numeric, defaults to 120
- **Admin PIN:** change PIN
- **App version / content version:** read-only
- **Reset content from bundled defaults:** danger-styled button that wipes the external folder and re-seeds from APK assets

Saves to `SharedPreferences`. Closing returns to section home.

### 6.4 First-run setup

Shown once, when no section ID is stored. Single screen: museum logo, "Welcome — which gallery is this tablet in?" and the 5 section choices as large cards. Tap to set. Routes to `/` immediately after.

## 7. Idle / lifecycle behavior

- Root widget is wrapped in a `Listener` that calls `idleTimerController.reset()` on every `PointerDownEvent`.
- The timer fires `onIdle` after the configured duration (default 120s).
- `onIdle` clears the navigation stack and re-routes to `/section/<homeSectionId>`, restarts the video at frame 0.
- The timer is paused only when the current route already matches `/section/<homeSectionId>` (no need to idle-reset while already home); video keeps playing.
- App pause/resume (visitor presses home button — shouldn't happen on a locked kiosk but just in case): on resume, force idle reset.

## 8. Visual design

### 8.1 Theme tokens

Derived from the museum logo (rock-art palette):

| Token | Value | Use |
|---|---|---|
| `--primary` | `#A8312D` (brick red) | Section titles, primary actions |
| `--secondary` | `#E8842B` (amber) | Sub-topic card highlights, pagination active |
| `--on-primary` | `#FAF4E8` (parchment) | Text on red |
| `--surface` | `#FAF4E8` (parchment) | Card backgrounds, body surfaces |
| `--surface-dim` | `#EAE0CC` | Subtle dividers, secondary surfaces |
| `--on-surface` | `#2A2522` (warm charcoal) | Body text |
| `--on-surface-muted` | `#6B5F55` | Captions, less important text |

### 8.2 Per-section accents

Each section overrides `--secondary` with a contextual accent so the section feels distinct:

- David Livingstone: `#8C5A2B` (warm bronze)
- Entomology: `#C8581F` (warm rust)
- Ethnography: `#A8312D` (brick — the primary)
- Plant Diversity: `#5A7A2F` (olive-leaf green)
- Snakes Gallery: `#7A4A24` (earthy umber)

The primary brick red stays constant across all sections — that's the brand. Only the secondary accent shifts.

### 8.3 Typography

- **Display / section titles:** a warm serif (Fraunces or Source Serif Pro) — heritage, gravitas
- **UI / body:** a clean sans (Inter or DM Sans) — modern, readable at distance
- Body text is generous: minimum 18sp for paragraphs, 22sp for sub-topic card titles, 32sp+ for section titles. Touch-friendly distances throughout (minimum 64px touch target).

### 8.4 Motion language

- Forward navigation (home → sub-topic): Material 3 **shared axis X**, 300ms, `easeOutCubic`
- Backward: same, reversed
- Sibling switches (changing sections from bottom rail): **fade through**, 300ms
- Slide swipes within a sub-topic: native `PageView` physics, slight elastic decay
- Top-bar auto-fade: 200ms ease
- No bouncy / playful springs. No parallax overload. This is a heritage museum — motion should feel considered, not flashy.

### 8.5 Layout adaptivity

Every screen has a landscape and portrait layout, not a stretched landscape. Heuristic:

- **Landscape:** content sits in two columns where appropriate — image left, text right on story slides; sub-topic cards in a single horizontal row.
- **Portrait:** content stacks — image top, text bottom; sub-topic cards may wrap to two rows.

Resolved via `MediaQuery.of(context).orientation` checks in a few key widgets, not a global media query everywhere.

## 9. Error handling and edge cases

Only handled where it can actually happen:

- **External content folder missing/unreadable on a write-protected device:** fall back to read-only mode using the bundled assets. Show a small unobtrusive banner in admin only.
- **Malformed JSON in a content file:** log the path + error; show a friendly placeholder card ("Content unavailable") rather than crashing. Other sections continue to work.
- **Missing video file for a section:** section home falls back to the poster image as a static background. Other sections unaffected.
- **Tablet without a configured section ID:** route to first-run setup screen (covered above).

Things not handled (because they can't realistically happen):
- Network errors (no network code exists)
- Auth failures (no auth)
- Concurrent writes to the content folder (USB updates happen with the app closed)

## 10. Testing strategy

- **Unit tests** for `ContentRepository` parsing logic (good JSON, malformed JSON, missing files, fallback to bundled assets)
- **Unit tests** for `IdleTimerController` (reset, fire after duration, pause on home)
- **Widget tests** for each screen's landscape + portrait layout rendering with a fake `Section`
- **Integration test** for the critical flow: tap sub-topic → swipe through slides → back to section home → wait 120s → confirm reset to default state
- **Manual smoke test** on a physical Android tablet before each release — autoplay, audio, orientation flip mid-video, admin flow, content folder swap

## 11. Open questions

These don't block starting work, but should be resolved before content authoring is complete:

- **Sub-topic ordering** — alphabetical, chronological, or curator-defined? (Recommendation: curator-defined via `subTopics` array order in `section.json`.)
- **Number of sub-topics per section** — drives card grid sizing. The pptx extraction will reveal this.
- **Default admin PIN** — `4321` as a placeholder; museum staff should set their own on first deploy.
- **Locked kiosk mode** — Android's "Lock Task Mode" / pinned app should be configured at OS level, not in the app. Note for the deployment runbook, not the app spec.
