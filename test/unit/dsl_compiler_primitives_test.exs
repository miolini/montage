defmodule DSLCompilerFiltergraphPrimitivesTest do
  use ExUnit.Case, async: true

  @moduletag :dsl

  test "compiler emits primitives: background, rect, text and overlay composition" do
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

      %{instructions: instr} when is_list(instr) ->
        # Expect at least one background fill/rect and one text draw instruction
        kinds = Enum.map(instr, &(&1[:type] || &1.type))
        assert Enum.any?(kinds, &(&1 in [:background, :rect]))
        assert Enum.any?(kinds, &(&1 == :text))
        assert Enum.any?(kinds, &(&1 == :compose or &1 == :overlay))

      other ->
        flunk("Unexpected compile result: #{inspect(other)}")
    end
  end
end
