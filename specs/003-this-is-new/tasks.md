# Tasks: Montage — Programmatic Video Generation and Live Broadcasting

**Input**: Design documents from `/specs/003-this-is-new/`
**Prerequisites**: plan.md (required). Optional: research.md, data-model.md, contracts/ (not present)
**Notes**: always write fully functional code, never write stubs or pseudocode, or 'not implemented'.

## Execution Flow (main)
```
1. Load plan.md from feature directory
   → Extract: project type (library/CLI), structure (single project), testing approach (ExUnit)
2. Load optional design documents (none available)
3. Generate tasks by category (Setup → Tests → Core → Integration → Polish)
4. Apply task rules (tests-first, parallel marking, dependencies)
5. Number tasks sequentially (T001, T002...)
6. Provide dependency graph and parallel examples
7. Return: SUCCESS (tasks ready for execution)
```

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in descriptions (absolute paths)

## Path Conventions (Single project - Elixir Mix)
- Source: `/Users/mio/work/montage/lib/`
- Mix tasks (CLI): `/Users/mio/work/montage/lib/mix/tasks/`
- Tests: `/Users/mio/work/montage/test/`
- Examples/templates: `/Users/mio/work/montage/examples/`

## Phase 3.1: Setup
- [x] T001 Ensure Mix project baseline and CI-ready tooling in `/Users/mio/work/montage/mix.exs` and formatter/credo configs; add aliases for test tasks.
- [x] T002 Create CLI tasks skeletons: `/Users/mio/work/montage/lib/mix/tasks/montage.new.ex`, `/Users/mio/work/montage/lib/mix/tasks/montage.render.ex`, `/Users/mio/work/montage/lib/mix/tasks/montage.live.ex` (no logic yet).
- [x] T003 [P] Establish module namespaces and directories:
  - `/Users/mio/work/montage/lib/montage/timeline/` (models, validation)
  - `/Users/mio/work/montage/lib/montage/render/` (offline renderer)
  - `/Users/mio/work/montage/lib/montage/live/` (broadcaster, profiles)
  - `/Users/mio/work/montage/lib/montage/ext/` (extension contracts)
- [x] T004 [P] Add test directories: `/Users/mio/work/montage/test/integration/`, `/Users/mio/work/montage/test/unit/`, `/Users/mio/work/montage/test/contract/` (even if empty initially).

## Phase 3.2: Tests First (TDD) — MUST FAIL BEFORE 3.3
- [x] T005 [P] Integration test: project init via CLI creates a template project in `/tmp/montage_proj` — `/Users/mio/work/montage/test/integration/montage_new_generates_project_test.exs`.
- [x] T006 [P] Integration test: timeline validation detects invalid durations/overlaps — `/Users/mio/work/montage/test/integration/timeline_validation_test.exs`.
- [x] T007 [P] Integration test: offline render produces a video file at output path — `/Users/mio/work/montage/test/integration/render_produces_file_test.exs`.
- [x] T008 [P] Integration test: automation provider failure surfaces clear error and recovery — `/Users/mio/work/montage/test/integration/ai_provider_fallback_test.exs`.
- [x] T009 [P] Integration test: start live broadcast with scalable profile reports healthy segments — `/Users/mio/work/montage/test/integration/live_broadcast_scalable_profile_test.exs`.
- [x] T010 [P] Integration test: start live broadcast with ultra-low-latency profile reports end-to-end latency — `/Users/mio/work/montage/test/integration/live_broadcast_ll_profile_test.exs`.
- [x] T011 [P] Integration test: ingest extension (e.g., RTMP) exposes source to timeline — `/Users/mio/work/montage/test/integration/ingest_extension_source_test.exs`.
- [x] T012 [P] Integration test: resume render after transient failure (idempotent frame retries) — `/Users/mio/work/montage/test/integration/resume_render_after_failure_test.exs`.
- [x] T013 [P] Integration test: live timeline update applies without interruption (hot-swap vs seamless TBD) — `/Users/mio/work/montage/test/integration/live_update_timeline_test.exs`.
- [x] T014 [P] Integration test: concurrent jobs respect resource/concurrency limits — `/Users/mio/work/montage/test/integration/resource_concurrency_limits_test.exs`.
- [x] T015 Unit test: timeline model deterministic frame evaluation — `/Users/mio/work/montage/test/unit/timeline_evaluation_test.exs`.
- [x] T016 Unit test: extension contracts enforce required callbacks — `/Users/mio/work/montage/test/unit/extension_contracts_test.exs`.

## Phase 3.3: Core Implementation (ONLY after tests are failing)
- [x] T017 Implement template catalog and selection: `/Users/mio/work/montage/lib/montage/project/template_catalog.ex` with listing/describe.
- [x] T018 Implement CLI project generator (no templates yet): `/Users/mio/work/montage/lib/mix/tasks/montage.new.ex` invoking template catalog.
- [x] T019 Implement timeline domain models: `/Users/mio/work/montage/lib/montage/timeline/{timeline.ex,scene.ex,track.ex,transition.ex,overlay.ex}`.
- [x] T020 Implement timeline validator with actionable errors: `/Users/mio/work/montage/lib/montage/timeline/validator.ex`.
- [x] T021 Implement deterministic frame evaluation API: `/Users/mio/work/montage/lib/montage/timeline/evaluator.ex`.
- [x] T022 Implement offline renderer (frame loop, asset IO, retries): `/Users/mio/work/montage/lib/montage/render/offline_renderer.ex`.
- [x] T023 Wire CLI render command: `/Users/mio/work/montage/lib/mix/tasks/montage.render.ex` to offline renderer.
- [x] T024 Define extension contracts (behaviours):
  - `/Users/mio/work/montage/lib/montage/ext/extension.ex`
  - `/Users/mio/work/montage/lib/montage/ext/automation_provider.ex`
  - `/Users/mio/work/montage/lib/montage/lib/montage/ext/ingest_source.ex`
  - `/Users/mio/work/montage/lib/montage/lib/montage/ext/output_profile.ex`
- [x] T025 Implement basic automation provider adapter (stub with error handling): `/Users/mio/work/montage/lib/montage/ext/providers/null_provider.ex`.
- [x] T026 Implement live broadcaster core with pluggable profiles: `/Users/mio/work/montage/lib/montage/live/broadcaster.ex`.
- [x] T027 Provide scalable distribution profile interface (segments, metrics): `/Users/mio/work/montage/lib/montage/live/profiles/scalable_profile.ex`.
- [x] T028 Provide ultra-low-latency profile interface (latency reporting): `/Users/mio/work/montage/lib/montage/live/profiles/low_latency_profile.ex`.
- [x] T029 Wire CLI live command to broadcaster: `/Users/mio/work/montage/lib/mix/tasks/montage.live.ex`.
- [x] T030 Implement observability API (events, progress, metrics): `/Users/mio/work/montage/lib/montage/observability.ex`.

## Phase 3.4: Integration
- [x] T031 Add example templates for project init: `/Users/mio/work/montage/examples/basic/` with minimal timeline and assets.
- [x] T032 Add docs for CLI commands and workflows: `/Users/mio/work/montage/examples/README.md` and `/Users/mio/work/montage/specs/003-this-is-new/quickstart.md` (if created later, keep paths consistent).
- [x] T033 Provide configuration and secret management scaffolding: `/Users/mio/work/montage/lib/montage/config.ex` + env handling.
- [ ] T034 Implement resource scheduler for concurrency limits: `/Users/mio/work/montage/lib/montage/scheduler.ex`.
- [ ] T035 Implement graceful retry/resume strategy for render jobs: `/Users/mio/work/montage/lib/montage/render/retry.ex`.

## Phase 3.5: Polish
- [ ] T036 [P] Unit tests for validator edge cases: `/Users/mio/work/montage/test/unit/timeline_validator_edge_cases_test.exs`.
- [ ] T037 [P] Unit tests for broadcaster state and event flow: `/Users/mio/work/montage/test/unit/broadcaster_state_test.exs`.
- [ ] T038 [P] Performance tests: offline render throughput and live latency budgets — `/Users/mio/work/montage/test/perf/perf_tests.exs`.
- [ ] T039 [P] Update framework docs: `/Users/mio/work/montage/README.md` feature overview and `/Users/mio/work/montage/specs/003-this-is-new/quickstart.md` cross-links.
- [ ] T040 Static analysis and formatting passes; remove duplication; finalize test coverage thresholds in CI.

## Dependencies
- Setup (T001–T004) before Tests (T005–T016)
- Tests (T005–T016) must fail before Core (T017–T030)
- T019 blocks T020–T023
- T022 blocks T023
- T024 blocks T025, T026–T028
- T026 blocks T029
- Core before Integration (T031–T035)
- Everything before Polish (T036–T040)

## Parallel Example
```
# Launch failing integration tests together after setup:
Task: "Integration test project init" (/Users/mio/work/montage/test/integration/montage_new_generates_project_test.exs)
Task: "Integration test timeline validation" (/Users/mio/work/montage/test/integration/timeline_validation_test.exs)
Task: "Integration test offline render" (/Users/mio/work/montage/test/integration/render_produces_file_test.exs)
Task: "Integration test scalable live profile" (/Users/mio/work/montage/test/integration/live_broadcast_scalable_profile_test.exs)
Task: "Integration test ultra-low-latency profile" (/Users/mio/work/montage/test/integration/live_broadcast_ll_profile_test.exs)
Task: "Integration test ingest extension source" (/Users/mio/work/montage/test/integration/ingest_extension_source_test.exs)
```

## Notes
- [P] tasks operate on different files to allow parallelization.
- Verify tests fail before implementing features (TDD).
- Commit after each task; keep diffs small and focused.
- Where clarifications are pending (live update semantics, protocol choices), tests codify expected behavior at a high level without binding to specific providers.

## Validation Checklist
- [ ] All tests come before implementation
- [ ] Parallel tasks are independent files
- [ ] Each task specifies an exact absolute file path
- [ ] No task modifies the same file as another [P] task
- [ ] Coverage includes core flows: project init, validation, render, live, ingest, resilience
