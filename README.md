# Idea Lab | آزمایشگاه ایده

A native, offline-first iPad workspace for discovering real problems and validating startup ideas. Inspired by Paul Graham's [How to Get Startup Ideas](https://paulgraham.com/startupideas.html) (November 2012). Not affiliated with Paul Graham or Y Combinator.

## Development preview
- SwiftUI, SwiftData, iPadOS 17+
- Persian-first interface with English language option
- Observations → problems → ideas → evidence and experiments
- No automatic claim that an idea is validated; unknown evidence remains unknown.
- Local storage; no accounts or AI API required.

## Running
Open `IdeaLab.xcodeproj` directly in Xcode 15 or newer. Select an iPad simulator and run. For a physical device select your own signing team. XcodeGen is optional; the native project is checked into the repository.

## Scope
Initial MVP: capture observations, organize problems, link ideas, record criterion assessments with evidence, record interviews/experiments, review article-inspired prompts. PencilKit, PDF export, cloud sync and AI coaching are future features, not part of this initial implementation.

The assessment framework and weights, if introduced, are product design decisions, not a formula endorsed by Paul Graham. Never treat a numerical score as proof of demand.


## Sample data
Use the **Load sample data / افزودن داده نمونه** button in the sidebar. It imports 20 fictional linked entries (3 observations, 3 problems, 3 ideas, 3 interviews, 3 experiments, 2 future notes, 3 journal notes) and 12 assessments for three scenarios. The import uses stable IDs, does not overwrite existing records, and does not run automatically. Reimport restores missing sample entries, not edited entries or deleted assessments for existing ideas. Samples use the current interface language at import time. All data and simulated evidence are fictional; no real market validation is claimed. No schema migration is required.


## In-app help
Every workspace section, entry editor/detail, and idea evaluation screen includes a collapsible bilingual usage guide with its purpose, concrete steps, a fictional example and a caution. The Discovery guide also collects all ten help topics. Guides work offline; only opening the original essay link needs internet. No data migration is needed.


## Multimedia entries
All seven record types accept optional text, multiple audio recordings, photos and videos. Tap Record voice, stop when finished, or select up to ten photos/videos per picker operation (repeat to attach more). Capture photos or videos with the device camera. Voice notes have no app-imposed duration limit; keep the app in the foreground and stop before saving. Camera video capture is capped at one hour per clip. If no title is entered, a title is derived from text or assigned automatically for media-only entries. Open saved attachments to preview photos, play/seek audio, or play videos. Camera and microphone permissions are requested as needed; the system photo picker does not require full-library access. iCloud-only assets may require network access during import. Files are stored in the application support directory under the entry UUID, separate from SwiftData; no schema migration. Cancel discards drafts; existing attachments are retained unless changes are saved. Deleting a record attempts to remove its media. Cleanup errors are logged. No transcription, cloud synchronization or background recording is included. This feature has not been built or device-tested here.
