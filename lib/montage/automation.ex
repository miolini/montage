defmodule Montage.Automation do
  @moduledoc """
  Facade for automation providers (stub for T008).

  This stub returns a structured error with recovery guidance until proper
  provider integration is implemented.
  """

  @type provider :: module() | term()
  @type prompt :: term()
  @type scene :: map()

  @spec generate_scenes(provider, prompt) :: {:ok, [scene]} | {:error, {atom(), String.t()}}
  def generate_scenes(_provider, _prompt) do
    {:error, {:not_configured, "Automation provider not configured. Configure a provider and retry."}}
  end
end
