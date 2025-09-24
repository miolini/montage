defmodule Montage.Integration.LiveBroadcastLLProfileTest do
  use ExUnit.Case, async: true

  alias Montage.Live.Broadcaster

  test "start live broadcast with ultra-low-latency profile reports end-to-end latency" do
    # Future: should start a low-latency stream (e.g., RTP/WebRTC) and report E2E latency.
    # For now, drive implementation with a not_implemented error.
    assert {:error, :not_implemented} = Broadcaster.start(:low_latency, latency_target_ms: 500)
  end
end
