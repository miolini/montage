defmodule Montage.Timeline.Transition do
  @moduledoc """
  Transition entity (T019). Temporal transformation joining segments.
  """

  @type t :: %__MODULE__{kind: atom(), start: non_neg_integer, duration: non_neg_integer, params: map()}
  defstruct kind: :crossfade, start: 0, duration: 0, params: %{}
end
