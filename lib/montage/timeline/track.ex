defmodule Montage.Timeline.Track do
  @moduledoc """
  Track entity (T019). Holds a sequence of clips or scenes.
  """

  alias Montage.Timeline.Scene

  @type content :: Scene.t() | map()
  @type t :: %__MODULE__{type: :video | :audio | :overlay, clips: [content]}
  defstruct type: :video, clips: []
end
