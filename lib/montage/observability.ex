defmodule Montage.Observability do
  @moduledoc """
  Lightweight observability API for events, progress, and metrics.

  Features:
  - In-process pub/sub without external deps (uses ETS)
  - Topics are arbitrary terms (atoms, strings, tuples)
  - Helper emitters for progress and metrics

  Messages delivered to subscribers have the shape:
      {:montage_event, topic, payload, metadata}

  Example:
      iex> Montage.Observability.subscribe(:metrics)
      :ok
      iex> Montage.Observability.emit(:metrics, %{ok: true})
      :ok
      iex> receive do
      ...>   {:montage_event, :metrics, payload, _meta} -> payload
      ...> after 0 -> :no_msg
      ...> end
      %{ok: true}
  """

  @table :montage_observability_subs

  @type topic :: term()
  @type payload :: term()
  @type metadata :: map()

  @doc """
  Subscribe the current (or given) process to a topic.
  """
  @spec subscribe(topic, pid | nil) :: :ok
  def subscribe(topic, pid \\ self()) do
    ensure_table()
    true = :ets.insert(@table, {topic, pid})
    :ok
  end

  @doc """
  Unsubscribe the current (or given) process from a topic.
  """
  @spec unsubscribe(topic, pid | nil) :: :ok
  def unsubscribe(topic, pid \\ self()) do
    ensure_table()
    :ets.match_delete(@table, {topic, pid})
    :ok
  end

  @doc """
  Emit an event to all subscribers of the topic.
  """
  @spec emit(topic, payload, metadata) :: :ok
  def emit(topic, payload, metadata \\ %{}) when is_map(metadata) do
    ensure_table()

    @table
    |> :ets.lookup(topic)
    |> Enum.map(fn {^topic, pid} -> pid end)
    |> Enum.uniq()
    |> Enum.each(fn pid ->
      if Process.alive?(pid) do
        send(pid, {:montage_event, topic, payload, metadata})
      else
        # clean up stale subscription
        :ets.match_delete(@table, {topic, pid})
      end
    end)

    :ok
  end

  @doc """
  Alias for emit/3.
  """
  @spec broadcast(topic, payload, metadata) :: :ok
  def broadcast(topic, payload, metadata \\ %{}), do: emit(topic, payload, metadata)

  @doc """
  Report progress for a session.
  Emits on topic {:progress, session_id} with payload %{current, total, percent}.
  """
  @spec track_progress(term, non_neg_integer, non_neg_integer, metadata) :: :ok
  def track_progress(session_id, current, total, extra_meta \\ %{})
      when is_integer(current) and is_integer(total) and current >= 0 and total >= 0 do
    percent =
      cond do
        total == 0 -> 0.0
        true ->
          p = current / total
          p |> max(0.0) |> min(1.0)
      end

    payload = %{session_id: session_id, current: current, total: total, percent: percent}
    emit({:progress, session_id}, payload, Map.new(extra_meta))
  end

  @doc """
  Report arbitrary metrics map for a session.
  Emits on topic {:metrics, session_id} with payload %{session_id, metrics}.
  """
  @spec report_metrics(term, map, metadata) :: :ok
  def report_metrics(session_id, metrics, extra_meta \\ %{}) when is_map(metrics) do
    payload = %{session_id: session_id, metrics: metrics}
    emit({:metrics, session_id}, payload, Map.new(extra_meta))
  end

  @doc """
  List subscriber PIDs for a topic.
  """
  @spec subscribers(topic) :: [pid]
  def subscribers(topic) do
    ensure_table()

    @table
    |> :ets.lookup(topic)
    |> Enum.map(fn {^topic, pid} -> pid end)
    |> Enum.uniq()
  end

  @doc """
  Prune dead subscriber PIDs from the table (all topics).
  """
  @spec prune() :: :ok
  def prune do
    ensure_table()

    @table
    |> :ets.tab2list()
    |> Enum.each(fn {topic, pid} ->
      unless Process.alive?(pid) do
        :ets.match_delete(@table, {topic, pid})
      end
    end)

    :ok
  end

  defp ensure_table do
    case :ets.whereis(@table) do
      :undefined -> :ets.new(@table, [:named_table, :public, :bag, read_concurrency: true])
      _tid -> :ok
    end
  end
end
