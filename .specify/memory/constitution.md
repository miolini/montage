<!--
Sync Impact Report
- Version change: 1.0.0 → 1.1.0
- Modified principles: II (explicit OTP/limits), IV (Mix tasks + CLI contracts), V (compat + native extensions), new VI–VII
- Added sections: "Composition Model: Timelines, Clips, and Transitions", "Project Scaffolding and CLI Tasks", "Extension and Integration Model", "Live and Interactive Streaming"
- Removed sections: None
- Templates requiring updates:
  ✅ Aligned (no changes needed): .specify/templates/plan-template.md
  ✅ Aligned (no changes needed): .specify/templates/spec-template.md
  ✅ Aligned (no changes needed): .specify/templates/tasks-template.md
  ✅ Aligned (no changes needed): .specify/templates/agent-file-template.md
  ➕ New: .specify/templates/project-template/ (Mix scaffolding)
- Follow-up TODOs:
  • Set RATIFICATION_DATE (original adoption date)
  • Decide default storage location for golden-frame fixtures
  • Confirm baseline performance targets and supported platform matrix (batch + live)
  • Stabilize public plugin API and extension safety guidelines
  • Define streaming protocol support tiers and validation suite
  • Document AI integration policy and artifact pinning for determinism
-->

# Montage Constitution

## Core Principles

### I. Functional, Deterministic Frame Rendering (NON-NEGOTIABLE)
All rendering primitives MUST be pure functions of inputs and time and produce bitwise-stable outputs across supported platforms.
- Inputs: composition params, frame index and/or time t (seconds), random seed.
- No I/O, global mutable state, or process messaging inside render functions.
- Identical inputs → identical pixels/samples. Randomness MUST use an explicit seed passed through the pipeline.
Rationale: Purity enables reproducibility, safe parallelism, caching, and predictable reviews.

### II. Concurrency, Backpressure, and Fault Tolerance by Design
Rendering uses supervised processes and respects system limits.
- Workers run under OTP supervision; failures are isolated and restartable.
- Pipelines MUST implement backpressure; no unbounded mailboxes/buffers.
- Cooperative cancellation and timeouts are required for long jobs.
- Chunked rendering (frame/segment) MUST support resume-on-retry.
Rationale: Long-running renders demand resilience and bounded resource usage.

### III. Tests-First with Golden Frames and Property-Based Testing
TDD is mandatory for all new effects, nodes, codecs, and streamers.
- Golden-frame/audio tests define expected outputs for fixed inputs + seed.
- Property tests validate invariants: pixel ranges, duration↔frame-count, monotonic timestamps, determinism.
- Golden artifacts MUST store checksum and metadata (fps, resolution, seed, color space) to prevent false positives.
Rationale: Visual correctness is best safeguarded by example outputs and invariants.

### IV. CLI-First, Declarative JSON Contracts (Mix tasks are ergonomic wrappers)
The CLI is the source of truth for public contracts; Mix tasks and SDKs are thin wrappers.
- Input via args/stdin JSON; progress/events on stdout as JSON lines; errors on stderr. Human and machine modes.
- JSON Schemas MUST be versioned and validated in tests.
- Exit codes and error taxonomy MUST be documented and stable.
Rationale: A single headless interface enables automation and portability.

### V. Observability and Compatibility Discipline
- Emit Telemetry events for job start/stop, frame/segment completed, warnings, errors.
- Structured logs with correlation ids; optional OpenTelemetry tracing.
- Public APIs and wire formats follow Semantic Versioning. Deprecations include migration notes and grace periods.
- Native extensions (NIFs/Ports) MUST isolate faults and avoid scheduler blocking; guard with timeouts and crash resilience.
Rationale: Insight + stable contracts enable reliable integrations and upgrades.

### VI. OTP-Native Real-Time and Streaming
Montage embraces the BEAM for soft real-time and massive concurrency.
- Live pipelines MUST support adaptive bitrate ladders and segmenting (HLS/DASH) and ultra-low-latency modes (e.g., LL-HLS/CMAF, DASH-LL, RTP/SRT/WebRTC) via extensions.
- Ingest/capture and egress/packaging stages run under supervision trees with bounded queues and measured latency budgets.
- Hot code upgrades and rolling restarts SHOULD avoid stream interruption when feasible.
Rationale: Elixir/Erlang’s strengths are foundational for reliable live media.

### VII. Extensibility and Safe Integrations
Extensions add codecs, effects, AI-backed generators, ingest/egress protocols, and event bridges.
- Plugin API is versioned; capability discovery via metadata.
- Effect and generator plugins MUST remain pure in render functions; external calls (e.g., AI APIs) occur in precompute stages that materialize deterministic artifacts pinned by content hash.
- Untrusted/native code is isolated (Ports/Workers); resource limits and timeouts are mandatory.
Rationale: Open ecosystem without compromising determinism or safety.

## Composition Model: Timelines, Clips, and Transitions
- Timeline is the canonical model: tracks → clips → layers/effects; transitions are pure functions over overlapping intervals.
- Time Units: canonical time is seconds (float); frame index is integer derived from fps. Expose both but compute from one authoritative source per render.
- Parameterization: compositions accept JSON-defined params; seeds flow end-to-end for reproducibility.
- Audio: sample-accurate mixing aligned to timeline; channel layouts and sample formats are explicit in metadata.

## Project Scaffolding and CLI Tasks

- Mix Integration:
  - mix montage.new my_project — scaffolds a project from templates.
  - mix montage.gen.effect NAME — scaffolds a pure effect with tests and docs.
  - mix montage.gen.plugin NAME — scaffolds an extension (ingest/egress/effect).
- CLI Tasks (wrappable by Mix aliases):
  - montage render — batch render to files from a composition JSON.
  - montage live — run a supervised live pipeline (ingest → graph → packager).
  - montage validate — validate JSON schemas, timelines, and assets.
  - montage cache — manage content-addressed caches and fixtures.
  - montage doctor — environment checks and performance probe.
- Templates MUST include examples, schemas, Telemetry hooks, and Constitution Check sections.

## Rendering Constraints and Performance Standards

- Defaults: fps=30, resolution=1920x1080, color space=sRGB, 8-bit unless configured. All defaults explicit in outputs and metadata.
- Determinism: PRNG MUST be explicit and reproducible; platform-dependent floating-point behavior that changes pixels is not allowed in core paths.
- Caching: Content-addressed cache keys include algorithm version, params, seed, and input hashes. Cache invalidates on SemVer MAJOR or relevant MINOR.
- Resource Limits: No unbounded data structures. Concurrency is configurable; avoid loading entire sources when streaming suffices.
- File I/O: Write to temp files and atomically move. Support checkpoint/resume for partial renders.
- Performance Budgets:
  - Batch: sustain 30 fps for synthetic scenes on an 8‑core developer machine unless documented otherwise.
  - Live: define target end-to-end latency per mode (e.g., LL-HLS ≤3s glass-to-glass; WebRTC/RTP sub-second), startup time, rebuffer rate, and max concurrency per node. Document deviations and rationale.

## Extension and Integration Model

- Categories: effects, generators, codecs, ingest (RTMP/SRT/NDI/WebRTC), egress (HLS/DASH/RTMP/WebRTC), event bridges (Kafka/NATS/MQTT), AI precompute.
- Contracts: JSON capability descriptors; versioned message schemas; opt-in features guarded behind SemVer and feature flags.
- Determinism with External Services:
  - Precompute artifacts (e.g., prompts → images/scripts) outside render functions.
  - Pin versions/models; store artifact hashes in composition metadata.
  - Replays MUST reproduce identical frames given the same inputs and artifacts.

## Live and Interactive Streaming

- ABR Packaging: HLS/DASH segmenters produce aligned ladders; CMAF recommended.
- Ultra Low Latency: support RTP/SRT/WebRTC through extensions with jitter buffers and clock sync.
- Ingest: pluggable sources with backpressure and flow control; media clock is authoritative and exposed to graph nodes.
- Scaling: horizontal scaling via partitioned supervision trees; shard by stream key/session; stateless packagers when feasible.
- Observability: per-stream Telemetry (bitrate, fps, latency, drops), alerts on SLA breaches, optional tracing of critical paths.

## Development Workflow and Quality Gates

- Constitution Check (must pass in plans/PRs):
  1) Render functions are pure and deterministic.
  2) Determinism verified by tests (golden + seed) and invariants.
  3) CLI JSON contracts and schemas provided and validated.
  4) Telemetry events present for critical lifecycle points.
  5) Supervision/backpressure design documented for new pipelines.
  6) SemVer impact analyzed with deprecation/migration notes.
  7) Performance budget and benchmark scenario specified (batch and/or live).
  8) Extensions isolate faults, define capability metadata, and enforce resource limits.
  9) External service usage (e.g., AI) pins artifacts and documents replay strategy.
- Reviews: Two maintainer approvals required for public API or schema changes.
- CI: mix test, formatting, Credo, Dialyzer, property tests, golden checks, JSON schema validation, example render smoke tests, live pipeline soak tests where applicable.
- Docs: Update quickstart, templates, and examples when adding user-facing capabilities.

## Governance

- This Constitution supersedes other guidelines where conflicts exist.
- Amendments occur via PR with: redline summary, version bump rationale, and migration/compatibility notes. Major redefinitions require an RFC.
- Versioning Policy: Semantic Versioning for this document.
  • MAJOR: Removes/redefines principles or governance.
  • MINOR: Adds new principle/section or materially expands guidance.
  • PATCH: Clarifications and non-semantic wording fixes.
- Compliance: All PRs must include a Constitution Check section in plans. CI enforces gates via tests and linters where feasible.
- Review Cadence: Quarterly review to align with project evolution.

**Version**: 1.1.0 | **Ratified**: TODO(RATIFICATION_DATE) | **Last Amended**: 2025-09-24