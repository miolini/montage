defmodule Montage.DSL do
  @moduledoc """
  Elixir macro-based DSL for authoring Montage timelines.

  Provides macros:
  - timeline/2, scene/2, layer/2, text/2, rect/2, ticker/2, animate/2

  These macros build plain Elixir maps that can be normalized and compiled.
  """

  alias Montage.DSL.AST

  defmacro timeline(opts, do: block) do
    quote do
      %{
        type: :timeline,
        fps: unquote(Keyword.get(opts, :fps, 60)),
        duration_s: unquote(Keyword.get(opts, :duration_s, 0)),
        scenes: List.wrap(unquote(block)) |> List.flatten()
      }
      |> AST.normalize()
    end
  end

  defmacro scene(opts, do: block) do
    quote do
      %{
        type: :scene,
        at_s: unquote(Keyword.get(opts, :at_s, 0)),
        duration_s: unquote(Keyword.get(opts, :duration_s, 0)),
        layers: List.wrap(unquote(block)) |> List.flatten()
      }
    end
  end

  defmacro layer(opts, do: block) do
    quote do
      %{
        type: :layer,
        name: unquote(Keyword.get(opts, :name, nil)),
        items: List.wrap(unquote(block)) |> List.flatten()
      }
    end
  end

  defmacro text(opts) do
    quote do
      %{
        type: :text,
        x: unquote(Keyword.get(opts, :x, 0)),
        y: unquote(Keyword.get(opts, :y, 0)),
        text: unquote(Keyword.get(opts, :text, "")),
        font: unquote(Keyword.get(opts, :font, :default)),
        size: unquote(Keyword.get(opts, :size, 32)),
        color: unquote(Keyword.get(opts, :color, "white"))
      }
    end
  end

  defmacro rect(opts) do
    quote do
      %{
        type: :rect,
        x: unquote(Keyword.get(opts, :x, 0)),
        y: unquote(Keyword.get(opts, :y, 0)),
        w: unquote(Keyword.get(opts, :w, 0)),
        h: unquote(Keyword.get(opts, :h, 0)),
        color: unquote(Keyword.get(opts, :color, "black"))
      }
    end
  end

  defmacro ticker(opts) do
    quote do
      %{
        type: :ticker,
        y: unquote(Keyword.get(opts, :y, 0)),
        height: unquote(Keyword.get(opts, :height, 64)),
        speed_px_s: unquote(Keyword.get(opts, :speed_px_s, 120)),
        items: unquote(Keyword.get(opts, :items, []))
      }
    end
  end

  defmacro animate(opts, do: block) do
    quote do
      %{
        type: :animate,
        easing: unquote(Keyword.get(opts, :easing, :linear)),
        from: unquote(Keyword.get(opts, :from, %{})),
        to: unquote(Keyword.get(opts, :to, %{})),
        items: List.wrap(unquote(block)) |> List.flatten()
      }
    end
  end
end
