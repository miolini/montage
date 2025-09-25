defmodule Montage.Scheduler do
  @moduledoc """
  Scheduler for managing concurrency and resource limits.

  Provides a simple API to execute a list of jobs with a configurable
  max_concurrency, leveraging Task.async_stream to bound parallelism.

  Options:
  - :max_concurrency (default: System.schedulers_online())
  - :timeout (default: :infinity)
  - :fail_fast (default: false) — if any job errors, return {:error, {:job_failed, index}}

  Each result entry is either {:ok, value} or {:error, reason}, preserving input order.
  """

  @type job :: (-> any) | {module(), atom(), [term()]}
  @type options :: keyword()

  @spec run_many([job], options) :: {:ok, [{:ok, any} | {:error, term}]} | {:error, term}
  def run_many(jobs, opts \\ []) when is_list(jobs) do
    max = Keyword.get(opts, :max_concurrency, System.schedulers_online())
    timeout = Keyword.get(opts, :timeout, :infinity)
    fail_fast? = Keyword.get(opts, :fail_fast, false)

    results =
      jobs
      |> Task.async_stream(&exec_job/1, max_concurrency: max, timeout: timeout, ordered: true)
      |> Enum.map(fn
        {:ok, v} -> {:ok, v}
        {:exit, reason} -> {:error, reason}
      end)

    if fail_fast? do
      case Enum.find_index(results, &match?({:error, _}, &1)) do
        nil -> {:ok, results}
        idx -> {:error, {:job_failed, idx}}
      end
    else
      {:ok, results}
    end
  end

  defp exec_job(fun) when is_function(fun, 0), do: fun.()

  defp exec_job({m, f, a}) when is_atom(m) and is_atom(f) and is_list(a) do
    apply(m, f, a)
  end

  defp exec_job(other) do
    raise ArgumentError, "Invalid job entry: #{inspect(other)}"
  end
end
