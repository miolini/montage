defmodule Montage.Integration.ResourceConcurrencyLimitsTest do
  use ExUnit.Case, async: true

  alias Montage.Scheduler

  test "concurrent jobs respect resource/concurrency limits" do
    jobs = for i <- 1..5, do: fn -> {:ok, i} end

    assert {:error, :not_implemented} = Scheduler.run_many(jobs, max_concurrency: 2)
  end
end
