defmodule Montage.Live.Broadcaster do
  @moduledoc """
  Live broadcaster core.

  Minimal skeleton with pluggable profiles. By default returns :not_implemented
  to satisfy current tests; when `dry_run: true` is passed, it starts a dummy
  session to enable incremental development.
  """

  @type profile :: :scalable | :low_latency | module()
  @type options :: keyword()
  @type session :: %{id: reference(), profile: profile(), started_at: integer(), meta: map()}

  @spec start(profile, options) :: {:ok, session} | {:error, term}
  def start(profile, opts \\ []) do
    if Keyword.get(opts, :dry_run, false) do
      {:ok,
       %{
         id: make_ref(),
         profile: profile,
         started_at: System.system_time(:millisecond),
         meta: %{status: :running}
       }}
    else
      {:error, :not_implemented}
    end
  end

  @spec stop(session) :: :ok
  def stop(_session), do: :ok
end
