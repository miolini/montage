defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines.

  Minimal implementation:
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Performs a dummy frame loop (no-op) and (to be implemented) renders via a 2D drawing backend
  - Retries according to :retries option (default 0)
  """

  @type timeline :: map()
  @type path :: Path.t()

  @spec render(timeline, path, keyword) :: {:ok, path} | {:error, term}
  def render(plan_or_timeline, output_path, opts \\ []) do
    with :ok <- validate_inputs(plan_or_timeline, output_path) do
      retries = Keyword.get(opts, :retries, 0)
      do_with_retries(retries, fn attempt ->
        maybe_simulate_failure!(opts, attempt)
        ensure_output_dir!(output_path)
        dummy_frame_loop(plan_or_timeline)
        case write_video_artifact(output_path, plan_or_timeline) do
          {:error, reason} -> {:error, reason}
          other -> other
        end
      end)
    end
  end

  defp validate_inputs(%{instructions: _} = _plan, output) when is_binary(output), do: :ok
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

  defp dummy_frame_loop(plan_or_timeline) do
    _fps = plan_or_timeline[:fps] || 30
    :ok
  end

  # Placeholder: 2D backend rendering to be implemented in later tasks.
  # For now, indicate not implemented to keep existing tests driving development.
  defp write_video_artifact(_path, _plan_or_timeline) do
    {:error, :not_implemented}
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
