defmodule Montage.DSL do
  @moduledoc """
  Declarative DSL macros for authoring Montage timelines, scenes, and layers.

  Macros provided:
  - timeline/2, scene/2, layer/2
  - rect/1, text/1, ticker/1
  - animate/1 (and animate/2 for grouping)

  Macros produce plain Elixir maps/struct-like shapes compatible with
  `Montage.DSL.AST.normalize/1` and the compiler. They do NOT normalize automatically.
  """

  # Helpers
  defp flatten_list(body) do
    quote do
      case unquote(body) do
        nil -> []
        list when is_list(list) -> List.flatten(list)
        item -> [item]
      end
    end
  end

  # timeline/2 and timeline/1
  defmacro timeline(opts, do: body) do
    scenes_quoted = flatten_list(body)

    quote do
      opts = unquote(opts)
      %{
        type: :timeline,
        fps: Keyword.get(opts, :fps, 60),
        width: Keyword.get(opts, :width),
        height: Keyword.get(opts, :height),
        duration_s: Keyword.get(opts, :duration_s, 0),
        scenes: unquote(scenes_quoted)
      }
    end
  end

  defmacro timeline(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :timeline,
        fps: Keyword.get(opts, :fps, 60),
        width: Keyword.get(opts, :width),
        height: Keyword.get(opts, :height),
        duration_s: Keyword.get(opts, :duration_s, 0),
        scenes: []
      }
    end
  end

  # scene/2
  defmacro scene(opts, do: body) do
    layers_quoted = flatten_list(body)

    quote do
      opts = unquote(opts)
      %{
        type: :scene,
        at_s: Keyword.get(opts, :at_s, Keyword.get(opts, :at, 0)),
        duration_s: Keyword.get(opts, :duration_s, Keyword.get(opts, :duration, 0)),
        layers: unquote(layers_quoted)
      }
    end
  end

  # layer/2 (grouping helper)
  defmacro layer(_opts \\ [], do: body) do
    flatten_list(body)
  end

  # rect/1
  defmacro rect(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :rect,
        x: Keyword.get(opts, :x, 0),
        y: Keyword.get(opts, :y, 0),
        w: Keyword.get(opts, :w, Keyword.get(opts, :width, 0)),
        h: Keyword.get(opts, :h, Keyword.get(opts, :height, 0)),
        color: Keyword.get(opts, :color, "white"),
        alpha: Keyword.get(opts, :alpha, 1.0)
      }
    end
  end

  # text/1
  defmacro text(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :text,
        x: Keyword.get(opts, :x, 0),
        y: Keyword.get(opts, :y, 0),
        text: Keyword.get(opts, :text, ""),
        font: Keyword.get(opts, :font, :default),
        size: Keyword.get(opts, :size, 48),
        color: Keyword.get(opts, :color, "white"),
        align: Keyword.get(opts, :align, :center)
      }
    end
  end

  # ticker/1
  defmacro ticker(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :ticker,
        y: Keyword.get(opts, :y, 0),
        height: Keyword.get(opts, :height, 64),
        speed_px_s: Keyword.get(opts, :speed_px_s, Keyword.get(opts, :speed, 200)),
        items: Keyword.get(opts, :items, [])
      }
    end
  end

  # animate/1 (property animation)
  defmacro animate(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :animate,
        target: Keyword.get(opts, :target),
        property: Keyword.get(opts, :property),
        from: Keyword.get(opts, :from),
        to: Keyword.get(opts, :to),
        at_s: Keyword.get(opts, :at_s, Keyword.get(opts, :at, 0)),
        duration_s: Keyword.get(opts, :duration_s, Keyword.get(opts, :duration, 0)),
        easing: Keyword.get(opts, :easing, :linear)
      }
    end
  end

  # animate/2 (grouping)
  defmacro animate(opts, do: body) do
    items_quoted = flatten_list(body)

    quote do
      opts = unquote(opts)
      %{
        type: :animate,
        easing: Keyword.get(opts, :easing, :linear),
        items: unquote(items_quoted)
      }
    end
  end

  # poly/1 — filled polygon
  defmacro poly(opts) do
    quote do
      opts = unquote(opts)
      %{
        type: :poly,
        points: Keyword.get(opts, :points, []),
        color: Keyword.get(opts, :color, "white")
      }
    end
  end
end
