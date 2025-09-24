defmodule Montage.Integration.IngestExtensionSourceTest do
  use ExUnit.Case, async: true

  alias Montage.Ext.Ingest

  test "ingest extension (e.g., RTMP) exposes source to timeline" do
    # Future: should attach an ingest source and make it available to a track.
    # For now, ensure the facade exists and returns a not_implemented error.
    assert {:error, :not_implemented} = Ingest.attach_source(:rtmp, %{url: "rtmp://example/live/stream"})
  end
end
