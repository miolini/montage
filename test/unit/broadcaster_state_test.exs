defmodule Montage.Unit.BroadcasterStateTest do
  use ExUnit.Case, async: true

  alias Montage.Live.Broadcaster

  test "start scalable returns not_implemented by default; dry_run returns session" do
    assert {:error, :not_implemented} = Broadcaster.start(:scalable, output: "/tmp/out")

    assert {:ok, session} = Broadcaster.start(:scalable, output: "/tmp/out", dry_run: true)
    assert session[:profile] == :scalable
    assert session[:meta][:status] == :running
  end

  test "start low_latency returns not_implemented by default; dry_run returns session" do
    assert {:error, :not_implemented} = Broadcaster.start(:low_latency, endpoint: "rtp://127.0.0.1:5004")

    assert {:ok, session} = Broadcaster.start(:low_latency, endpoint: "rtp://127.0.0.1:5004", dry_run: true)
    assert session[:profile] == :low_latency
  end

  test "stop returns :ok" do
    {:ok, session} = Broadcaster.start(:scalable, output: "/tmp/out", dry_run: true)
    assert :ok = Broadcaster.stop(session)
  end
end
