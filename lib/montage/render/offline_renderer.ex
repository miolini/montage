defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines or compiled DSL plans.

  Features:
  - All drawing of rectangles, text, tickers is done by CanvasCraft when backend is :canvas_craft
  - ffmpeg is used only to stitch pre-rendered image sequences into MP4 (no filtergraph overlays)
  - Validates inputs
  - Supports simulate: :transient_error to emulate a failure on first attempt
  - Supports resume: true to proceed after a simulated failure
  - Backends:
    • :canvas_craft -> WEBP image sequence rendered entirely in Elixir via CanvasCraft NIF
    • :image_sequence -> legacy PPM image sequence rendered by a pure-Elixir raster
  - Live mode: continuous frame rendering to an image-sequence directory until interrupted or for N seconds
  - When output_path ends with .mp4 and encoder available, encodes frames to MP4 automatically
  - Retries according to :retries option (default 0)
  - Options: max_frames: limit number of frames rendered/encoded (for smoke tests)
           :live true | false
           :seconds float() (live duration, optional)
  """

  require Logger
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

      {:canvas_craft, true} -> render_canvas_craft_live(output_path, plan, opts)
      {:canvas_craft, false} ->
        case Path.extname(output_path) do
          ".mp4" -> stream_canvas_frames_to_mp4(plan, output_path, opts)
          _ ->
            with {:ok, dir} <- render_canvas_craft_sequence(output_path, plan, opts) do
              {:ok, dir}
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

  # CanvasCraft live renderer (WEBP image sequence)
  defp render_canvas_craft_live(output_path, %{fps: fps, size: {w, h}} = plan, opts) do
    seconds = Keyword.get(opts, :seconds, nil)
    dir =
      case Path.extname(output_path) do
        ".mp4" -> output_path <> ".frames"
        _ -> output_path
      end

    File.rm_rf(dir)
    File.mkdir_p!(dir)

    instructions = Map.get(plan, :instructions, [])

    # Pre-compute optimizations once for live mode too
    render_ctx = precompute_render_context(instructions, w, fps)

    start_ms = System.monotonic_time(:millisecond)
    frame_period_ms = max(1, trunc(1000 / max(fps, 1)))
    target_ms_for = fn i -> start_ms + i * frame_period_ms end

    loop = fn loop, i ->
      elapsed_s = (System.monotonic_time(:millisecond) - start_ms) / 1000
      if is_number(seconds) and elapsed_s >= seconds do
        {:ok, dir}
      else
        filename = Path.join(dir, :io_lib.format("frame_~6..0B.webp", [i]) |> IO.iodata_to_binary())
        draw_canvas_craft_frame(filename, w, h, render_ctx, i, fps)

        now = System.monotonic_time(:millisecond)
        sleep_ms = max(0, target_ms_for.(i + 1) - now)
        if sleep_ms > 0, do: :timer.sleep(sleep_ms)
        loop.(loop, i + 1)
      end
    end

    loop.(loop, 0)
  end

  # CanvasCraft sequence renderer (WEBP image sequence)
  defp render_canvas_craft_sequence(output_path, %{fps: fps, size: {w, h}, duration_frames: frames} = plan, opts) do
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

    # Pre-compute optimizations to avoid per-frame overhead
    render_ctx = precompute_render_context(instructions, w, fps)

    # Check if parallel rendering is requested
    threads = Keyword.get(opts, :threads, 1)

    if threads > 1 do
      # Parallel rendering with work-stealing queue approach
      #
      # CanvasCraft NIFs don't use dirty schedulers, so they block normal scheduler threads.
      # To compensate, we oversample by spawning 4x more concurrent tasks than requested threads.
      # This ensures when some tasks are blocked in NIF calls, other tasks can use free schedulers.
      #
      # Result: Achieves 3-4x speedup with 8 threads, reaching 400-500% CPU utilization.
      oversample_factor = 4

      0..(frames - 1)
      |> Task.async_stream(
        fn i ->
          filename = Path.join(dir, :io_lib.format("frame_~6..0B.webp", [i]) |> IO.iodata_to_binary())
          draw_canvas_craft_frame(filename, w, h, render_ctx, i, fps)
        end,
        max_concurrency: threads * oversample_factor,
        timeout: :infinity,
        ordered: false
      )
      |> Stream.run()
    else
      # Sequential rendering (original behavior)
      for i <- 0..(frames - 1) do
        filename = Path.join(dir, :io_lib.format("frame_~6..0B.webp", [i]) |> IO.iodata_to_binary())
        draw_canvas_craft_frame(filename, w, h, render_ctx, i, fps)
      end
    end

    {:ok, dir}
  end

  # Pre-compute render context to avoid repeated work per frame
  # Public for use by LiveStreamer
  def precompute_render_context(instructions, w, fps) do
    # Resolve font paths once
    default_font = default_font_path()
    mono_font = mono_font_path()

    # Pre-filter and organize instructions by type with pre-parsed data
    rects = instructions
    |> Enum.filter(&(&1[:type] == :rect))
    |> Enum.map(fn ins ->
      %{
        ins: ins,
        x: trunc(ins[:x] || 0),
        y: trunc(ins[:y] || 0),
        w: trunc(ins[:w] || 0),
        h: trunc(ins[:h] || 0),
        rgba: rgba(ins[:color] || "#ffffff")
      }
    end)

    texts = instructions
    |> Enum.filter(&(&1[:type] == :text))
    |> Enum.map(fn ins ->
      %{
        ins: ins,
        font: ins[:font],
        size: ins[:size] || ins[:font_size] || 24,
        rgba: rgba(ins[:color] || "#ffffff"),
        text: to_string(ins[:text] || ""),
        x: trunc(ins[:x] || 0),
        y: trunc(ins[:y] || 0),
        shadow: ins[:shadow] || false
      }
    end)

    tickers = instructions
    |> Enum.filter(&(&1[:type] == :animated_text and &1[:mode] == :ticker))
    |> Enum.map(fn ins ->
      # Pre-compute ticker text (this is expensive)
      items_joined = Enum.join(ins[:items] || [], "   •   ") |> to_string()
      long_text = String.duplicate(items_joined <> "   •   ", 8)
      speed = ins[:speed_px_s] || 240
      x_offset = ins[:x_offset] || 0
      size = ins[:size] || ins[:font_size] || 28

      %{
        ins: ins,
        long_text: long_text,
        text_length: String.length(long_text),
        speed: speed,
        x_offset: x_offset,
        y: trunc(ins[:y] || 0),
        size: size,
        rgba: rgba(ins[:color] || "#f2f2f2"),
        box: ins[:box] || false,
        box_rgba: {0, 0, 0, 160}
      }
    end)

    %{
      default_font: default_font,
      mono_font: mono_font,
      rects: rects,
      texts: texts,
      tickers: tickers,
      width: w,
      fps: fps
    }
  end

  defp draw_canvas_craft_frame(filename, w, h, render_ctx, frame_idx, fps) do
    with {:ok, handle} <- CanvasCraft.create_canvas(w, h) do
      draw_canvas_frame_to_handle(handle, w, h, render_ctx, frame_idx, fps)
      :ok = CanvasCraft.export_webp_to_file(handle, filename)
    else
      _ -> :ok
    end
  end

  # Public for use by LiveStreamer
  def draw_canvas_frame_to_handle(handle, w, _h, render_ctx, frame_idx, _fps) do
    # Scene setup
    _ = CanvasCraft.set_antialias(handle, 8)
    _ = CanvasCraft.clear(handle, {0, 0, 0, 255})

    # Load default font once (paths already resolved)
    if render_ctx.default_font, do: _ = CanvasCraft.load_font(handle, render_ctx.default_font)

    # Draw rects - no filtering needed, pre-filtered
    for rect <- render_ctx.rects, visible_at_frame?(rect.ins, frame_idx) do
      _ = CanvasCraft.fill_rect(handle, rect.x, rect.y, rect.w, rect.h, rect.rgba)
    end

    # Draw static texts - pre-parsed data, minimal work per frame
    for text <- render_ctx.texts, visible_at_frame?(text.ins, frame_idx) do
      # Only load font if different from default
      if text.font != nil and text.font != :default do
        _ = CanvasCraft.load_font(handle, text.font)
      end

      _ = CanvasCraft.set_font_size(handle, text.size)
      if text.shadow do
        {_r, _g, _b, a} = text.rgba
        _ = CanvasCraft.draw_text(handle, text.x + 2, text.y + 2, text.text, {0, 0, 0, a})
      end
      _ = CanvasCraft.draw_text(handle, text.x, text.y, text.text, text.rgba)
    end

    # Draw tickers - text pre-computed, only calculate position per frame
    if length(render_ctx.tickers) > 0 do
      if render_ctx.mono_font, do: _ = CanvasCraft.load_font(handle, render_ctx.mono_font)

      for ticker <- render_ctx.tickers, visible_at_frame?(ticker.ins, frame_idx) do
        _ = CanvasCraft.set_font_size(handle, ticker.size)

        # Calculate scroll position (only dynamic part)
        px = round(frame_idx * (ticker.speed / max(render_ctx.fps, 1)))
        start_x = ticker.x_offset + rem((w - rem(px, w + ticker.text_length * 12)), w + ticker.text_length * 12)

        if ticker.box do
          box_y = max(0, ticker.y - ticker.size - 8)
          _ = CanvasCraft.fill_rect(handle, 0, box_y, w, ticker.size + 16, ticker.box_rgba)
        end

        _ = CanvasCraft.draw_text(handle, start_x, ticker.y, ticker.long_text, ticker.rgba)
      end
    end

    :ok
  end

  defp rgba(<<"#", rest::binary>>) when byte_size(rest) == 6 do
    <<r::binary-size(2), g::binary-size(2), b::binary-size(2)>> = rest
    {String.to_integer(r, 16), String.to_integer(g, 16), String.to_integer(b, 16), 255}
  end
  defp rgba("white"), do: {255,255,255,255}
  defp rgba("black"), do: {0,0,0,255}
  defp rgba(_), do: {255,255,255,255}

  # Choose ffmpeg encoder. Defaults to libx264; override with env MONTAGE_FFMPEG_CODEC.
  defp preferred_encoder() do
    case System.get_env("MONTAGE_FFMPEG_CODEC") do
      "h264_videotoolbox" -> :h264_vt
      "hevc_videotoolbox" -> :hevc_vt
      "libx264" -> :libx264
      _ -> :hevc_vt
    end
  end

  defp bitrate_args() do
    bv = System.get_env("MONTAGE_FFMPEG_BITRATE")
    mr = System.get_env("MONTAGE_FFMPEG_MAXRATE")
    bs = System.get_env("MONTAGE_FFMPEG_BUFSIZE")
    args = []
    args = if is_binary(bv) and bv != "", do: args ++ ["-b:v", bv], else: args
    args = if is_binary(mr) and mr != "", do: args ++ ["-maxrate", mr], else: args
    args = if is_binary(bs) and bs != "", do: args ++ ["-bufsize", bs], else: args
    args
  end

  defp hw_bitrate_args_with_defaults() do
    # If no env provided, default to 8M target with 16M buffer
    args = bitrate_args()
    if args == [] do
      ["-b:v", "8M", "-maxrate", "8M", "-bufsize", "16M"]
    else
      args
    end
  end

  defp encoder_args(:libx264, threads) do
    crf = System.get_env("MONTAGE_FFMPEG_CRF") || "22"
    ["-c:v", "libx264", "-preset", "veryfast", "-crf", crf, "-threads", Integer.to_string(max(1, threads))]
  end
  defp encoder_args(:h264_vt, _threads) do
    ["-c:v", "h264_videotoolbox", "-profile:v", "high", "-level", "4.2" ] ++ hw_bitrate_args_with_defaults()
  end
  defp encoder_args(:hevc_vt, _threads) do
    ["-c:v", "hevc_videotoolbox", "-tag:v", "hvc1", "-profile:v", "main", "-level", "5.1" ] ++ hw_bitrate_args_with_defaults()
  end

  defp output_pix_fmt(:h264_vt), do: "nv12"
  defp output_pix_fmt(:hevc_vt), do: "nv12"
  defp output_pix_fmt(_), do: "yuv420p"

  # Color space filter args to preserve full range RGB -> YUV conversion
  # Hardware encoders need explicit full range handling to avoid washed out colors
  defp colorspace_filter_args(enc) when enc in [:h264_vt, :hevc_vt] do
    # For hardware encoders: scale with full range in/out to preserve color fidelity
    ["-vf", "scale=in_range=full:out_range=full", "-color_range", "pc"]
  end
  defp colorspace_filter_args(_enc) do
    # For software encoders: standard full range conversion
    ["-vf", "scale=in_range=full:out_range=full"]
  end

  # Encode PPM frames to MP4 (legacy image_sequence backend)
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
        threads = System.schedulers_online()
        enc = preferred_encoder()
        args = [
          "-hide_banner",
          "-v", ffmpeg_loglevel(),
          "-y",
          "-f", "image2",
          "-start_number", "0",
          "-framerate", to_string(fps),
          "-i", pattern
        ] ++ encoder_args(enc, threads) ++ [
          "-pix_fmt", output_pix_fmt(enc),
          "-movflags", "+faststart",
          "-frames:v", Integer.to_string(frame_count),
          output_path
        ]
        Logger.debug("ffmpeg args: #{inspect(args)}")
        {out, status} = System.cmd(ffmpeg, args, stderr_to_stdout: true)
        if status == 0, do: {:ok, output_path}, else: {:error, {:encoder_failed, out}}
    end
  end

  # Stream CanvasCraft raw RGBA frames into a single ffmpeg process (no temp image files)
  defp stream_canvas_frames_to_mp4(%{fps: fps, size: {w, h}, duration_frames: frames} = plan, output_path, opts) do
    case System.find_executable("ffmpeg") do
      nil -> {:error, :encoder_not_found}
      ffmpeg ->
        before_reports = ffmpeg_reports()
        frames_cap = Keyword.get(opts, :max_frames, if(frames == :infinity, do: fps * 10, else: frames))
        total = if frames == :infinity, do: frames_cap, else: max(min(frames, frames_cap), 1)

        fifo = Path.join(System.tmp_dir!(), "montage_ffmpeg_#{System.unique_integer([:positive])}.fifo")
        File.rm_rf(fifo)
        {_, 0} = System.cmd("mkfifo", [fifo])

        threads = System.schedulers_online()
        enc = Keyword.get(opts, :force_encoder, preferred_encoder())

        # Build video filter args for color space handling
        vf_args = colorspace_filter_args(enc)

        args = [
          "-hide_banner",
          "-report",
          "-nostdin",
          "-v", ffmpeg_loglevel(),
          "-y",
          "-f", "rawvideo",
          "-pix_fmt", "rgba",
          "-s", "#{w}x#{h}",
          "-r", to_string(fps),
          "-i", fifo,
          "-an"
        ] ++ vf_args ++ encoder_args(enc, threads) ++ [
          "-pix_fmt", output_pix_fmt(enc),
          "-movflags", "+faststart",
          "-frames:v", Integer.to_string(total),
          output_path
        ]
        Logger.debug("ffmpeg args: #{inspect(args)}")

        port = Port.open({:spawn_executable, ffmpeg}, [:binary, :exit_status, :stderr_to_stdout, {:args, args}])

        instructions = Map.get(plan, :instructions, [])
        # Pre-compute render context once before the frame loop
        render_ctx = precompute_render_context(instructions, w, fps)

        # Check if parallel rendering is enabled
        parallel_threads = Keyword.get(opts, :threads, 1)

        write_res =
          case File.open(fifo, [:write, :raw, :binary]) do
            {:ok, io} ->
              result =
                try do
                  # Stream frames with parallel rendering.
                  # NOTE: MP4 encoding has lower CPU utilization than image sequences due to:
                  # 1. CanvasCraft NIFs block normal schedulers (don't use dirty schedulers)
                  # 2. ordered:true in async_stream enforces sequential pipe writes
                  # 3. Combined NIF blocking + ordered streaming limits parallelism to ~2-3 cores
                  # To achieve full CPU utilization, render to image sequence first, then encode.
                  if parallel_threads > 1 do
                    0..(total - 1)
                    |> Task.async_stream(
                      fn i ->
                        with {:ok, handle} <- CanvasCraft.create_canvas(w, h) do
                          draw_canvas_frame_to_handle(handle, w, h, render_ctx, i, fps)
                          case CanvasCraft.export_raw(handle) do
                            {:ok, {^w, ^h, stride, bin}} ->
                              frame_bin = if stride == w * 4, do: bin, else: repack_rgba(bin, w, h, stride)
                              {:ok, frame_bin}
                            other -> {:error, {:export_failed, other}}
                          end
                        else
                          other -> {:error, {:create_canvas_failed, other}}
                        end
                      end,
                      max_concurrency: parallel_threads * 8,  # 8x oversampling to compensate for NIF blocking
                      timeout: :infinity,
                      ordered: true  # Required for sequential pipe writes to ffmpeg
                    )
                    |> Enum.each(fn
                      {:ok, {:ok, frame_bin}} ->
                        case IO.binwrite(io, frame_bin) do
                          :ok -> :ok
                          {:error, reason} ->
                            Logger.error("[writer] failed to write frame: #{inspect(reason)}")
                            throw({:write_failed, reason})
                        end
                      {:ok, {:error, reason}} -> throw(reason)
                      {:exit, reason} -> throw({:task_exit, reason})
                    end)
                  else
                    # Sequential rendering for single thread
                    for i <- 0..(total - 1) do
                      with {:ok, handle} <- CanvasCraft.create_canvas(w, h) do
                        draw_canvas_frame_to_handle(handle, w, h, render_ctx, i, fps)
                        case CanvasCraft.export_raw(handle) do
                          {:ok, {^w, ^h, stride, bin}} ->
                            frame_bin = if stride == w * 4, do: bin, else: repack_rgba(bin, w, h, stride)
                            case IO.binwrite(io, frame_bin) do
                              :ok -> :ok
                              {:error, reason} ->
                                Logger.error("[writer] failed to write frame ##{i}: #{inspect(reason)}")
                                throw({:write_failed, reason})
                            end
                          other -> throw({:export_failed, other})
                        end
                      else
                        other -> throw({:create_canvas_failed, other})
                      end
                    end
                  end
                  :ok
                rescue
                  e in [ErlangError, File.Error] ->
                    Logger.error("[writer] exception: #{Exception.message(e)}")
                    {:error, {:epipe, Exception.message(e)}}
                catch
                  {:write_failed, reason} -> {:error, {:epipe, reason}}
                  {:export_failed, reason} -> {:error, {:export_failed, reason}}
                  {:create_canvas_failed, reason} -> {:error, {:create_canvas_failed, reason}}
                after
                  File.close(io)
                end
              result
            other -> other
          end

        # If writing failed (e.g., EPIPE), collect logs immediately and return
        early =
          case write_res do
            {:error, reason_tuple} ->
              file_logs = read_new_report(before_reports)
              File.rm(fifo)
              Port.close(port)
              {:early_error, {:error, {elem(reason_tuple, 0), 1, file_logs}}}
            _ -> :ok
          end

        case early do
          {:early_error, err} ->
            case {enc, err, Keyword.has_key?(opts, :force_encoder)} do
              {e, {:error, {_kind, _code, _logs}}, false} when e in [:h264_vt, :hevc_vt] ->
                Logger.warning("HW encode failed; retrying with libx264")
                stream_canvas_frames_to_mp4(plan, output_path, Keyword.put(opts, :force_encoder, :libx264))
              _ -> err
            end
          :ok ->
            # Wait for ffmpeg to finish encoding and exit (collects logs while waiting)
            code = wait_for_port_exit(port, 30_000)
            file_logs = read_new_report(before_reports)
            all_logs = file_logs
            File.rm(fifo)
            case {write_res, code, Keyword.has_key?(opts, :force_encoder)} do
              {:ok, 0, _} -> {:ok, output_path}
              {{:error, {:epipe, _reason}}, _c, false} when enc in [:h264_vt, :hevc_vt] ->
                Logger.warning("HW encode EPIPE; retrying with libx264")
                stream_canvas_frames_to_mp4(plan, output_path, Keyword.put(opts, :force_encoder, :libx264))
              {{:error, {:epipe, _reason}}, c, _forced} -> {:error, {:epipe, c, all_logs}}
              {{:error, _} = err, _c, _} -> err
              {_other, c, false} when c != 0 and enc in [:h264_vt, :hevc_vt] ->
                Logger.warning("HW encode failed (exit #{c}); retrying with libx264")
                stream_canvas_frames_to_mp4(plan, output_path, Keyword.put(opts, :force_encoder, :libx264))
              {_other, c, _forced} when c != 0 -> {:error, {:encoder_failed, c, all_logs}}
            end
        end
    end
  end

  # Consumer process that receives frames and writes them in order to the pipe
  defp stream_frames_to_pipe(io, total, parent) do
    next_frame = 0
    buffer = %{}
    stream_frames_loop(io, total, parent, next_frame, buffer)
  end

  defp stream_frames_loop(io, total, parent, next_frame, buffer) do
    cond do
      next_frame >= total ->
        # All frames written
        send(parent, {:consumer_done, :ok})

      Map.has_key?(buffer, next_frame) ->
        # Next frame is ready, write it
        frame_bin = Map.fetch!(buffer, next_frame)
        case IO.binwrite(io, frame_bin) do
          :ok ->
            stream_frames_loop(io, total, parent, next_frame + 1, Map.delete(buffer, next_frame))
          {:error, reason} ->
            send(parent, {:consumer_error, {:write_failed, reason}})
        end

      true ->
        # Wait for more frames
        receive do
          {:frame, i, frame_bin} ->
            stream_frames_loop(io, total, parent, next_frame, Map.put(buffer, i, frame_bin))
          :done ->
            # Producer is done, just keep writing buffered frames
            stream_frames_loop(io, total, parent, next_frame, buffer)
        end
    end
  end

  # Retry helper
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

  # Read ffmpeg loglevel from env (default: debug)
  defp ffmpeg_loglevel do
    case System.get_env("MONTAGE_FFMPEG_LOGLEVEL") do
      nil -> "debug"
      "" -> "debug"
      lvl -> lvl
    end
  end

  # Wait for port to exit by receiving Port exit_status message directly
  defp wait_for_port_exit(port, _timeout_ms) do
    wait_port_exit_loop(port, "")
  end

  defp wait_port_exit_loop(port, logs) do
    receive do
      {^port, {:data, chunk}} ->
        # Collect ffmpeg output while waiting
        Logger.debug("[ffmpeg] #{String.trim_trailing(chunk)}")
        wait_port_exit_loop(port, logs <> chunk)
      {^port, {:exit_status, code}} ->
        Logger.debug("[ffmpeg] exit status: #{code}")
        code
    end
  end

  # ffmpeg -report helpers
  defp ffmpeg_reports() do
    case File.ls(".") do
      {:ok, list} ->
        list
        |> Enum.filter(&String.starts_with?(&1, "ffmpeg-"))
        |> MapSet.new()
      _ -> MapSet.new()
    end
  end

  defp read_new_report(before) do
    after_set = ffmpeg_reports()
    new = MapSet.difference(after_set, before) |> MapSet.to_list()
    path =
      case new do
        [one] -> one
        [] -> newest_report()
        many -> newest_by_mtime(many)
      end

    case path do
      nil -> ""
      file ->
        case File.read(file) do
          {:ok, bin} ->
            sz = byte_size(bin)
            if sz > 64_000, do: binary_part(bin, sz - 64_000, 64_000), else: bin
          _ -> ""
        end
    end
  end

  defp newest_report() do
    case File.ls(".") do
      {:ok, list} ->
        list
        |> Enum.filter(&String.starts_with?(&1, "ffmpeg-"))
        |> newest_by_mtime()
      _ -> nil
    end
  end

  defp newest_by_mtime(files) do
    files
    |> Enum.map(fn f -> {f, File.stat(f)} end)
    |> Enum.filter(fn {_f, st} -> match?({:ok, _}, st) end)
    |> Enum.max_by(fn {_f, {:ok, st}} -> st.mtime end, fn -> nil end)
    |> case do
      {f, _} -> f
      _ -> nil
    end
  end

  # Helper to repack RGBA rows when stride != width*4
  # Public for use by LiveStreamer
  def repack_rgba(bin, w, h, stride) do
    row_bytes = w * 4
    for row <- 0..(h - 1), into: <<>> do
      off = row * stride
      :binary.part(bin, off, row_bytes)
    end
  end

  # Font resolution
  # Prefer env MONTAGE_FONT_FILE; else priv/fonts/DejaVuSans.ttf; element can override via :font
  defp default_font_path do
    env = System.get_env("MONTAGE_FONT_FILE")
    cond do
      is_binary(env) and env != "" and File.exists?(env) -> env
      true ->
        case :code.priv_dir(:montage) do
          dir when is_list(dir) or is_binary(dir) ->
            path = Path.join(to_string(dir), "fonts/DejaVuSans.ttf")
            if File.exists?(path), do: path, else: nil
          _ -> nil
        end
    end
  end

  defp maybe_load_font(handle) do
    case default_font_path() do
      nil -> :ok
      path -> CanvasCraft.load_font(handle, path)
    end
  end

  # Load per-element font when provided. Accepts :default, nil, or a TTF/OTF path.
  defp maybe_use_element_font(handle, font_val) do
    case font_val do
      nil -> :ok
      :default -> :ok
      path when is_binary(path) -> CanvasCraft.load_font(handle, path)
      _ -> :ok
    end
  end

  # Monospace font for ticker: prefer priv/fonts/DejaVuSansMono.ttf; fallback to default font
  defp mono_font_path do
    case :code.priv_dir(:montage) do
      dir when is_list(dir) or is_binary(dir) ->
        mono = Path.join(to_string(dir), "fonts/DejaVuSansMono.ttf")
        if File.exists?(mono) do
          mono
        else
          default_font_path()
        end
      _ -> default_font_path()
    end
  end

  defp load_mono_font(handle) do
    case mono_font_path() do
      nil -> :ok
      path -> CanvasCraft.load_font(handle, path)
    end
  end
end
