# Montage Quickstart

This quickstart helps you scaffold a project, render a demo file, and try live mode.

## Prerequisites
- Elixir 1.15+

## Create a Project from Template

Run:

```
mix montage.new /tmp/montage_proj --template basic
```

Then inspect the generated project:

```
cd /tmp/montage_proj
ls -la
```

## Render a Demo Video (from the framework repo)

Render a placeholder output (with retry/resume demo):

```
mix montage.render /tmp/out/demo.mp4 --retries 1 --simulate transient --resume
```

Result: `/tmp/out/demo.mp4` will be created.

## Start Live (Dry Run)

Start a dry-run live session using the scalable profile:

```
mix montage.live --profile scalable --output /tmp/live_out --dry-run
```

Or low-latency:

```
mix montage.live --profile low_latency --endpoint rtp://127.0.0.1:5004 --dry-run
```

## Observability Events

You can subscribe to events programmatically:

```elixir
Montage.Observability.subscribe({:metrics, :session})
Montage.Observability.report_metrics(:session, %{ok: true})
```
