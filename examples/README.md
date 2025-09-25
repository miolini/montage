# Examples

This folder contains example templates you can use with `mix montage.new`.

- `basic/` — minimal project scaffold with a simple `timeline.exs` and placeholder assets.
- `financial_tv/` — a 60s 1080p@60 DSL-driven financial TV composition with headline bar, infographic, and bottom ticker. See `examples/financial_tv/README.md`.

## Quickstart (Local)

1. Create a new project from the basic template:

   mix montage.new /tmp/montage_proj --template basic

2. Change into the new project and explore:

   cd /tmp/montage_proj
   cat README.md

3. Render a demo video (from this framework repo) to verify the renderer path works:

   mix montage.render /tmp/out/demo.mp4 --retries 1 --simulate transient --resume

4. Start a live session in dry-run mode to exercise the CLI:

   mix montage.live --profile scalable --output /tmp/live_out --dry-run

## Adding Your Own Templates

- Create a new folder under `examples/your-template/` with a `README.md` and optional `timeline.exs` and `assets/`.
- The `montage.new` command uses the catalog to validate your template id.
