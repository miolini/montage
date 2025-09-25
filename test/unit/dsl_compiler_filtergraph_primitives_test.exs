defmodule DSLCompilerFiltergraphPrimitivesTest do
  use ExUnit.Case, async: true

  @moduletag :dsl

  test "compiler emits color, drawbox, drawtext and overlay chains" do
    ast = %{
      type: :timeline,
      fps: 60,
      duration_s: 2.0,
      scenes: [
        %{type: :scene, at_s: 0, duration_s: 2.0, layers: [
          %{type: :rect, x: 0, y: 0, w: 1920, h: 1080, color: "black"},
          %{type: :text, x: 960, y: 100, text: "HEADLINE", font: :default, size: 64, color: "white"}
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
        assert String.contains?(fg, "color=")
        assert String.contains?(fg, "drawbox=")
        assert String.contains?(fg, "drawtext=")
        assert String.contains?(fg, "overlay=")

      other ->
        flunk("Unexpected compile result: #{inspect(other)}")
    end
  end
end
