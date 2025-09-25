# Financial TV Example

This example uses the Montage DSL to describe a 60s, 1080p@60fps financial-news style program with:
- 2s opening sting
- Top headline bar
- Central infographic placeholder
- Bottom scrolling ticker

The DSL source is in:
- `/Users/mio/work/montage/examples/financial_tv/timeline.exs`

## Prerequisites
- Elixir installed
- Optional: set a font file path for better draw-text results
  - `export MONTAGE_FONT_FILE=/path/to/YourFont.ttf`
- Configure a 2D drawing backend (image sequence):
  - In `config/dev.exs` (or `config/test.exs`):
    
    ```elixir
    import Config
    config :montage, :drawing_backend, :image_sequence
    ```

## Quick Run (IEx)
1) Start IEx in the project root:

```bash
iex -S mix
```

2) Evaluate the DSL file, compile to drawing instructions, render to frames:

```elixir
{dsl_timeline, _} = Code.eval_file("examples/financial_tv/timeline.exs")
plan = Montage.DSL.Compiler.compile(dsl_timeline)
{:ok, out} = Montage.Render.OfflineRenderer.render(plan, "tmp/financial_tv", retries: 0)
IO.puts("Frames written to: #{out}")
```

Notes:
- With `:image_sequence` backend, the renderer writes a directory of PPM frames.
- If you pass an `.mp4` path, the current backend will still write frames to a sibling directory `<output>.frames`.

## Validate Output
- Ensure the output directory exists and contains `frame_000000.ppm`, etc.:

```bash
ls -1 tmp/financial_tv | head
```

- You can convert the frames to a video using `ffmpeg` (optional):

```bash
ffmpeg -framerate 60 -i tmp/financial_tv/frame_%06d.ppm -c:v libx264 -pix_fmt yuv420p tmp/financial_tv.mp4
```

## Customization
- Edit `timeline.exs` to change headline/subhead, colors, ticker items, and simple shapes.
- Set `MONTAGE_FONT_FILE` to a TTF for consistent text rendering across platforms.
