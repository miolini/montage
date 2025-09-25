defmodule Montage.Timeline.Validator do
  @moduledoc """
  Timeline validation utilities.

  Validates structural integrity and temporal constraints:
  - No negative durations
  - No overlaps within the same track
  """

  @type timeline :: map()
  @type error :: String.t()

  @spec validate(timeline) :: :ok | {:error, [error]}
  def validate(%{tracks: tracks}) when is_list(tracks) do
    errors =
      []
      |> Kernel.++(validate_no_negative_durations(tracks))
      |> Kernel.++(validate_no_overlaps(tracks))

    case errors do
      [] -> :ok
      errs -> {:error, errs}
    end
  end

  def validate(_), do: {:error, ["invalid timeline structure"]}

  defp validate_no_negative_durations(tracks) do
    for %{clips: clips} <- tracks, clip <- List.wrap(clips), clip[:duration] && clip[:duration] < 0 do
      "negative duration for clip #{clip[:id] || "?"}"
    end
  end

  defp validate_no_overlaps(tracks) do
    tracks
    |> Enum.flat_map(fn %{clips: clips} ->
      clips = List.wrap(clips)

      clips
      |> Enum.with_index()
      |> Enum.flat_map(fn {a, i} ->
        Enum.reduce(i + 1..(length(clips) - 1), [], fn j, acc ->
          b = Enum.at(clips, j)
          if overlaps?(a, b), do: [{a[:id], b[:id]} | acc], else: acc
        end)
      end)
      |> Enum.uniq()
      |> Enum.map(fn {a, b} -> "overlap between clips #{a || "?"} and #{b || "?"}" end)
    end)
  end

  defp overlaps?(a, b) do
    a_start = a[:start] || 0
    b_start = b[:start] || 0
    a_dur = max(a[:duration] || 0, 0)
    b_dur = max(b[:duration] || 0, 0)

    a_end = a_start + a_dur
    b_end = b_start + b_dur

    a_start < b_end and b_start < a_end
  end
end
