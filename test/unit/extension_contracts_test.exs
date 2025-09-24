defmodule Montage.Unit.ExtensionContractsTest do
  use ExUnit.Case, async: true

  test "behaviours exist for extension contracts" do
    assert Code.ensure_loaded?(Montage.Ext.Extension)
    assert Code.ensure_loaded?(Montage.Ext.AutomationProvider)
    assert Code.ensure_loaded?(Montage.Ext.IngestSource)
    assert Code.ensure_loaded?(Montage.Ext.OutputProfile)
  end
end
