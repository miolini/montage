defmodule Montage.DSL.Compiler do
  @moduledoc """
  Compiler from Montage.DSL AST maps to 2D drawing instruction lists.
  """

  require Logger

  @type instruction :: map()

  @spec compile(map()) :: %{instructions: [instruction()], fps: pos_integer(), size: {pos_integer(), pos_integer()}, duration_frames: non_neg_integer() | :infinity}
  def compile(%{type: :timeline, fps: fps} = tl) do
    size = {tl[:width] || 1920, tl[:height] || 1080}
    duration_frames =
      cond do
        tl[:duration_frames] == :infinity -> :infinity
        tl[:duration_s] == :infinity -> :infinity
        is_integer(tl[:duration_frames]) -> tl[:duration_frames]
        is_number(tl[:duration_s]) -> round(tl[:duration_s] * fps)
        true -> :infinity
      end

    instructions =
      (tl[:scenes] || [])
      |> Enum.flat_map(&compile_scene(&1, fps, size))

    %{instructions: instructions, fps: fps, size: size, duration_frames: duration_frames}
  end

  defp compile_scene(%{type: :scene} = scene, fps, size) do
    at = scene[:at_frame] || round((scene[:at_s] || 0) * fps)
    dur =
      cond do
        scene[:duration_frames] == :infinity -> :infinity
        scene[:duration_s] == :infinity -> :infinity
        is_integer(scene[:duration_frames]) -> scene[:duration_frames]
        is_number(scene[:duration_s]) -> round(scene[:duration_s] * fps)
        true -> :infinity
      end

    base_instr =
      (scene[:layers] || [])
      |> List.wrap()
      |> Enum.flat_map(&compile_layer(&1, at, dur, fps, size))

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

  defp compile_item(%{type: :text} = t, at, dur, _fps, {_w, _h}) do
    font = resolve_font(t[:font])
    align = t[:align] || :left

    xopt =
      case align do
        :center -> %{x_expr: "(w-text_w)/2"}
        :right -> %{x_expr: "w-#{t[:x] || 0}-text_w"}
        _ -> %{x: t[:x] || 0}
      end

    inst =
      %{
        type: :text,
        text: t[:text],
        font: font,
        size: t[:size] || 48,
        color: t[:color] || "white",
        y: t[:y] || 0,
        align: align,
        shadow: Map.get(t, :shadow, true),
        box: Map.get(t, :box, false),
        at: at,
        dur: dur
      }
      |> Map.merge(xopt)

    [inst]
  end

  defp compile_item(%{type: :ticker} = tk, at, dur, fps, {w, _h}) do
    speed = tk.speed_px_s
    x_offset = tk[:x_offset] || tk[:offset_px] || 0
    color = tk[:color]
    box = tk[:box]
    [%{
      type: :animated_text,
      mode: :ticker,
      y: tk.y,
      height: tk.height,
      speed_px_s: speed,
      width: w,
      items: tk.items,
      x_offset: x_offset,
      color: color,
      box: box,
      at: at,
      dur: dur,
      fps: fps
    }]
  end

  defp compile_item(%{type: :animate} = a, at, dur, fps, size) do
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
