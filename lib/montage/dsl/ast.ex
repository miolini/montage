defmodule Montage.DSL.AST do
  @moduledoc """
  AST structs and normalization utilities for the Montage DSL.

  This module defines data structures for timelines, scenes, and layer primitives,
  and exposes `normalize/1` to convert second-based timing into a frame-based timebase
  suitable for downstream compilation and rendering.
  """

  # Top-level timeline structure
  defmodule Timeline do
    @moduledoc false
    defstruct [
      :fps,
      :width,
      :height,
      :duration_s,
      :duration_frames,
      scenes: []
    ]

    @type t :: %__MODULE__{
            fps: pos_integer(),
            width: pos_integer() | nil,
            height: pos_integer() | nil,
            duration_s: number() | nil,
            duration_frames: non_neg_integer() | nil,
            scenes: [Montage.DSL.AST.Scene.t()]
          }
  end

  # Scene structure
  defmodule Scene do
    @moduledoc false
    defstruct [
      :at_s,
      :duration_s,
      :at_frame,
      :duration_frames,
      layers: []
    ]

    @type t :: %__MODULE__{
            at_s: number() | nil,
            duration_s: number() | nil,
            at_frame: non_neg_integer() | nil,
            duration_frames: non_neg_integer() | nil,
            layers: [Montage.DSL.AST.layer()]
          }
  end

  # Layer primitives
  defmodule Rect do
    @moduledoc false
    defstruct [:x, :y, :w, :h, :color, alpha: 1.0]
    @type t :: %__MODULE__{x: number(), y: number(), w: number(), h: number(), color: any(), alpha: number()}
  end

  defmodule Text do
    @moduledoc false
    defstruct [:x, :y, :text, :font, :size, :color, align: :center]
    @type t :: %__MODULE__{x: number(), y: number(), text: binary(), font: any(), size: number(), color: any(), align: atom()}
  end

  defmodule Ticker do
    @moduledoc false
    defstruct [y: 0, height: 64, speed_px_s: 200, items: []]
    @type t :: %__MODULE__{y: number(), height: number(), speed_px_s: number(), items: [binary()]}
  end

  defmodule Animate do
    @moduledoc false
    defstruct [:target, :property, :from, :to, :at_s, :duration_s, easing: :linear]

    @type t :: %__MODULE__{
            target: any(),
            property: atom(),
            from: any(),
            to: any(),
            at_s: number(),
            duration_s: number(),
            easing: atom()
          }
  end

  @typedoc "Layer union type"
  @type layer :: Rect.t() | Text.t() | Ticker.t() | Animate.t()

  @doc """
  Normalize a timeline AST/map into frame-based timebase.

  Accepts either:
  - Raw maps using keys like `:type, :fps, :duration_s, :scenes` with scene maps containing `:at_s, :duration_s`
  - `%Timeline{}`/`%Scene{}` structs

  Returns a map with at least keys:
  - `:fps`
  - `:duration_frames`
  - `:scenes` (list of maps with `:at_frame` and `:duration_frames`)
  """
  @spec normalize(map() | Timeline.t()) :: map()
  def normalize(%Timeline{} = tl) do
    %Timeline{fps: fps, duration_s: duration_s, scenes: scenes} = tl
    fps = fps || 30
    norm_scenes = Enum.map(scenes || [], &normalize_scene(&1, fps))

    duration_frames =
      cond do
        is_number(duration_s) -> round(duration_s * fps)
        true -> infer_frames_from_scenes(norm_scenes)
      end

    %{
      fps: fps,
      duration_frames: duration_frames,
      scenes: norm_scenes
    }
  end

  def normalize(%{type: :timeline} = tl) do
    fps = tl[:fps] || 30
    duration_s = tl[:duration_s]

    norm_scenes =
      tl
      |> Map.get(:scenes, [])
      |> Enum.map(fn
        %Scene{} = s -> normalize_scene(s, fps)
        %{type: :scene} = s -> normalize_scene(s, fps)
        other when is_map(other) -> normalize_scene(%{type: :scene} |> Map.merge(other), fps)
      end)

    duration_frames =
      cond do
        is_number(duration_s) -> round(duration_s * fps)
        true -> infer_frames_from_scenes(norm_scenes)
      end

    %{
      fps: fps,
      duration_frames: duration_frames,
      scenes: norm_scenes
    }
  end

  def normalize(other) when is_map(other) do
    # Fallback: attempt to treat as timeline-like map
    normalize(Map.put(other, :type, :timeline))
  end

  defp normalize_scene(%Scene{} = s, fps) do
    at_s = s.at_s || 0
    duration_s = s.duration_s || 0
    %{at_frame: round(at_s * fps), duration_frames: round(duration_s * fps)}
  end

  defp normalize_scene(%{type: :scene} = s, fps) do
    at_s = s[:at_s] || 0
    duration_s = s[:duration_s] || 0
    %{at_frame: round(at_s * fps), duration_frames: round(duration_s * fps)}
  end

  defp infer_frames_from_scenes(scenes) do
    scenes
    |> Enum.map(fn %{at_frame: at, duration_frames: d} -> at + d end)
    |> Enum.max(fn -> 0 end)
  end
end
