defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines or compiled DSL plans.

  Features:
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Renders via a simple 2D backend when a compiled plan is provided
    (currently supports :image_sequence backend writing PPM frames)
  - Retries according to :retries option (default 0)
  """

  @type plan :: %{instructions: list(), fps: pos_integer(), size: {pos_integer(), pos_integer()}, duration_frames: non_neg_integer()}
  @type timeline :: map()
  @type path :: Path.t()

  @spec render(plan | timeline, path, keyword) :: {:ok, path} | {:error, term}
  def render(plan_or_timeline, output_path, opts \\ []) do
    with :ok <- validate_inputs(plan_or_timeline, output_path) do
      retries = Keyword.get(opts, :retries, 0)
      do_with_retries(retries, fn attempt ->
        maybe_simulate_failure!(opts, attempt)
        ensure_output_dir!(output_path)
        dummy_frame_loop(plan_or_timeline)
        case do_render(output_path, plan_or_timeline) do
          {:ok, out} -> {:ok, out}
          {:error, reason} -> {:error, reason}
        end
      end)
    end
  end

  # Accept either a compiled plan or the legacy timeline map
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

  # Render dispatcher
  defp do_render(output_path, %{instructions: _} = plan) do
    backend = Application.get_env(:montage, :drawing_backend, :none)

    case backend do
      :image_sequence -> render_image_sequence(output_path, plan)
      :none -> {:error, :backend_unconfigured}
      other -> {:error, {:unsupported_backend, other}}
    end
  end

  # Legacy, not yet supported
  defp do_render(_output_path, %{tracks: _}) do
    {:error, :not_implemented}
  end

  # Write PPM image sequence frames to a directory derived from output_path.
  defp render_image_sequence(output_path, %{fps: _fps, size: {w, h}, duration_frames: frames}) do
    frames = max(frames, 1)
    dir =
      case Path.extname(output_path) do
        ".mp4" -> output_path <> ".frames"
        _ -> output_path
      end

    File.rm_rf(dir)
    File.mkdir_p!(dir)

    # Write simple black frames (PPM P6). We ignore instructions for now.
    for i <- 0..(frames - 1) do
      filename = Path.join(dir, :io_lib.format("frame_~6..0B.ppm", [i]) |> IO.iodata_to_binary())
      :ok = write_ppm(filename, w, h, {0, 0, 0})
    end

    {:ok, dir}
  end

  defp write_ppm(path, width, height, {r, g, b}) do
    header = "P6\n#{width} #{height}\n255\n"
    pixel = <<r, g, b>>
    row = :binary.copy(pixel, width)
    data = :binary.copy(row, height)
    File.write(path, [header, data])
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
