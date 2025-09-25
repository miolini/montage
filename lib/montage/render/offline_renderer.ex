defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines.

  Minimal implementation:
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Performs a dummy frame loop (no-op) and writes a valid MP4 using ffmpeg (if available)
  - Retries according to :retries option (default 0)
  """

  @type timeline :: map()
  @type path :: Path.t()

  @spec render(timeline, path, keyword) :: {:ok, path} | {:error, term}
  def render(timeline, output_path, opts \\ []) do
    with :ok <- validate_inputs(timeline, output_path) do
      retries = Keyword.get(opts, :retries, 0)
      do_with_retries(retries, fn attempt ->
        maybe_simulate_failure!(opts, attempt)
        ensure_output_dir!(output_path)
        dummy_frame_loop(timeline)
        case write_video_artifact(output_path, timeline) do
          :ok -> {:ok, output_path}
          {:error, reason} -> {:error, reason}
        end
      end)
    end
  end

  defp validate_inputs(%{tracks: tracks}, output) when is_list(tracks) and is_binary(output), do: :ok
  defp validate_inputs(_, _), do: {:error, :invalid_arguments}

  defp maybe_simulate_failure!(opts, attempt) do
    case Keyword.get(opts, :simulate) do
      :transient_error ->
        resume = Keyword.get(opts, :resume, false)
        if attempt == 0 and not resume, do: raise "transient_error"
        :ok
      _ -> :ok
    end
  end

  defp ensure_output_dir!(path) do
    dir = Path.dirname(path)
    File.mkdir_p!(dir)
  end

  defp dummy_frame_loop(timeline) do
    _fps = timeline[:fps] || 30
    :ok
  end

  # Try to produce a valid MP4 via ffmpeg. If ffmpeg is missing, return an error.
  defp write_video_artifact(path, timeline) do
    case System.find_executable("ffmpeg") do
      nil ->
        {:error, :ffmpeg_not_found}

      _ ->
        fps = timeline[:fps] || 30
        duration_s = infer_duration_seconds(timeline, fps)

        args = [
          "-y",
          "-f",
          "lavfi",
          "-i",
          "testsrc=size=320x180:rate=#{fps}",
          "-t",
          to_string(duration_s),
          "-c:v",
          "libx264",
          "-pix_fmt",
          "yuv420p",
          "-movflags",
          "+faststart",
          path
        ]

        {out, status} = System.cmd("ffmpeg", args, stderr_to_stdout: true)
        if status == 0, do: :ok, else: {:error, {:ffmpeg_failed, out}}
    end
  end

  defp infer_duration_seconds(%{tracks: tracks}, fps) do
    ends =
      for %{clips: clips} <- tracks, clip <- List.wrap(clips) do
        (clip[:start] || 0) + max(clip[:duration] || 0, 0)
      end

    frames = Enum.max(ends, fn -> fps end)
    secs = frames / max(fps, 1)
    # keep it small but non-zero
    secs = if secs <= 0, do: 1.0, else: min(secs, 3.0)
    Float.round(secs, 2)
  end

  defp do_with_retries(retries, fun), do: exec_with_attempt(fun, 0, max(retries, 0))

  defp exec_with_attempt(fun, attempt, max_attempts) do
    try do
      fun.(attempt)
    rescue
      e ->
        if attempt < max_attempts do
          exec_with_attempt(fun, attempt + 1, max_attempts)
        else
          {:error, Exception.message(e)}
        end
    end
  end
end
