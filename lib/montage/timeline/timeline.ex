defmodule Montage.Timeline.Timeline do
  @moduledoc """
  Timeline root entity (T019).

  Represents a composition of tracks, scenes, transitions, and overlays over time.
  This is a minimal data model stub to support further implementation.
  """

  @typedoc "Frames per second"
  @type fps :: pos_integer()

  @typedoc "Timeline struct"
  @type t :: %__MODULE__{
          fps: fps,
          tracks: [Montage.Timeline.Track.t()],
          duration: nil | non_neg_integer,
          metadata: map()
        }

  defstruct fps: 30,
            tracks: [],
            duration: nil,
            metadata: %{}
end
