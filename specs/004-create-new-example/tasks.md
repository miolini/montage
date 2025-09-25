```markdown
# Tasks: Financial TV Example — DSL + Compiler + Example

Input: Design documents from `/Users/mio/work/montage/specs/004-create-new-example/`
Prerequisites: plan.md (required). Optional docs not present: research.md, data-model.md, contracts/, quickstart.md
Notes: always write fully functional code; prefer TDD (tests must fail before impl).

## Execution Flow (main)
```
1. Load plan.md (tech stack: Elixir macros DSL, ffmpeg filtergraph; deliverables listed)
2. No optional docs found (contracts/, data-model.md, research.md, quickstart.md absent)
3. Generate tasks by category (Setup → Tests → Core → Integration → Polish)
4. Apply rules: tests-first, [P] only for independent files, sequential when same file
5. Number tasks T001…; include deps and parallel guidance
6. Output tasks.md at feature dir
```

## Format: [ID] [P?] Description
- [P]: Can run in parallel (different files, no dependencies)
- Include exact absolute file paths

## Path Conventions (Elixir Mix project)
- Source: `/Users/mio/work/montage/lib/`
- Mix tasks: `/Users/mio/work/montage/lib/mix/tasks/`
- Tests: `/Users/mio/work/montage/test/`
- Examples: `/Users/mio/work/montage/examples/`

## Phase 3.1: Setup
- [x] T001 Create DSL and example directories (no logic yet):
  - `/Users/mio/work/montage/lib/montage/dsl/`
  - `/Users/mio/work/montage/examples/financial_tv/`

## Phase 3.2: Tests First (MUST FAIL before 3.3)
- [ ] T002 [P] Unit test for DSL AST normalization and timebase handling (frames/sec):
  - `/Users/mio/work/montage/test/unit/dsl_ast_normalization_test.exs`
- [ ] T003 [P] Unit test for compiler: background + rect + text → expected `-filter_complex` string fragments:
  - `/Users/mio/work/montage/test/unit/dsl_compiler_filtergraph_primitives_test.exs`
- [ ] T004 [P] Unit test for compiler ticker/marquee animation (scrolling + loop):
  - `/Users/mio/work/montage/test/unit/dsl_compiler_ticker_test.exs`
- [ ] T005 [P] Integration test: render Financial TV example (60s, 1920x1080@60fps) → valid MP4 at tmp path; skip if ffmpeg not found:
  - `/Users/mio/work/montage/test/integration/financial_tv_example_renders_test.exs`

## Phase 3.3: Core Implementation (ONLY after tests are failing)
- [ ] T006 [P] Implement AST structs and types for timeline/scene/layer/text/rect/ticker/animate:
  - `/Users/mio/work/montage/lib/montage/dsl/ast.ex` (module `Montage.DSL.AST` with nested structs)
- [ ] T007 Implement DSL macros `Montage.DSL` providing: `timeline/2`, `scene/2`, `layer/2`, `text/2`, `rect/2`, `ticker/2`, `animate/2`:
  - `/Users/mio/work/montage/lib/montage/dsl.ex`
- [ ] T008 Implement compiler translating AST → ffmpeg filtergraph (color, drawbox, drawtext, overlay; simple fades/slides; ticker marquee):
  - `/Users/mio/work/montage/lib/montage/dsl/compiler.ex`
- [ ] T009 Extend OfflineRenderer to accept compiled DSL plans alongside existing timelines; invoke ffmpeg with `-filter_complex` when given a filtergraph plan; add helpful error on missing ffmpeg:
  - `/Users/mio/work/montage/lib/montage/render/offline_renderer.ex`
- [ ] T010 Author the Financial TV DSL example (opening sting, headline bar, infographic, bottom ticker; default Helvetica or `MONTAGE_FONT_FILE`):
  - `/Users/mio/work/montage/examples/financial_tv/timeline.exs`

## Phase 3.4: Integration
- [ ] T011 [P] Font configuration: compiler should use env `MONTAGE_FONT_FILE` if set, else fallback `Helvetica` and document warning:
  - `/Users/mio/work/montage/lib/montage/dsl/compiler.ex`
- [ ] T012 Add example README with run instructions (mix task and output validation):
  - `/Users/mio/work/montage/examples/financial_tv/README.md`
- [ ] T013 Update examples index to list new example:
  - `/Users/mio/work/montage/examples/README.md`

## Phase 3.5: Polish
- [ ] T014 [P] Unit tests for compiler error cases (unsupported node, missing font, invalid durations):
  - `/Users/mio/work/montage/test/unit/dsl_compiler_errors_test.exs`
- [ ] T015 [P] Performance test: compile time and render command assembly under threshold:
  - `/Users/mio/work/montage/test/perf/dsl_compiler_perf_test.exs`
- [ ] T016 [P] Docs update: project README feature overview and quickstart note linking Financial TV example:
  - `/Users/mio/work/montage/README.md`

## Dependencies
- Setup before Tests: T001 → T002–T005
- Tests before Core: T002–T005 → T006–T010
- AST before DSL macros and compiler: T006 → T007 → T008
- Compiler before renderer integration: T008 → T009
- Compiler before font config tweak: T008 → T011
- Core before Integration docs: T006–T010 → T012–T013
- Everything before Polish: all above → T014–T016
- [P] tasks only when different files and no dependency chain

## Parallel Execution Example
```
# Launch unit + integration test authoring in parallel (after T001):
Task: "Unit test AST normalization" (/Users/mio/work/montage/test/unit/dsl_ast_normalization_test.exs)
Task: "Unit test compiler primitives" (/Users/mio/work/montage/test/unit/dsl_compiler_filtergraph_primitives_test.exs)
Task: "Unit test compiler ticker" (/Users/mio/work/montage/test/unit/dsl_compiler_ticker_test.exs)
Task: "Integration test financial_tv renders" (/Users/mio/work/montage/test/integration/financial_tv_example_renders_test.exs)

# After tests fail, implement AST and DSL macros concurrently:
Task: "Implement AST structs" (/Users/mio/work/montage/lib/montage/dsl/ast.ex)
Task: "Implement DSL macros" (/Users/mio/work/montage/lib/montage/dsl.ex)

# Implement example and docs in parallel once compiler & renderer done:
Task: "Author example timeline" (/Users/mio/work/montage/examples/financial_tv/timeline.exs)
Task: "Write example README" (/Users/mio/work/montage/examples/financial_tv/README.md)
Task: "Update examples index" (/Users/mio/work/montage/examples/README.md)
```

## Validation Checklist
- [ ] Tests precede implementation and initially fail
- [ ] Parallel tasks do not modify the same file
- [ ] Each task specifies absolute path
- [ ] Compiler supports: color, drawbox, drawtext, overlay, simple fades/slides, ticker marquee
- [ ] MP4 output playable by standard players; skip integration if ffmpeg missing
```