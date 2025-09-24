defmodule Montage.Timeline.Evaluator do
  @moduledoc """
  Deterministic frame evaluation for Montage timelines (stub for T015).

  This stub exists to support tests-first. Actual frame computation will be
  implemented in later tasks and must be deterministic for identical inputs.
  """

  @type timeline :: map()
  @type frame :: map()

  @spec frame_at(timeline, non_neg_integer(), keyword) :: {:ok, frame} | {:error, term}
  def frame_at(_timeline, _frame_index, _opts \\ []) do
    {:error, :not_implemented}
  end
end
