defmodule Mix.Tasks.Montage.Render do
  use Mix.Task

  @shortdoc "Render a video (or frames) from a Montage DSL timeline"
  @moduledoc """
  Renders a video (or frames) from a Montage DSL timeline.

  Usage:
      mix montage.render [OUTPUT_PATH] [--dsl PATH] [--backend image_sequence|canvas_craft] [--max-frames N] [--retries N] [--simulate transient] [--resume]

  Defaults:
    OUTPUT_PATH: tmp/output.mp4
    --dsl: timeline.exs
    --backend: image_sequence (if not configured already)

  Options:
    --dsl             Path to a DSL .exs file that evaluates to a DSL AST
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
          dsl: :string,
          backend: :string,
          max_frames: :integer,
          retries: :integer,
          simulate: :string,
          resume: :boolean,
          open: :boolean
        ],
        aliases: [r: :retries]
      )

    output_path = List.first(positional) || "tmp/output.mp4"
    dsl_path = opts[:dsl] || "examples/output/timeline.exs"

    ensure_backend!(opts[:backend])

    unless File.exists?(dsl_path) do
      Mix.raise("DSL file not found: #{dsl_path}")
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

    case OfflineRenderer.render(plan, output_path, render_opts) do
      {:ok, path} ->
        Mix.shell().info([:green, "Rendered: ", path])
        if (opts[:open] || false) and System.find_executable("open"), do: System.cmd("open", [path])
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
