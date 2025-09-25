defmodule Montage.Render.Retry do
  @moduledoc """
  Graceful retry helper for render jobs.

  Provides an exponential backoff with jitter and retryable/fatal classification.

  Usage:
      fun = fn -> maybe_transient_operation() end
      Montage.Render.Retry.with_retries(fun, retries: 2, base_delay_ms: 200)

  Options:
  - :retries          Number of retries after the first attempt (default 0)
  - :max_attempts     Total attempts including the first (overrides :retries)
  - :base_delay_ms    Base delay in milliseconds for backoff (default 100)
  - :max_delay_ms     Max delay cap in milliseconds (default 2_000)
  - :jitter           Jitter factor 0.0..1.0 (default 0.2)
  - :classify         (reason -> :retryable | :fatal) (default: built-in)
  - :on_retry         (attempt, reason, delay_ms -> any) callback (optional)
  - :sleep_fn         (ms -> any) sleep function (default &Process.sleep/1)

  The function may return {:ok, value} or {:error, reason} and may also raise.
  Exceptions are treated as {:error, reason} using Exception.message/1.
  """

  @type retry_result :: {:ok, any} | {:error, term}
  @type classify_fun :: (term -> :retryable | :fatal)

  @spec with_retries((-> retry_result | any), keyword) :: retry_result
  def with_retries(fun, opts \\ []) when is_function(fun, 0) do
    retries = Keyword.get(opts, :retries)
    max_attempts = Keyword.get(opts, :max_attempts, (if is_integer(retries), do: retries + 1, else: 1))
    base = Keyword.get(opts, :base_delay_ms, 100)
    maxd = Keyword.get(opts, :max_delay_ms, 2_000)
    jitter = Keyword.get(opts, :jitter, 0.2)
    classify = Keyword.get(opts, :classify, &default_classify/1)
    on_retry = Keyword.get(opts, :on_retry)
    sleep_fn = Keyword.get(opts, :sleep_fn, &Process.sleep/1)

    do_attempt(fun, 0, max_attempts, base, maxd, jitter, classify, on_retry, sleep_fn)
  end

  defp do_attempt(fun, attempt, max_attempts, base, maxd, jitter, classify, on_retry, sleep_fn) do
    result =
      try do
        case fun.() do
          {:ok, _} = ok -> ok
          {:error, reason} -> {:error, reason}
          other -> {:ok, other}
        end
      rescue
        e -> {:error, Exception.message(e)}
      end

    case result do
      {:ok, _} -> result
      {:error, reason} ->
        case classify.(reason) do
          :fatal -> {:error, reason}
          :retryable ->
            if attempt < max_attempts - 1 do
              delay = backoff_delay(attempt, base, maxd, jitter)
              if is_function(on_retry, 3), do: on_retry.(attempt, reason, delay)
              sleep_fn.(delay)
              do_attempt(fun, attempt + 1, max_attempts, base, maxd, jitter, classify, on_retry, sleep_fn)
            else
              {:error, reason}
            end
        end
    end
  end

  @doc """
  Default classifier: marks common transient issues as :retryable.
  - atoms: :transient, :timeout, :econnreset, :econnrefused
  - strings containing "transient" or "timeout"
  Everything else is :fatal.
  """
  @spec default_classify(term) :: :retryable | :fatal
  def default_classify(:transient), do: :retryable
  def default_classify(:timeout), do: :retryable
  def default_classify(:econnreset), do: :retryable
  def default_classify(:econnrefused), do: :retryable
  def default_classify(reason) when is_binary(reason) do
    r = String.downcase(reason)
    cond do
      String.contains?(r, "transient") -> :retryable
      String.contains?(r, "timeout") -> :retryable
      true -> :fatal
    end
  end
  def default_classify(_), do: :fatal

  @doc """
  Compute exponential backoff delay with jitter.
  delay = min(maxd, base * 2^attempt) then apply +/- jitter.
  """
  @spec backoff_delay(non_neg_integer, pos_integer, pos_integer, float) :: non_neg_integer
  def backoff_delay(attempt, base, maxd, jitter) do
    pow = :math.pow(2, attempt) |> trunc()
    base_delay = base * pow
    capped = min(base_delay, maxd)
    j = :rand.uniform() * jitter * capped
    # randomly +/- jitter
    delta = if :rand.uniform() < 0.5, do: -j, else: j
    max(0, round(capped + delta))
  end
end
