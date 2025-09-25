defmodule Montage.DSL.AST do
  @moduledoc """
  AST structs and normalization utilities for the Montage DSL.
  """

  @type seconds :: number()
  @type frames :: non_neg_integer()

  @doc """
  Normalize a timeline map into frame-based fields.

  Expected input (minimal):
  %{
    type: :timeline,
    fps: pos_integer(),
    duration_s: seconds(),
    scenes: [
      %{type: :scene, at_s: seconds(), duration_s: seconds(), layers: list()}
    ]
  }
  """
  @spec normalize(map()) :: map()
  def normalize(%{type: :timeline, fps: fps, duration_s: dur_s, scenes: scenes} = tl)
      when is_integer(fps) and fps > 0 do
    duration_frames = round(dur_s * fps)

    norm_scenes =
      Enum.map(scenes, fn scene ->
        at_s = scene[:at_s] || scene[:at] || 0
        duration_s = scene[:duration_s] || scene[:duration] || 0
        at_frame = round(at_s * fps)
        duration_frames = round(duration_s * fps)
        scene
        |> Map.put(:at_frame, at_frame)
        |> Map.put(:duration_frames, duration_frames)
      end)

    tl
    |> Map.put(:duration_frames, duration_frames)
    |> Map.put(:scenes, norm_scenes)
  end

  def normalize(other), do: other
end
