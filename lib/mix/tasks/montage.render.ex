defmodule Mix.Tasks.Montage.Render do
  use Mix.Task

  @shortdoc "Render a video (or frames) from a Montage DSL timeline"
  @moduledoc """
  Renders a video (or frames) from a Montage DSL timeline.

  Usage:
      mix montage.render [OUTPUT_PATH] [--timeline,-t PATH] [--backend image_sequence|canvas_craft] [--max-frames N] [--retries N] [--simulate transient] [--resume]

  Defaults:
    OUTPUT_PATH: tmp/output.mp4
    --timeline: timeline.exs (in current directory)
    --backend: canvas_craft (if not configured already)

  Options:
    --timeline, -t    Path to a DSL .exs file that evaluates to a DSL AST
    --backend         Drawing backend (:image_sequence | :canvas_craft)
    --max-frames      Limit frames rendered/encoded (for smoke tests)
    --retries, -r     Number of retries on transient failure (default 0)
    --simulate        Simulate a failure: "transient"
    --resume          Resume after a simulated failure
  """

  alias Montage.Render.OfflineRenderer

  @impl Mix.Task
  def run(args) do
    Mix.Task.clear()

    {opts, positional, _} =
      OptionParser.parse(args,
        switches: [
          timeline: :string,
          backend: :string,
          max_frames: :integer,
          retries: :integer,
          simulate: :string,
          resume: :boolean,
          open: :boolean
        ],
        aliases: [r: :retries, t: :timeline, o: :open]
      )

    output_path = List.first(positional) || "tmp/output.mp4"
    dsl_path = opts[:dsl] || "timeline.exs"

    ensure_backend!(opts[:backend])

    # Resolve path relative to current working directory
    dsl_path = Path.expand(dsl_path)

    unless File.exists?(dsl_path) do
      Mix.raise("DSL file not found: #{dsl_path}\nCurrent directory: #{File.cwd!()}\nSpecify with --dsl path/to/timeline.exs")
    end

    {dsl_ast, _binding} = Code.eval_file(dsl_path)
    plan = Montage.DSL.Compiler.compile(dsl_ast)

    sim_opt = parse_simulate(opts[:simulate])
    resume = opts[:resume] || false
    retries = opts[:retries] || 0

    max_frames = opts[:max_frames] || 300
    if max_frames < 121 do
      Mix.shell().info([:yellow, "Note: only ", to_string(max_frames), " frames; opening sting covers first 120 frames."])
    end

    render_opts = [retries: retries, resume: resume, max_frames: max_frames]
    render_opts = if sim_opt, do: Keyword.put(render_opts, :simulate, sim_opt), else: render_opts

    start_time = System.monotonic_time(:millisecond)

    case OfflineRenderer.render(plan, output_path, render_opts) do
      {:ok, path} ->
        end_time = System.monotonic_time(:millisecond)
        elapsed_ms = end_time - start_time
        elapsed_s = elapsed_ms / 1000.0

        avg_ms_per_frame = if max_frames > 0, do: elapsed_ms / max_frames, else: 0
        fps_actual = if elapsed_s > 0, do: max_frames / elapsed_s, else: 0
        fps_from_avg = if avg_ms_per_frame > 0, do: 1000.0 / avg_ms_per_frame, else: 0

        # Calculate real-time factor (how fast compared to playback)
        video_fps = plan.fps || 60
        video_duration_s = max_frames / video_fps
        realtime_factor = if video_duration_s > 0, do: video_duration_s / elapsed_s, else: 0

        Mix.shell().info([:green, "✓ Rendered: ", path])
        Mix.shell().info([
          :cyan,
          "\nStatistics:\n",
          "  Frames:           #{max_frames}\n",
          "  Total time:       #{Float.round(elapsed_s, 2)}s\n",
          "  Avg per frame:    #{Float.round(avg_ms_per_frame, 2)}ms (#{Float.round(fps_from_avg, 1)} fps)\n",
          "  Render speed:     #{Float.round(fps_actual, 1)} fps\n",
          "  Real-time factor: #{Float.round(realtime_factor, 2)}x (#{Float.round(video_duration_s, 2)}s video in #{Float.round(elapsed_s, 2)}s)"
        ])

        if (opts[:open] || false) and System.find_executable("open"), do: System.cmd("open", [path])
      {:error, {:epipe, code, logs}} ->
        Mix.shell().error("ffmpeg stderr (epipe):\n" <> to_string(logs))
        Mix.raise("Render failed: {:epipe, #{inspect(code)}}")
      {:error, {:encoder_failed, code, logs}} ->
        Mix.shell().error("ffmpeg stderr (encoder_failed):\n" <> to_string(logs))
        Mix.raise("Render failed: {:encoder_failed, #{inspect(code)}}")
      {:error, reason} -> Mix.raise("Render failed: #{inspect(reason)}")
    end
  end

  defp parse_simulate(nil), do: nil
  defp parse_simulate("transient"), do: :transient_error
  defp parse_simulate(_), do: nil

  defp ensure_backend!(nil) do
    case Application.get_env(:montage, :drawing_backend, :none) do
      :none -> Application.put_env(:montage, :drawing_backend, :canvas_craft)
      _ -> :ok
    end
  end

  defp ensure_backend!(backend) when is_binary(backend) do
    atom =
      case backend do
        "image_sequence" -> :image_sequence
        "canvas_craft" -> :canvas_craft
        other ->
          try do
            String.to_existing_atom(other)
          rescue
            ArgumentError -> :image_sequence
          end
      end

    Application.put_env(:montage, :drawing_backend, atom)
  end
end
