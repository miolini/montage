defmodule Montage.Timeline.Overlay do
  @moduledoc """
  Overlay entity (T019). Visual overlay elements (e.g., text, images).
  """

  @type t :: %__MODULE__{id: String.t(), start: non_neg_integer, duration: non_neg_integer, kind: atom(), params: map()}
  defstruct id: "", start: 0, duration: 0, kind: :text, params: %{}
end
