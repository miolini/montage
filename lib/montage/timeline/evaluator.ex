defmodule Montage.Timeline.Evaluator do
  @moduledoc """
  Deterministic frame evaluation for Montage timelines.

  Minimal implementation returns a stable frame map including frame index and
  IDs of clips visible at that frame, computed deterministically from input.
  """

  @type timeline :: map()
  @type frame :: %{index: non_neg_integer(), clip_ids: [String.t()]}

  @spec frame_at(timeline, non_neg_integer(), keyword) :: {:ok, frame} | {:error, term}
  def frame_at(timeline, frame_index, opts \\ [])
  def frame_at(%{tracks: tracks} = _timeline, frame_index, _opts) when is_list(tracks) and frame_index >= 0 do
    clip_ids =
      tracks
      |> Enum.flat_map(fn %{clips: clips} -> List.wrap(clips) end)
      |> Enum.filter(&visible_at?(&1, frame_index))
      |> Enum.map(&to_string(&1[:id] || ""))
      |> Enum.sort()

    {:ok, %{index: frame_index, clip_ids: clip_ids}}
  end

  def frame_at(_, _, _), do: {:error, :invalid_timeline}

  defp visible_at?(clip, frame_index) do
    start = clip[:start] || 0
    dur = max(clip[:duration] || 0, 0)
    frame_index >= start and frame_index < start + dur
  end
end
