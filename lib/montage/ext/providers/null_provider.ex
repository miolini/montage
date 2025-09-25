defmodule Montage.Ext.Providers.NullProvider do
  @moduledoc """
  Null automation provider adapter (T025).

  Implements the AutomationProvider behaviour and always returns a structured
  error indicating no provider is configured. Useful as a safe default/fallback.
  """

  @behaviour Montage.Ext.AutomationProvider

  @impl true
  @spec generate(term(), map()) :: {:ok, list()} | {:error, {:not_configured | :unavailable, String.t()}}
  def generate(_prompt, _opts \\ %{}) do
    {:error, {:not_configured, "Automation provider not configured. Set up a provider to enable generation."}}
  end
end
