defmodule Montage.Scheduler do
  @moduledoc """
  Scheduler for managing concurrency and resource limits (stub for T014).

  This stub provides an API surface to run multiple jobs with a configurable
  max_concurrency. Implementation will be added in later tasks.
  """

  @type job :: (-> any) | term()
  @type options :: keyword()

  @spec run_many([job], options) :: {:ok, term} | {:error, term}
  def run_many(_jobs, _opts \\ []) do
    {:error, :not_implemented}
  end
end
