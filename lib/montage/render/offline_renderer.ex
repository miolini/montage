defmodule Montage.Render.OfflineRenderer do
  @moduledoc """
  Offline renderer for Montage timelines (stub for T007).

  This stub is added to ensure the test suite compiles. Actual rendering logic will
  be implemented in later tasks and should produce a video file at the given path.
  """

  @type timeline :: map()
  @type path :: Path.t()

  @spec render(timeline, path, keyword) :: {:ok, path} | {:error, term}
  def render(_timeline, _output_path, _opts \\ []) do
    {:error, :not_implemented}
  end
end
