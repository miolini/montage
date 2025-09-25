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
  - Translates AST → 2D drawing instructions/scene graph + options (size, fps, duration).
  - Supports primitives: background color, rectangles, text lines, scrolling marquee, simple fades/slides.
- Renderer integration:
  - Extend OfflineRenderer to accept either current map or DSL AST/compiled plan and render frames via a 2D drawing backend (e.g., Vix/libvips, ExCairo/Cairo, wx/egd). Rasterize frames and write the output artifact (MP4 or image sequence) without relying on ffmpeg filtergraphs.
- Example template:
  - `examples/financial_tv/timeline.exs` authored with the DSL; default headline/ticker items embedded; theming constants.

## Risks & Mitigations
- drawtext font dependencies → Use generic `font='Helvetica'` fallback; allow env `MONTAGE_FONT_FILE` to override.
- 2D backend availability/consistency → Keep primitives minimal; unit-test compiler fragments; document setup steps.
- Cross-platform 2D/text rendering differences → Detect backend in path or app env, fail gracefully with helpful error.

## Deliverables
- DSL modules + compiler
- Extended OfflineRenderer path to render via a 2D drawing backend
- Example folder with timeline and README
- Docs: quickstart updates
- Tests: unit tests for compiler; integration test to render financial_tv

## Milestones
1. DSL AST and macros (timeline/scene/layers, text, rect, ticker)
2. Compiler generating drawing instructions for background, headline, ticker, static infographic
3. OfflineRenderer integration path to render compiled plan via 2D backend
4. Example content and styles
5. Tests and docs

## Work Breakdown (high-level)
- Phase 0 — Research (fonts, 2D backend options/recipes)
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