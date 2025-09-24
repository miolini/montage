defmodule Montage.Integration.MontageNewGeneratesProjectTest do
  use ExUnit.Case, async: false

  @proj_path "/tmp/montage_proj"

  setup do
    File.rm_rf!(@proj_path)
    :ok
  end

  test "mix montage.new creates a template project scaffold" do
    # When: run the CLI task to create a new project from a basic template
    Mix.Task.clear()
    Mix.Task.rerun("montage.new", [@proj_path, "--template", "basic"])

    # Then: a new project directory exists with an Elixir project scaffold
    assert File.dir?(@proj_path), "expected project directory to be created"
    assert File.exists?(Path.join(@proj_path, "mix.exs")), "expected mix.exs in new project"
  end
end
