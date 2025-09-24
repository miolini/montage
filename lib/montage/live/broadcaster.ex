defmodule Montage.Live.Broadcaster do
  @moduledoc """
  Live broadcaster core (stub for T009).

  This stub exists to support tests-first. Actual live pipeline and metrics
  reporting will be implemented in later tasks with pluggable profiles.
  """

  @type profile :: :scalable | :low_latency | module()
  @type options :: keyword()

  @doc """
  Starts a live broadcast with the given profile.

  Returns {:ok, session_id} when implemented. For now, returns an error to drive
  implementation.
  """
  @spec start(profile, options) :: {:ok, term} | {:error, term}
  def start(_profile, _opts \\ []) do
    {:error, :not_implemented}
  end
end
