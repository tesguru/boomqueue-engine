defmodule BoomqueueEngine.MixProject do
  use Mix.Project

  def project do
    [
      app: :boomqueue_engine,
      version: "0.1.0",
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      listeners: [Phoenix.CodeReloader]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {BoomqueueEngine.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
 defp deps do
  [
    # ─────────────────────────────────
    # PHOENIX — the web framework
    # handles HTTP requests and routing
    # like Laravel but for Elixir
    # ─────────────────────────────────
    {:phoenix, "~> 1.7.0"},

    # ─────────────────────────────────
    # PHOENIX LIVEVIEW — real time UI
    # dashboard updates without JavaScript
    # ─────────────────────────────────
   {:phoenix_live_view, "~> 0.20"},

    # ─────────────────────────────────
    # BANDIT — the HTTP server
    # listens on port 4000
    # receives requests from Laravel
    # faster than the default Cowboy server
    # ─────────────────────────────────
    {:bandit, "~> 1.0"},

    # ─────────────────────────────────
    # ECTO — the database layer
    # like Eloquent in Laravel
    # handles queries and migrations
    # ─────────────────────────────────
    {:ecto_sql, "~> 3.10"},

     # ─────────────────────────────────
    # DATABASE ADAPTERS
    # We include all three
    # Installer picks which one to use
    # Only the chosen one activates
    # ─────────────────────────────────

    {:ecto_sqlite3, "~> 0.15", optional: true},
    # optional: true means
    # include in the project
    # but only USE it if configured
    # SQLite — just a file, zero setup

    {:postgrex, "~> 0.17", optional: true},
    # PostgreSQL adapter
    # for production grade setups
    # user must have Postgres running

    {:myxql, "~> 0.7", optional: true},
    # MySQL adapter
    # for users already running MySQL
    # in their Laravel stack

    # ─────────────────────────────────
    # PROMPT — for the installer CLI
    # handles interactive questions
    # like the Next.js setup wizard
    # ─────────────────────────────────
    {:owl, "~> 0.9"},
    # Owl gives us:
    # interactive prompts
    # selection menus
    # colored output
    # progress bars

    # ─────────────────────────────────
    # OBAN — the job queue
    # manages job scheduling
    # handles retries and concurrency
    # we rename all its tables to boomqueue_*
    # ─────────────────────────────────
    {:oban, "~> 2.17"},

    # ─────────────────────────────────
    # REQ — HTTP client
    # makes requests TO Laravel
    # when calling back to run PHP jobs
    # cleaner and simpler than HTTPoison
    # ─────────────────────────────────
    {:req, "~> 0.4"},

    # ─────────────────────────────────
    # JASON — JSON library
    # encodes and decodes JSON
    # used everywhere in the engine
    # ─────────────────────────────────
    {:jason, "~> 1.4"},

    # ─────────────────────────────────
    # JOKEN — JWT library
    # validates license keys
    # license key is a signed JWT token
    # ─────────────────────────────────
    {:joken, "~> 2.6"},

    # ─────────────────────────────────
    # BURRITO — binary packager
    # packages everything into one file
    # no Elixir needed on user server
    # ─────────────────────────────────
    {:burrito, github: "burrito-elixir/burrito"},
  ]
end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "ecto.setup"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]
    ]
  end
end
