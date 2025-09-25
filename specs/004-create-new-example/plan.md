# Implementation Plan — Financial TV Example (Bloomberg-style)

Input Spec: `/Users/mio/work/montage/specs/004-create-new-example/spec.md`
Branch: `004-create-new-example`
Status: In Progress

## Gate: Clarifications
- No `## Clarifications` section found in the spec.
- Proceeding per explicit user override: implement DSL and example now, then refine.

## Goals
- Introduce a declarative Elixir DSL (metaprogramming) for timelines, scenes, layers, text, shapes, and simple animations 
  that be drawn frame by frame with some 2D graphics library. You need to make full implementation of 
  the DSL and runtime compiler. You need to support sound graphs and audio tracks.
- Ship a new example `examples/tv/` that renders Blumberg like TV for 60s, 1080p, 60fps video with:
  - Opening sting (2s), top headline bar, central infographic sequence, bottom ticker cycling fake financial updates.
- Ensure artifact is a valid MP4 playable by standard players.

## Non-goals (phase 1)
- Realtime live compositing.
- Full keyframe graph editor or complex easing library.
- GPU accel pipelines.

## Technical Context (from user)
- DSL via Elixir macros to describe scene/timeline/effects/animation/etc.
- Output: 1920x1080 @ 60fps for 60s.

## Architecture Overview
- DSL Modules (`Montage.DSL`):
  - Macros: `timeline/2`, `scene/2`, `layer/2`, `text/2`, `rect/2`, `ticker/2`, `animate/2`.
  - Produces an AST (struct graph) with normalized timebase (frames and seconds).
- Compiler (`Montage.DSL.Compiler`):
  - Translates AST → ffmpeg filtergraph + options (size, fps, duration).
  - Supports primitives: background color, rectangles, text lines, scrolling marquee, simple fades/slides.
- Renderer integration:
  - Extend OfflineRenderer to accept either current map or DSL AST/compiled plan and invoke ffmpeg using `-filter_complex` with `color`, `drawbox`, `drawtext`, `overlay` chains.
- Example template:
  - `examples/financial_tv/timeline.exs` authored with the DSL; default headline/ticker items embedded; theming constants.

## Risks & Mitigations
- drawtext font dependencies → Use generic `font='Helvetica'` fallback; allow env `MONTAGE_FONT_FILE` to override.
- Filtergraph complexity → Keep primitives minimal; unit-test compiler fragments.
- Cross-platform ffmpeg flags → Detect ffmpeg in path, fail gracefully with helpful error.

## Deliverables
- DSL modules + compiler
- Extended OfflineRenderer path to render filtergraph plans
- Example folder with timeline and README
- Docs: quickstart updates
- Tests: unit tests for compiler; integration test to render financial_tv

## Milestones
1. DSL AST and macros (timeline/scene/layers, text, rect, ticker)
2. Compiler generating filtergraph for background, headline, ticker, static infographic
3. OfflineRenderer integration path to accept compiled plan
4. Example content and styles
5. Tests and docs

## Work Breakdown (high-level)
- Phase 0 — Research (fonts, filtergraph recipes)
- Phase 1 — Data model & contracts (DSL AST, compiler behavior)
- Phase 2 — Tasks (detailed in tasks.md)

## Progress Tracking
- [ ] Phase 0 research.md created
- [ ] Phase 1 data-model.md, contracts/ created
- [ ] Phase 2 tasks.md generated
- [ ] Quickstart updated
- [ ] Implementation completed
- [ ] Tests passing
- [ ] Docs reviewed