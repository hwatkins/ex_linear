defmodule ExLinear.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_linear,
      version: "0.1.0",
      description: description(),
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      source_url: "https://github.com/hwatkins/ex_linear",
      homepage_url: "https://github.com/hwatkins/ex_linear",
      package: package(),
      deps: deps(),
      aliases: aliases(),
      dialyzer: dialyzer()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:req, "~> 0.5"},
      {:jason, "~> 1.4"},
      {:plug, "~> 1.15", only: :test},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp description do
    "Elixir client library for the Linear GraphQL API."
  end

  defp package do
    [
      files: ~w(lib README.md CHANGELOG.md LICENSE mix.exs .formatter.exs),
      licenses: ["MIT"],
      links: %{
        "GitHub" => "https://github.com/hwatkins/ex_linear"
      }
    ]
  end

  defp aliases do
    [
      {:ci,
       [
         "deps.get",
         "compile --warnings-as-errors",
         "format --check-formatted",
         "cmd MIX_ENV=test mix test",
         "credo --strict",
         "dialyzer"
       ]},
      {:"ci.fast",
       [
         "deps.get",
         "compile --warnings-as-errors",
         "format --check-formatted",
         "cmd MIX_ENV=test mix test",
         "credo --strict"
       ]}
    ]
  end

  defp dialyzer do
    [
      plt_core_path: "priv/plts",
      plt_file: {:no_warn, "priv/plts/dialyzer.plt"},
      plt_add_apps: [:mix],
      ignore_warnings: ".dialyzer_ignore.exs"
    ]
  end
end
