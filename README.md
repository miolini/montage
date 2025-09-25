# Montage — Programmatic Video Generation and Live Broadcasting

Montage is an Elixir framework for generating videos programmatically and running live broadcasts with extensibility.

- Offline rendering with retries and resume
- Live broadcasting (profiles scaffolded; dry-run for now)
- Extensible via behaviours for automation, ingest, and output profiles

## Quickstart

See `specs/003-this-is-new/quickstart.md` for end-to-end steps.

## CLI

- `mix montage.new /tmp/montage_proj --template basic`
- `mix montage.render /tmp/out/demo.mp4 --retries 1 --simulate transient --resume`
- `mix montage.live --profile scalable --output /tmp/live_out --dry-run`

## Examples

See `examples/` for available templates.
