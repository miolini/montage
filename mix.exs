defmodule Montage.MixProject do
  use Mix.Project

  def project do
    [
      app: :montage,
      version: "0.1.0",
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      preferred_cli_env: [
        credo: :test,
        "credo.fix": :test,
        dialyzer: :test,
        "test.ci": :test,
        check: :test
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:canvas_craft, "~> 0.2.0"}
    ]
  end

  defp aliases do
    [
      check: [
        "format --check-formatted",
        "credo --strict",
        "dialyzer",
        "test"
      ],
      "test.ci": [
        "test --warnings-as-errors"
      ]
    ]
  end
end
