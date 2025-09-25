defmodule Mix.Tasks.Montage.Render do
  use Mix.Task

  @shortdoc "Render a video file from a Montage timeline"
  @moduledoc """
  Renders a video file from a Montage timeline.

  Usage:
      mix montage.render OUTPUT_PATH [--retries N] [--simulate transient] [--resume]

  Options:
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
        switches: [retries: :integer, simulate: :string, resume: :boolean],
        aliases: [r: :retries]
      )

    case positional do
      [output_path | _] ->
        timeline = demo_timeline()
        sim_opt = parse_simulate(opts[:simulate])
        resume = opts[:resume] || false
        retries = opts[:retries] || 0

        render_opts = Keyword.merge([], [retries: retries, resume: resume])
        render_opts = if sim_opt, do: Keyword.put(render_opts, :simulate, sim_opt), else: render_opts

        case OfflineRenderer.render(timeline, output_path, render_opts) do
          {:ok, path} -> Mix.shell().info([:green, "Rendered: ", path])
          {:error, reason} -> Mix.raise("Render failed: #{inspect(reason)}")
        end

      _ ->
        Mix.raise("Usage: mix montage.render OUTPUT_PATH [--retries N] [--simulate transient] [--resume]")
    end
  end

  defp parse_simulate(nil), do: nil
  defp parse_simulate("transient"), do: :transient_error
  defp parse_simulate(_), do: nil

  defp demo_timeline do
    %{
      fps: 30,
      tracks: [
        %{type: :video, clips: [%{id: "a", start: 0, duration: 30}]}
      ]
    }
  end
end
