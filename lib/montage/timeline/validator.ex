defmodule Montage.Timeline.Validator do
  @moduledoc """
  Timeline validation utilities (stub).

  Created by T006 to support tests-first. Detailed rules will be implemented in later tasks.
  """

  @type timeline :: map()
  @type error :: String.t()

  @spec validate(timeline) :: :ok | {:error, [error]}
  def validate(_timeline), do: {:error, ["validation not implemented"]}
end
