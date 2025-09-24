defmodule Montage.Integration.AIProviderFallbackTest do
  use ExUnit.Case, async: true

  alias Montage.Automation

  test "automation provider failure surfaces clear error and recovery guidance" do
    assert {:error, {reason, msg}} = Automation.generate_scenes(:dummy, %{prompt: "Generate intro"})
    assert reason in [:not_configured, :unavailable]
    assert is_binary(msg)
    assert String.length(msg) > 0
  end
end
