# Test rendering script
{dsl_timeline, _} = Code.eval_file("examples/financial_tv/timeline.exs")
plan = Montage.DSL.Compiler.compile(dsl_timeline)
IO.puts("Rendering 120 frames to tmp/financial_tv_test.mp4...")
result = Montage.Render.OfflineRenderer.render(plan, "tmp/financial_tv_test.mp4", max_frames: 120)
IO.inspect(result, label: "Result")

case result do
  {:ok, path} ->
    IO.puts("\nSuccess! Video created at: #{path}")
    # Check video properties
    {output, 0} = System.cmd("ffprobe", [
      "-v", "error",
      "-show_format",
      "-show_streams",
      path
    ])

    # Extract key properties
    codec = Regex.run(~r/codec_name=(\w+)/, output) |> Enum.at(1)
    width = Regex.run(~r/width=(\d+)/, output) |> Enum.at(1)
    height = Regex.run(~r/height=(\d+)/, output) |> Enum.at(1)
    duration = Regex.run(~r/duration=([\d.]+)/, output) |> Enum.at(1)

    IO.puts("\nVideo Properties:")
    IO.puts("  Codec: #{codec}")
    IO.puts("  Resolution: #{width}x#{height}")
    IO.puts("  Duration: #{duration}s")

  {:error, reason} ->
    IO.puts("\nFailed: #{inspect(reason)}")
    System.halt(1)
end
