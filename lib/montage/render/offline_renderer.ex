defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines or compiled DSL plans.

  Features:
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Renders via a simple 2D backend when a compiled plan is provided
    (currently supports :image_sequence backend writing PPM frames)
  - Live mode: continuous frame rendering to an image-sequence directory until interrupted or for N seconds
  - When output_path ends with .mp4 and encoder available, encodes frames to MP4 automatically
  - Retries according to :retries option (default 0)
  - Options: max_frames: limit number of frames rendered/encoded (for smoke tests)
           :live true | false
           :seconds float() (live duration, optional)
  """

  import Bitwise

  @font_w 5
  @font_h 7
  @font_spacing 1

  # Minimal 5x7 glyphs (defined early for use below)
  defp glyph_bmp(?A), do: [0b01110,0b10001,0b10001,0b11111,0b10001,0b10001,0b10001]
  defp glyph_bmp(?B), do: [0b11110,0b10001,0b11110,0b10001,0b10001,0b10001,0b11110]
  defp glyph_bmp(?C), do: [0b01110,0b10001,0b10000,0b10000,0b10000,0b10001,0b01110]
  defp glyph_bmp(?D), do: [0b11100,0b10010,0b10001,0b10001,0b10001,0b10010,0b11100]
  defp glyph_bmp(?E), do: [0b11111,0b10000,0b11110,0b10000,0b10000,0b10000,0b11111]
  defp glyph_bmp(?F), do: [0b11111,0b10000,0b11110,0b10000,0b10000,0b10000,0b10000]
  defp glyph_bmp(?G), do: [0b01110,0b10001,0b10000,0b10111,0b10001,0b10001,0b01111]
  defp glyph_bmp(?H), do: [0b10001,0b10001,0b11111,0b10001,0b10001,0b10001,0b10001]
  defp glyph_bmp(?I), do: [0b01110,0b00100,0b00100,0b00100,0b00100,0b00100,0b01110]
  defp glyph_bmp(?J), do: [0b00001,0b00001,0b00001,0b00001,0b10001,0b10001,0b01110]
  defp glyph_bmp(?K), do: [0b10001,0b10010,0b10100,0b11000,0b10100,0b10010,0b10001]
  defp glyph_bmp(?L), do: [0b10000,0b10000,0b10000,0b10000,0b10000,0b10000,0b11111]
  defp glyph_bmp(?M), do: [0b10001,0b11011,0b10101,0b10001,0b10001,0b10001,0b10001]
  defp glyph_bmp(?N), do: [0b10001,0b11001,0b10101,0b10011,0b10001,0b10001,0b10001]
  defp glyph_bmp(?O), do: [0b01110,0b10001,0b10001,0b10001,0b10001,0b10001,0b01110]
  defp glyph_bmp(?P), do: [0b11110,0b10001,0b10001,0b11110,0b10000,0b10000,0b10000]
  defp glyph_bmp(?Q), do: [0b01110,0b10001,0b10001,0b10001,0b10101,0b10010,0b01101]
  defp glyph_bmp(?R), do: [0b11110,0b10001,0b10001,0b11110,0b10100,0b10010,0b10001]
  defp glyph_bmp(?S), do: [0b01111,0b10000,0b10000,0b01110,0b00001,0b00001,0b11110]
  defp glyph_bmp(?T), do: [0b11111,0b00100,0b00100,0b00100,0b00100,0b00100,0b00100]
  defp glyph_bmp(?U), do: [0b10001,0b10001,0b10001,0b10001,0b10001,0b10001,0b01110]
  defp glyph_bmp(?V), do: [0b10001,0b10001,0b10001,0b10001,0b10001,0b01010,0b00100]
  defp glyph_bmp(?W), do: [0b10001,0b10001,0b10001,0b10101,0b10101,0b10101,0b01010]
  defp glyph_bmp(?X), do: [0b10001,0b01010,0b00100,0b00100,0b01010,0b10001,0b10001]
  defp glyph_bmp(?Y), do: [0b10001,0b01010,0b00100,0b00100,0b00100,0b00100,0b00100]
  defp glyph_bmp(?Z), do: [0b11111,0b00010,0b00100,0b01000,0b10000,0b10000,0b11111]
  defp glyph_bmp(?0), do: [0b01110,0b10011,0b10101,0b10101,0b10001,0b10001,0b01110]
  defp glyph_bmp(?1), do: [0b00100,0b01100,0b00100,0b00100,0b00100,0b00100,0b01110]
  defp glyph_bmp(?2), do: [0b01110,0b10001,0b00001,0b00110,0b01000,0b10000,0b11111]
  defp glyph_bmp(?3), do: [0b11110,0b00001,0b00001,0b01110,0b00001,0b00001,0b11110]
  defp glyph_bmp(?4), do: [0b00010,0b00110,0b01010,0b10010,0b11111,0b00010,0b00010]
  defp glyph_bmp(?5), do: [0b11111,0b10000,0b11110,0b00001,0b00001,0b10001,0b01110]
  defp glyph_bmp(?6), do: [0b01110,0b10000,0b11110,0b10001,0b10001,0b10001,0b01110]
  defp glyph_bmp(?7), do: [0b11111,0b00001,0b00010,0b00100,0b01000,0b01000,0b01000]
  defp glyph_bmp(?8), do: [0b01110,0b10001,0b10001,0b01110,0b10001,0b10001,0b01110]
  defp glyph_bmp(?9), do: [0b01110,0b10001,0b10001,0b01111,0b00001,0b00001,0b01110]
  defp glyph_bmp(32), do: List.duplicate(0, @font_h) # space
  defp glyph_bmp(?.), do: [0,0,0,0,0,0,0b00100]
  defp glyph_bmp(?:), do: [0,0b00100,0,0,0,0b00100,0]
  defp glyph_bmp(?-), do: [0,0,0,0b11111,0,0,0]
  defp glyph_bmp(?+), do: [0,0b00100,0b00100,0b11111,0b00100,0b00100,0]
  defp glyph_bmp(?/), do: [0b00001,0b00010,0b00100,0b01000,0b10000,0,0]
  defp glyph_bmp(?%), do: [0b10001,0b00010,0b00100,0b01000,0b10000,0,0]
  defp glyph_bmp(_), do: List.duplicate(0, @font_h)

  @type plan :: %{instructions: list(), fps: pos_integer(), size: {pos_integer(), pos_integer()}, duration_frames: non_neg_integer() | :infinity}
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
    live? = Keyword.get(opts, :live, false)

    case {backend, live?} do
      {:image_sequence, true} -> render_image_sequence_live(output_path, plan, opts)
      {:image_sequence, false} ->
        with {:ok, dir} <- render_image_sequence(output_path, plan, opts) do
          case Path.extname(output_path) do
            ".mp4" -> encode_frames_to_mp4(dir, plan, output_path)
            _ -> {:ok, dir}
          end
        end

      {:none, _} -> {:error, :backend_unconfigured}
      {other, _} -> {:error, {:unsupported_backend, other}}
    end
  end

  # Live: write frames continuously (or for seconds) into a directory. Blocks until complete or interrupted.
  defp render_image_sequence_live(output_path, %{fps: fps, size: {w, h}} = plan, opts) do
    seconds = Keyword.get(opts, :seconds, nil)
    dir =
      case Path.extname(output_path) do
        ".mp4" -> output_path <> ".frames"
        _ -> output_path
      end

    File.rm_rf(dir)
    File.mkdir_p!(dir)

    instructions = Map.get(plan, :instructions, [])

    start_ms = System.monotonic_time(:millisecond)
    frame_period_ms = max(1, trunc(1000 / max(fps, 1)))
    target_ms_for = fn i -> start_ms + i * frame_period_ms end

    loop = fn loop, i ->
      elapsed_s = (System.monotonic_time(:millisecond) - start_ms) / 1000
      if is_number(seconds) and elapsed_s >= seconds do
        {:ok, dir}
      else
        filename = Path.join(dir, :io_lib.format("frame_~6..0B.ppm", [i]) |> IO.iodata_to_binary())
        rects = rects_for(instructions, i, fps, w, h)
        texts = texts_for(instructions, i)
        tickers = tickers_for(instructions, i, fps, w)
        base_rgb = {0, 0, 0}
        :ok = write_ppm_frame_with_text(filename, w, h, base_rgb, rects, texts, tickers, i, fps)

        now = System.monotonic_time(:millisecond)
        sleep_ms = max(0, target_ms_for.(i + 1) - now)
        if sleep_ms > 0, do: :timer.sleep(sleep_ms)
        loop.(loop, i + 1)
      end
    end

    loop.(loop, 0)
  end

  # Helper: visibility at frame i with support for :infinity durations
  defp visible_at_frame?(ins, i) do
    at = ins[:at] || 0
    dur = ins[:dur]
    cond do
      is_integer(dur) -> i >= at and i < at + dur
      dur == :infinity -> i >= at
      true -> i >= at
    end
  end

  defp rects_for(instructions, i, _fps, w, h) do
    instructions
    |> Enum.filter(fn ins -> ins[:type] == :rect and visible_at_frame?(ins, i) end)
    |> Enum.map(&normalize_rect(&1, w, h))
    |> Enum.reject(&is_nil/1)
  end

  defp texts_for(instructions, i) do
    instructions
    |> Enum.filter(fn ins -> ins[:type] == :text and visible_at_frame?(ins, i) end)
  end

  defp tickers_for(instructions, i, _fps, _w) do
    instructions
    |> Enum.filter(fn ins -> ins[:type] == :animated_text and ins[:mode] == :ticker and visible_at_frame?(ins, i) end)
  end

  # Write PPM image sequence frames to a directory derived from output_path.
  defp render_image_sequence(output_path, %{fps: fps, size: {w, h}, duration_frames: frames} = plan, opts) do
    frames_cap = Keyword.get(opts, :max_frames, if(frames == :infinity, do: fps * 10, else: frames))
    frames = if frames == :infinity, do: frames_cap, else: max(min(frames, frames_cap), 1)
    dir =
      case Path.extname(output_path) do
        ".mp4" -> output_path <> ".frames"
        _ -> output_path
      end

    File.rm_rf(dir)
    File.mkdir_p!(dir)

    instructions = Map.get(plan, :instructions, [])
    preview_text = Keyword.get(opts, :preview_text, Path.extname(output_path) != ".mp4")

    for i <- 0..(frames - 1) do
      filename = Path.join(dir, :io_lib.format("frame_~6..0B.ppm", [i]) |> IO.iodata_to_binary())

      rects =
        instructions
        |> Enum.filter(fn ins -> ins[:type] == :rect and visible_at_frame?(ins, i) end)
        |> Enum.map(&normalize_rect(&1, w, h))
        |> Enum.reject(&is_nil/1)

      texts =
        if preview_text do
          instructions
          |> Enum.filter(fn ins -> ins[:type] == :text and visible_at_frame?(ins, i) end)
        else
          []
        end

      tickers =
        if preview_text do
          instructions
          |> Enum.filter(fn ins -> ins[:type] == :animated_text and ins[:mode] == :ticker and visible_at_frame?(ins, i) end)
        else
          []
        end

      base_rgb = {0, 0, 0}
      :ok = write_ppm_frame_with_text(filename, w, h, base_rgb, rects, texts, tickers, i, fps)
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
        # Build segments for this row in instruction order (painter's algorithm)
        raw_segments =
          rects
          |> Enum.filter(fn r -> y >= r.y0 and y < r.y1 end)
          |> Enum.map(fn r -> {r.x0, r.x1, r.rgb} end)

        segments = compose_segments(raw_segments)
        row = build_row_from_segments(width, base_rgb, segments)
        :ok = IO.binwrite(io, row)
      end

      :ok
    after
      File.close(io)
    end
  end

  defp write_ppm_frame_with_text(path, width, height, base_rgb, rects, texts, tickers, frame_idx, fps) do
    {:ok, io} = File.open(path, [:write, :raw, :binary])
    try do
      header = "P6\n#{width} #{height}\n255\n"
      :ok = IO.binwrite(io, header)

      for y <- 0..(height - 1) do
        # Rect segments (painter base)
        rect_segments =
          rects
          |> Enum.filter(fn r -> y >= r.y0 and y < r.y1 end)
          |> Enum.map(fn r -> {r.x0, r.x1, r.rgb} end)

        # Text segments for static text
        text_segments =
          texts
          |> Enum.flat_map(fn t -> text_segments_for_row(t, y) end)

        # Ticker segments (animated)
        ticker_segments =
          tickers
          |> Enum.flat_map(fn tk -> ticker_segments_for_row(tk, y, frame_idx, fps, width) end)

        segments = compose_segments(rect_segments ++ text_segments ++ ticker_segments)
        row = build_row_from_segments(width, base_rgb, segments)
        :ok = IO.binwrite(io, row)
      end

      :ok
    after
      File.close(io)
    end
  end

  defp text_segments_for_row(%{x: x, y: ty, text: text, color: color, size: _size}, row_y) do
    # Use uppercase simplified font
    txt = text |> to_string() |> String.upcase()
    {r, g, b} = parse_color(color || "#f2f2f2")
    glyphs = for <<c::utf8 <- txt>>, do: glyph_bmp(c)
    font_h = @font_h

    if row_y < ty or row_y >= ty + font_h do
      []
    else
      gy = row_y - ty
      {segments, _cx} =
        Enum.reduce(glyphs, {[], x}, fn row_bits, {acc, cx} ->
          bits = Enum.at(row_bits, gy, 0)
          segs = glyph_row_to_segments(bits, cx, {r, g, b})
          {acc ++ segs, cx + @font_w + @font_spacing}
        end)

      segments
    end
  end

  defp text_segments_for_row(_other, _row_y), do: []

  defp ticker_segments_for_row(%{y: ty, height: _h, speed_px_s: speed, items: items}, row_y, frame_idx, fps, width) do
    txt = Enum.join(items, "   •   ") |> String.upcase()
    repeat = div(width * 2, String.length(txt) * (@font_w + @font_spacing)) + 2
    long = String.duplicate(txt <> "   •   ", repeat)
    px = round(frame_idx * (speed / fps))
    start_x = rem(width - rem(px, width + String.length(long) * (@font_w + @font_spacing)), width + String.length(long) * (@font_w + @font_spacing))
    {r, g, b} = {242, 242, 242}
    glyphs = for <<c::utf8 <- long>>, do: glyph_bmp(c)
    font_h = @font_h

    if row_y < ty or row_y >= ty + font_h do
      []
    else
      gy = row_y - ty
      {segments, _cx} =
        Enum.reduce(glyphs, {[], start_x}, fn row_bits, {acc, cx} ->
          bits = Enum.at(row_bits, gy, 0)
          segs = glyph_row_to_segments(bits, cx, {r, g, b})
          {acc ++ segs, cx + @font_w + @font_spacing}
        end)

      segments
    end
  end

  defp ticker_segments_for_row(_other, _row_y, _i, _fps, _w), do: []

  defp glyph_row_to_segments(bits_mask, start_x, rgb) when is_integer(bits_mask) do
    # Build segments for runs of 1-bits across 5 columns
    {acc, on?, run_start} =
      Enum.reduce(0..(@font_w - 1), {[], false, 0}, fn idx, {acc, on?, run_start} ->
        bit_on = ((bits_mask >>> (@font_w - 1 - idx)) &&& 0x1) == 1
        cond do
          bit_on and not on? -> {acc, true, idx}
          bit_on and on? -> {acc, true, run_start}
          not bit_on and on? -> {acc ++ [{start_x + run_start, start_x + idx, rgb}], false, 0}
          true -> {acc, false, 0}
        end
      end)

    if on?, do: acc ++ [{start_x + run_start, start_x + @font_w, rgb}], else: acc
  end

  # Compose segments so that later ones overlay earlier ones
  defp compose_segments(raw_segments) do
    Enum.reduce(raw_segments, [], fn {x0, x1, _rgb} = seg, acc ->
      acc
      |> Enum.flat_map(fn {a0, a1, argb} -> subtract_segment({a0, a1, argb}, {x0, x1}) end)
      |> then(fn acc2 -> acc2 ++ [seg] end)
    end)
    |> Enum.sort_by(fn {x0, _x1, _} -> x0 end)
  end

  defp subtract_segment({a0, a1, argb}, {x0, x1}) do
    left0 = a0
    left1 = min(a1, max(a0, x0))
    right0 = max(a0, min(a1, x1))
    right1 = a1

    segments = []
    segments = if left1 > left0, do: segments ++ [{left0, left1, argb}], else: segments
    segments = if right1 > right0, do: segments ++ [{right0, right1, argb}], else: segments
    segments
  end

  defp build_row_from_segments(width, {br, bg, bb}, segments) do
    base_pixel = <<br, bg, bb>>

    iodata = []
    pos = 0

    {iodata, pos} =
      Enum.reduce(segments, {iodata, pos}, fn {x0, x1, {r, g, b}}, {acc, cur} ->
        # clamp to [0,width]
        x0 = max(0, min(width, x0))
        x1 = max(0, min(width, x1))
        if x1 <= x0 do
          {acc, cur}
        else
          # fill gap from cur to x0
          acc = if x0 > cur, do: [acc, :binary.copy(base_pixel, x0 - cur)], else: acc
          # draw segment
          seg = :binary.copy(<<r, g, b>>, x1 - x0)
          {[acc, seg], max(cur, x1)}
        end
      end)

    tail = max(0, width - pos)
    iodata = if tail > 0, do: [iodata, :binary.copy(base_pixel, tail)], else: iodata
    IO.iodata_to_binary(iodata)
  end

  defp encode_frames_to_mp4(dir, plan, output_path) do
    case System.find_executable("ffmpeg") do
      nil -> {:error, :encoder_not_found}
      ffmpeg ->
        files = case File.ls(dir) do
          {:ok, list} -> Enum.filter(list, &String.match?(&1, ~r/^frame_\d{6}\.ppm$/))
          _ -> []
        end
        frame_count = max(length(files), 1)
        fps = plan.fps
        pattern = Path.join(dir, "frame_%06d.ppm")

        {filtergraph, out_label} = build_drawtext_filtergraph(plan)

        base_args = [
          "-y",
          "-f", "image2",
          "-start_number", "0",
          "-framerate", to_string(fps),
          "-i", pattern
        ]

        filter_args =
          if filtergraph == :none do
            []
          else
            ["-filter_complex", filtergraph, "-map", out_label]
          end

        codec_args = [
          "-frames:v", Integer.to_string(frame_count),
          "-c:v", "libx264",
          "-pix_fmt", "yuv420p",
          "-movflags", "+faststart",
          output_path
        ]

        args = base_args ++ filter_args ++ codec_args
        {out, status} = System.cmd(ffmpeg, args, stderr_to_stdout: true)
        if status == 0, do: {:ok, output_path}, else: {:error, {:encoder_failed, out}}
    end
  end

  defp build_drawtext_filtergraph(%{instructions: instr, fps: fps}) do
    font_opt =
      case System.get_env("MONTAGE_FONT_FILE") do
        nil -> "font='Helvetica'"
        path when is_binary(path) and path != "" -> "fontfile='" <> String.replace(path, "'", "\\'") <> "'"
      end

    fmt = fn f -> :erlang.float_to_binary(f, decimals: 3) end
    enable_clause = fn ins ->
      at_s = (ins[:at] || 0) / fps
      dur = ins[:dur]
      case dur do
        d when is_integer(d) ->
          end_s = ((ins[:at] || 0) + d) / fps
          ":enable='between(t," <> fmt.(at_s) <> "," <> fmt.(end_s) <> ")'"
        :infinity -> ":enable='gte(t," <> fmt.(at_s) <> ")'"
        _ -> ":enable='gte(t," <> fmt.(at_s) <> ")'"
      end
    end

    {graph, out_label, _idx} =
      Enum.reduce(instr, {"", "[0:v]", 0}, fn ins, {acc, prev, idx} ->
        case ins[:type] do
          :text ->
            txt = escape_drawtext(ins[:text] || "")
            color = ffmpeg_color(ins[:color] || "white")
            size = max(10, (ins[:size] || 32))
            y = ins[:y] || 0
            x_part =
              cond do
                ins[:x_expr] -> ":x=" <> ins[:x_expr]
                is_integer(ins[:x]) -> ":x=" <> to_string(ins[:x])
                true -> ":x=0"
              end

            shadow = if ins[:shadow], do: ":shadowcolor=black:shadowx=2:shadowy=2", else: ""
            box = if ins[:box], do: ":box=1:boxcolor=black@0.5:boxborderw=6", else: ""

            label = "[v" <> Integer.to_string(idx) <> "]"
            filter =
              prev <> "drawtext=" <> font_opt <> ":text='" <> txt <> "':fontsize=" <> to_string(size) <>
              ":fontcolor=" <> color <> x_part <> ":y=" <> to_string(y) <> shadow <> box <>
              enable_clause.(ins) <> label
            {acc <> (if acc != "", do: ";", else: "") <> filter, label, idx + 1}

          :animated_text ->
            if ins[:mode] == :ticker do
              items = Enum.join(ins[:items] || [], "   •   ") |> String.upcase()
              txt = escape_drawtext(items)
              color = ffmpeg_color(ins[:color] || "#f2f2f2")
              size = 28
              y = ins[:y] || 0
              speed = ins[:speed_px_s] || 240
              x_off = ins[:x_offset] || 0
              x_expr = to_string(x_off) <> "+w-mod(t*" <> to_string(speed) <> "\\,w+text_w)"
              label = "[v" <> Integer.to_string(idx) <> "]"
              box_part = if ins[:box], do: ":box=1:boxcolor=black@0.6:boxborderw=6", else: ""
              filter =
                prev <> "drawtext=" <> font_opt <> ":text='" <> txt <> "':fontsize=" <> to_string(size) <>
                ":fontcolor=" <> color <> ":x=" <> x_expr <> ":y=" <> to_string(y) <> box_part <>
                ":shadowcolor=black:shadowx=2:shadowy=2" <>
                enable_clause.(ins) <> label
              {acc <> (if acc != "", do: ";", else: "") <> filter, label, idx + 1}
            else
              {acc, prev, idx}
            end

          _ -> {acc, prev, idx}
        end
      end)

    if graph == "" do
      {:none, "0:v"}
    else
      {graph, out_label}
    end
  end

  defp escape_drawtext(text) do
    text
    |> to_string()
    |> String.replace("\\", "\\\\")
    |> String.replace(":", "\\:")
    |> String.replace("'", "\\'")
  end

  defp ffmpeg_color(<<"#", rest::binary>>) when byte_size(rest) == 6 do
    "0x" <> rest
  end
  defp ffmpeg_color("white"), do: "white"
  defp ffmpeg_color("black"), do: "black"
  defp ffmpeg_color(_), do: "white"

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
