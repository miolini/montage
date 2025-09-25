defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines or compiled DSL plans.

  Features:
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Renders via a simple 2D backend when a compiled plan is provided
    (currently supports :image_sequence backend writing PPM frames)
  - When output_path ends with .mp4 and encoder available, encodes frames to MP4 automatically
  - Retries according to :retries option (default 0)
  - Options: max_frames: limit number of frames rendered/encoded (for smoke tests)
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
        case do_render(output_path, plan_or_timeline, opts) do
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
  defp do_render(output_path, %{instructions: _} = plan, opts) do
    backend = Application.get_env(:montage, :drawing_backend, :none)

    case backend do
      :image_sequence ->
        with {:ok, dir} <- render_image_sequence(output_path, plan, opts) do
          case Path.extname(output_path) do
            ".mp4" -> encode_frames_to_mp4(dir, plan.fps, output_path)
            _ -> {:ok, dir}
          end
        end

      :none -> {:error, :backend_unconfigured}
      other -> {:error, {:unsupported_backend, other}}
    end
  end

  # Legacy, not yet supported
  defp do_render(_output_path, %{tracks: _}, _opts) do
    {:error, :not_implemented}
  end

  # Write PPM image sequence frames to a directory derived from output_path.
  defp render_image_sequence(output_path, %{fps: _fps, size: {w, h}, duration_frames: frames} = plan, opts) do
    frames_cap = Keyword.get(opts, :max_frames, frames)
    frames = max(min(frames, frames_cap), 1)
    dir =
      case Path.extname(output_path) do
        ".mp4" -> output_path <> ".frames"
        _ -> output_path
      end

    File.rm_rf(dir)
    File.mkdir_p!(dir)

    instructions = Map.get(plan, :instructions, [])

    for i <- 0..(frames - 1) do
      filename = Path.join(dir, :io_lib.format("frame_~6..0B.ppm", [i]) |> IO.iodata_to_binary())
      active_rects =
        instructions
        |> Enum.filter(fn ins -> ins[:type] == :rect and i >= (ins[:at] || 0) and i < (ins[:at] || 0) + (ins[:dur] || 0) end)
        |> Enum.map(&normalize_rect(&1, w, h))
        |> Enum.reject(&is_nil/1)

      base_rgb = {0, 0, 0}
      :ok = write_ppm_frame(filename, w, h, base_rgb, active_rects)
    end

    {:ok, dir}
  end

  defp normalize_rect(%{x: x, y: y, w: rw, h: rh, color: color}, w, h) do
    {r, g, b} = parse_color(color)
    x0 = max(0, trunc(x || 0))
    y0 = max(0, trunc(y || 0))
    x1 = min(w, x0 + max(0, trunc(rw || 0)))
    y1 = min(h, y0 + max(0, trunc(rh || 0)))
    if x1 > x0 and y1 > y0, do: %{x0: x0, x1: x1, y0: y0, y1: y1, rgb: {r, g, b}}, else: nil
  end

  defp normalize_rect(_, _w, _h), do: nil

  defp parse_color(<<"#", rest::binary>>) when byte_size(rest) == 6 do
    <<r::binary-size(2), g::binary-size(2), b::binary-size(2)>> = rest
    {String.to_integer(r, 16), String.to_integer(g, 16), String.to_integer(b, 16)}
  end

  defp parse_color("black"), do: {0, 0, 0}
  defp parse_color("white"), do: {255, 255, 255}
  defp parse_color(_), do: {255, 255, 255}

  defp write_ppm_frame(path, width, height, base_rgb, rects) do
    {:ok, io} = File.open(path, [:write, :raw, :binary])
    try do
      header = "P6\n#{width} #{height}\n255\n"
      :ok = IO.binwrite(io, header)

      for y <- 0..(height - 1) do
        segments =
          rects
          |> Enum.filter(fn r -> y >= r.y0 and y < r.y1 end)
          |> Enum.map(fn r -> {r.x0, r.x1, r.rgb} end)
          # keep original draw order (later items overlay earlier ones)

        row = build_row(width, base_rgb, segments)
        :ok = IO.binwrite(io, row)
      end

      :ok
    after
      File.close(io)
    end
  end

  defp build_row(width, {br, bg, bb}, segments) do
    # Start with a single span covering the row, then overlay each segment in order
    spans = [{0, width, {br, bg, bb}}]
    spans = Enum.reduce(segments, spans, &overlay_span/2)

    # Turn spans into binary row
    Enum.reduce(spans, [], fn {x0, x1, {r, g, b}}, acc ->
      segw = max(x1 - x0, 0)
      if segw > 0 do
        [acc, :binary.copy(<<r, g, b>>, segw)]
      else
        acc
      end
    end)
    |> IO.iodata_to_binary()
  end

  defp overlay_span({sx0, sx1, srgb} = seg, spans) do
    # Insert seg over existing spans, splitting overlaps
    {acc, inserted} =
      Enum.reduce(spans, {[], false}, fn {x0, x1, rgb}, {acc, inserted} ->
        cond do
          x1 <= sx0 or x0 >= sx1 ->
            {[{x0, x1, rgb} | acc], inserted}

          true ->
            left = if x0 < sx0, do: [{x0, min(x1, sx0), rgb}], else: []
            right = if x1 > sx1, do: [{max(x0, sx1), x1, rgb}], else: []
            {[right ++ [{sx0, sx1, srgb}] ++ left | acc], true}
        end
      end)

    # If seg did not overlap any, append it
    spans = Enum.reverse(acc)
    if inserted do
      # Merge adjacent spans with same color to keep list small
      merge_adjacent_spans(spans)
    else
      merge_adjacent_spans(insert_span(spans, {sx0, sx1, srgb}))
    end
  end

  defp insert_span(spans, {sx0, sx1, srgb}) do
    # Insert keeping order by x0
    {left, right} = Enum.split_while(spans, fn {x0, _x1, _} -> x0 < sx0 end)
    left ++ [{sx0, sx1, srgb}] ++ right
  end

  defp merge_adjacent_spans([]), do: []
  defp merge_adjacent_spans([s]), do: [s]
  defp merge_adjacent_spans([a, b | rest]) do
    case {a, b} do
      {{x0, x1, rgb}, {x1b, x2, rgb}} when x1 == x1b ->
        merge_adjacent_spans([{x0, x2, rgb} | rest])

      _ ->
        [a | merge_adjacent_spans([b | rest])]
    end
  end

  defp encode_frames_to_mp4(dir, fps, output_path) do
    case System.find_executable("ffmpeg") do
      nil -> {:error, :encoder_not_found}
      ffmpeg ->
        files =
          case File.ls(dir) do
            {:ok, list} -> Enum.filter(list, &String.match?(&1, ~r/^frame_\d{6}\.ppm$/))
            _ -> []
          end

        frame_count = max(length(files), 1)
        pattern = Path.join(dir, "frame_%06d.ppm")

        args = [
          "-y",
          "-f", "image2",
          "-start_number", "0",
          "-framerate", to_string(fps),
          "-i", pattern,
          "-frames:v", Integer.to_string(frame_count),
          "-c:v", "libx264",
          "-pix_fmt", "yuv420p",
          "-movflags", "+faststart",
          output_path
        ]

        {out, status} = System.cmd(ffmpeg, args, stderr_to_stdout: true)
        if status == 0, do: {:ok, output_path}, else: {:error, {:encoder_failed, out}}
    end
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
