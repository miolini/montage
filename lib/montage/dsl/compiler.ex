defmodule Montage.DSL.Compiler do
  @moduledoc """
  Compiler from Montage.DSL AST maps to 2D drawing instruction lists.
  """

  require Logger

  @type instruction :: map()

  @spec compile(map()) :: %{instructions: [instruction()], fps: pos_integer(), size: {pos_integer(), pos_integer()}, duration_frames: non_neg_integer()}
  def compile(%{type: :timeline, fps: fps} = tl) do
    size = {1920, 1080}
    duration_frames = tl[:duration_frames] || round((tl[:duration_s] || 0) * fps)

    instructions =
      (tl[:scenes] || [])
      |> Enum.flat_map(&compile_scene(&1, fps, size))

    %{instructions: instructions, fps: fps, size: size, duration_frames: duration_frames}
  end

  defp compile_scene(%{type: :scene} = scene, fps, size) do
    at = scene[:at_frame] || round((scene[:at_s] || 0) * fps)
    dur = scene[:duration_frames] || round((scene[:duration_s] || 0) * fps)

    base_instr =
      (scene[:layers] || [])
      |> List.wrap()
      |> Enum.flat_map(&compile_layer(&1, at, dur, fps, size))

    # Emit a composition marker when there are multiple draw items to indicate overlay order
    if length(base_instr) > 1 do
      base_instr ++ [%{type: :compose, at: at, dur: dur}]
    else
      base_instr
    end
  end

  defp compile_layer(%{type: :layer, items: items}, at, dur, fps, size) do
    Enum.flat_map(items, &compile_item(&1, at, dur, fps, size))
  end

  defp compile_layer(item, at, dur, fps, size), do: compile_item(item, at, dur, fps, size)

  defp compile_item(%{type: :rect} = r, at, dur, _fps, _size) do
    [%{type: :rect, x: r.x, y: r.y, w: r.w, h: r.h, color: r.color, at: at, dur: dur}]
  end

  defp compile_item(%{type: :text} = t, at, dur, _fps, _size) do
    font = resolve_font(t[:font])
    [%{type: :text, x: t.x, y: t.y, text: t.text, font: font, size: t.size, color: t.color, at: at, dur: dur}]
  end

  defp compile_item(%{type: :ticker} = tk, at, dur, fps, {w, _h}) do
    speed = tk.speed_px_s
    # Animated text with x offset over time; renderer will evaluate per frame
    [%{type: :animated_text, mode: :ticker, y: tk.y, height: tk.height, speed_px_s: speed, width: w, items: tk.items, at: at, dur: dur, fps: fps}]
  end

  defp compile_item(%{type: :animate} = a, at, dur, fps, size) do
    # Wrap animations as separate instruction carrying from/to; renderer applies easing
    [%{type: :animate, easing: a.easing, from: a.from, to: a.to, items: Enum.flat_map(a.items, &compile_item(&1, at, dur, fps, size)), at: at, dur: dur}]
  end

  defp compile_item(other, _at, _dur, _fps, _size) do
    [%{type: :unknown, node: other}]
  end

  defp resolve_font(nil), do: resolve_font(:default)
  defp resolve_font(:default) do
    case System.get_env("MONTAGE_FONT_FILE") do
      nil ->
        Logger.warning("MONTAGE_FONT_FILE not set; falling back to Helvetica")
        "Helvetica"
      path when is_binary(path) and path != "" -> path
    end
  end

  defp resolve_font(font), do: font
end
