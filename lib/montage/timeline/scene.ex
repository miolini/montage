defmodule Montage.Timeline.Scene do
  @moduledoc """
  Scene entity (T019). A reusable block of content with parameters.
  """

  @type t :: %__MODULE__{id: String.t(), start: non_neg_integer, duration: non_neg_integer, params: map()}
  defstruct id: "", start: 0, duration: 0, params: %{}
end
