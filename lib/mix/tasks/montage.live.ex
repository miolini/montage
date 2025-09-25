defmodule Mix.Tasks.Montage.Live do
  use Mix.Task

  @shortdoc "Start a live broadcast from a Montage project"
  @moduledoc """
  Starts a live broadcast from a Montage project.

  Usage:
      mix montage.live --profile scalable --output ./out [--dry-run]
      mix montage.live --profile low_latency --endpoint rtp://127.0.0.1:5004 [--dry-run]

  Options:
    --profile, -p      Profile to use: scalable | low_latency
    --output, -o       Output path for scalable profile (e.g., HLS/DASH directory)
    --endpoint, -e     Destination endpoint for low_latency profile (e.g., RTP/SRT/WebRTC URL)
    --dry-run, -n      Start a dummy session without actual streaming (for development)
    --help, -h         Show this help
  """

  alias Montage.Live.Broadcaster

  @impl Mix.Task
  def run(args) do
    {opts, _, _} =
      OptionParser.parse(args,
        switches: [profile: :string, output: :string, endpoint: :string, dry_run: :boolean, help: :boolean],
        aliases: [p: :profile, o: :output, e: :endpoint, n: :dry_run, h: :help]
      )

    cond do
      opts[:help] ->
        Mix.shell().info(@moduledoc)

      true ->
        case normalized_profile(opts[:profile]) do
          {:ok, :scalable} ->
            with {:ok, output} <- required(opts[:output], "--output is required for scalable profile"),
                 {:ok, session} <- Broadcaster.start(:scalable, build_opts(opts) ++ [output: output]) do
              print_session(session)
              :ok
            else
              {:error, reason} -> exit_error(reason)
              {:error, msg, :usage} -> exit_usage(msg)
            end

          {:ok, :low_latency} ->
            with {:ok, endpoint} <- required(opts[:endpoint], "--endpoint is required for low_latency profile"),
                 {:ok, session} <- Broadcaster.start(:low_latency, build_opts(opts) ++ [endpoint: endpoint]) do
              print_session(session)
              :ok
            else
              {:error, reason} -> exit_error(reason)
              {:error, msg, :usage} -> exit_usage(msg)
            end

          {:error, msg} ->
            exit_usage(msg)
        end
    end
  end

  defp build_opts(opts) do
    []
    |> maybe_put(:dry_run, opts[:dry_run])
  end

  defp maybe_put(acc, _k, nil), do: acc
  defp maybe_put(acc, k, v), do: Keyword.put(acc, k, v)

  defp required(nil, msg), do: {:error, msg, :usage}
  defp required("", msg), do: {:error, msg, :usage}
  defp required(val, _msg), do: {:ok, val}

  defp normalized_profile("scalable"), do: {:ok, :scalable}
  defp normalized_profile("low_latency"), do: {:ok, :low_latency}
  defp normalized_profile(:scalable), do: {:ok, :scalable}
  defp normalized_profile(:low_latency), do: {:ok, :low_latency}
  defp normalized_profile(nil), do: {:error, "--profile is required"}
  defp normalized_profile(other), do: {:error, "invalid --profile '#{other}', expected: scalable | low_latency"}

  defp print_session(session) do
    Mix.shell().info("Live session started: #{inspect(session)}")
  end

  defp exit_error(reason) do
    Mix.shell().error("montage.live failed: #{inspect(reason)}")
    exit({:shutdown, 1})
  end

  defp exit_usage(msg) do
    Mix.shell().error("Usage error: #{msg}\n\n" <> @moduledoc)
    exit({:shutdown, 64})
  end
end
