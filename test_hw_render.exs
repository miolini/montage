# Quick test of hardware rendering
{dsl_timeline, _} = Code.eval_file("examples/financial_tv/timeline.exs")
plan = Montage.DSL.Compiler.compile(dsl_timeline)

IO.puts("Testing hardware accelerated render (60 frames)...")
result = Montage.Render.OfflineRenderer.render(plan, "tmp/hw_test.mp4", max_frames: 60)

case result do
  {:ok, path} ->
    IO.puts("\n✓ Success! Video: #{path}")
    {output, 0} = System.cmd("ffprobe", ["-v", "error", "-select_streams", "v:0",
      "-show_entries", "stream=codec_name,pix_fmt,color_range,width,height,duration",
      "-of", "default=noprint_wrappers=1", path])
    IO.puts("\nVideo Properties:")
    IO.puts(output)
  {:error, reason} ->
    IO.puts("\n✗ Failed: #{inspect(reason)}")
    System.halt(1)
end
