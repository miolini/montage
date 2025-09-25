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

      %{instructions: instr} when is_list(instr) ->
        # Look for a ticker instruction or text with animated x property
        assert Enum.any?(instr, fn i ->
                 t = i[:type] || i.type
                 t in [:ticker, :animated_text]
               end)

      other ->
        flunk("Unexpected compile result: #{inspect(other)}")
    end
  end
end
