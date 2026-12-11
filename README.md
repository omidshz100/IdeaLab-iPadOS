# Idea Lab | آزمایشگاه ایده

A native, offline-first iPad workspace for discovering real problems and validating startup ideas. Inspired by Paul Graham's [How to Get Startup Ideas](https://paulgraham.com/startupideas.html) (November 2012). Not affiliated with Paul Graham or Y Combinator.

## Development preview
- SwiftUI, SwiftData, iPadOS 17+
- Persian-first interface with English language option
- Observations → problems → ideas → evidence and experiments
- No automatic claim that an idea is validated; unknown evidence remains unknown.
- Local storage; no accounts or AI API required.

## Running
Install Xcode 15 or newer and XcodeGen (brew install xcodegen). From the repository directory run `xcodegen generate`, open `IdeaLab.xcodeproj`, select an iPad simulator, and run. For a physical device select your own signing team. The project configuration and source are added in the subsequent implementation commit.

## Scope
Initial MVP: capture observations, organize problems, link ideas, record criterion assessments with evidence, record interviews/experiments, review article-inspired prompts. PencilKit, audio capture, PDF export, cloud sync and AI coaching are future features, not part of this initial implementation.

The assessment framework and weights, if introduced, are product design decisions, not a formula endorsed by Paul Graham. Never treat a numerical score as proof of demand.
