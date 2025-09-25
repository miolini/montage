defmodule DSLCompilerTickerTest do
  use ExUnit.Case, async: true

  @moduletag :dsl

  test "compiler emits scrolling marquee ticker with loop" do
    ast = %{
      type: :timeline,
      fps: 60,
      duration_s: 4.0,
      scenes: [
        %{type: :scene, at_s: 0, duration_s: 4.0, layers: [
          %{type: :ticker, y: 1000, height: 80, speed_px_s: 240, items: [
            "AAA +1.2%", "BBB -0.7%", "CCC +0.3%"
          ]}
        ]}
      ]
    }

    compiled =
      try do
        apply(Montage.DSL.Compiler, :compile, [ast])
      rescue
        UndefinedFunctionError -> :not_implemented
      end

    case compiled do
      :not_implemented ->
        flunk("Montage.DSL.Compiler.compile/1 not implemented yet")

      %{filtergraph: fg} when is_binary(fg) ->
        assert String.contains?(fg, "drawtext=")
        assert String.contains?(fg, "x=w-mod(t*240\,w)") or String.contains?(fg, "x=mod(-t*240\,w)")
        assert String.contains?(fg, "enable=")

      other ->
        flunk("Unexpected compile result: #{inspect(other)}")
    end
  end
end
