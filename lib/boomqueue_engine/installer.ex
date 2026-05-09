defmodule BoomqueueEngine.Installer do

  # ─────────────────────────────────────
  # The only port BoomQueue ever uses
  # ─────────────────────────────────────
  @port 5179

  def run do
    print_welcome()

    # Step 1: Find Laravel .env
    laravel_env_path = find_laravel_env()
    laravel_env      = read_env_file(laravel_env_path)

    IO.puts("✓ Found Laravel app: #{laravel_env["APP_URL"]}")

    # Step 2: Ask only what we need
    db_config  = ask_database()
    license    = ask_license_key()

    # Step 3: Generate secret automatically
    # User never sees or touches this
    secret = generate_secret()

    # Step 4: Write config for BoomQueue engine
    write_boomqueue_config(%{
      db_config:   db_config,
      license_key: license,
      secret:      secret,
      laravel_url: laravel_env["APP_URL"],
      port:        @port
    })

    # Step 5: Write secret into Laravel .env
    # So Laravel package can talk to engine
    # User does not copy paste anything
    write_to_laravel_env(laravel_env_path, %{
      "BOOMQUEUE_URL"    => "http://localhost:#{@port}",
      "BOOMQUEUE_SECRET" => secret,
      "BOOMQUEUE_KEY"    => license,
      "QUEUE_CONNECTION" => "boomqueue"
    })

    print_success()
  end

  # ─────────────────────────────────────
  # WELCOME
  # ─────────────────────────────────────

  defp print_welcome do
    IO.puts("""

    ██████╗  ██████╗  ██████╗ ███╗   ███╗
    ██╔══██╗██╔═══██╗██╔═══██╗████╗ ████║
    ██████╔╝██║   ██║██║   ██║██╔████╔██║
    ██╔══██╗██║   ██║██║   ██║██║╚██╔╝██║
    ██████╔╝╚██████╔╝╚██████╔╝██║ ╚═╝ ██║
    ╚═════╝  ╚═════╝  ╚═════╝ ╚═╝     ╚═╝

    Welcome to BoomQueue Setup
    ──────────────────────────
    """)
  end

  # ─────────────────────────────────────
  # QUESTION 1 — DATABASE ONLY
  # ─────────────────────────────────────

  defp ask_database do
    IO.puts("Which database would you like to use?\n")
    IO.puts("  1. SQLite     (recommended — no setup required)")
    IO.puts("  2. PostgreSQL (production grade)")
    IO.puts("  3. MySQL      (if your Laravel app uses MySQL)\n")
    IO.write("  Enter number (default 1): ")

    answer = IO.gets("") |> String.trim()

    case answer do
      "2" ->
        IO.puts("\n✓ PostgreSQL selected\n")
        ask_postgres_config()

      "3" ->
        IO.puts("\n✓ MySQL selected\n")
        ask_mysql_config()

      _ ->
        # Default to SQLite
        # Even if they press enter
        # Even if they type 1
        IO.puts("\n✓ SQLite selected\n")
        %{type: :sqlite, path: "/var/lib/boomqueue/boomqueue.db"}
    end
  end

  defp ask_postgres_config do
    IO.puts("Enter PostgreSQL details:\n")
    %{
      type:     :postgres,
      host:     ask_input("Host",     "localhost"),
      port:     ask_input("Port",     "5432"),
      database: ask_input("Database", "boomqueue"),
      username: ask_input("Username", "postgres"),
      password: ask_input("Password", ""),
    }
  end

  defp ask_mysql_config do
    IO.puts("Enter MySQL details:\n")
    %{
      type:     :mysql,
      host:     ask_input("Host",     "localhost"),
      port:     ask_input("Port",     "3306"),
      database: ask_input("Database", "boomqueue"),
      username: ask_input("Username", "root"),
      password: ask_input("Password", ""),
    }
  end

  # ─────────────────────────────────────
  # QUESTION 2 — LICENSE KEY ONLY
  # ─────────────────────────────────────

  defp ask_license_key do
    IO.puts("Enter your license key")
    IO.puts("Get one at https://boomqueue.com\n")
    IO.write("  License key (press enter to skip): ")

    key = IO.gets("") |> String.trim()

    if key == "" do
      IO.puts("""
      ⚠️  No license key.
         Running in trial mode.
         Limited to 3 workers.
      """)
    end

    key
  end

  # ─────────────────────────────────────
  # FIND LARAVEL .ENV
  # ─────────────────────────────────────

  defp find_laravel_env do
    case find_env_upward(File.cwd!()) do
      nil ->
        IO.puts("❌ Could not find Laravel .env file")
        IO.puts("   Make sure you installed BoomQueue inside your Laravel project")
        System.halt(1)
        # System.halt(1) = stop everything
        # 1 = exit code meaning error
        # Like exit(1) in PHP

      path ->
        IO.puts("✓ Found Laravel .env at #{path}")
        path
    end
  end

  defp find_env_upward(path) do
    env_file = Path.join(path, ".env")

    cond do
      File.exists?(env_file) and laravel_env?(env_file) ->
        env_file

      path == "/" ->
        nil

      true ->
        find_env_upward(Path.dirname(path))
    end
  end

  defp laravel_env?(env_file) do
    content = File.read!(env_file)
    String.contains?(content, "APP_URL")
  end

  # ─────────────────────────────────────
  # READ .ENV FILE
  # Parses key=value pairs into a map
  # ─────────────────────────────────────

  defp read_env_file(path) do
    path
    |> File.read!()
    |> String.split("\n")
    |> Enum.reject(&String.starts_with?(&1, "#"))
    |> Enum.reject(&(&1 == ""))
    |> Enum.reduce(%{}, fn line, acc ->
      case String.split(line, "=", parts: 2) do
        [key, value] ->
          Map.put(acc, String.trim(key), String.trim(value))
        _ ->
          acc
      end
    end)
    # Enum.reduce builds up a map
    # starting from empty %{}
    # for each line split by =
    # add key and value to the map
    # returns %{"APP_URL" => "http://localhost", ...}
  end

  # ─────────────────────────────────────
  # WRITE BOOMQUEUE CONFIG
  # The engine reads this on startup
  # ─────────────────────────────────────

  defp write_boomqueue_config(config) do
    db_lines = case config.db_config.type do
      :sqlite ->
        "BOOMQUEUE_DB_TYPE=sqlite\nBOOMQUEUE_DB_PATH=#{config.db_config.path}"

      :postgres ->
        db = config.db_config
        """
        BOOMQUEUE_DB_TYPE=postgres
        BOOMQUEUE_DB_HOST=#{db.host}
        BOOMQUEUE_DB_PORT=#{db.port}
        BOOMQUEUE_DB_NAME=#{db.database}
        BOOMQUEUE_DB_USER=#{db.username}
        BOOMQUEUE_DB_PASS=#{db.password}
        """

      :mysql ->
        db = config.db_config
        """
        BOOMQUEUE_DB_TYPE=mysql
        BOOMQUEUE_DB_HOST=#{db.host}
        BOOMQUEUE_DB_PORT=#{db.port}
        BOOMQUEUE_DB_NAME=#{db.database}
        BOOMQUEUE_DB_USER=#{db.username}
        BOOMQUEUE_DB_PASS=#{db.password}
        """
    end

    content = """
    # BoomQueue Engine Config
    # Auto generated — do not edit manually

    #{db_lines}
    BOOMQUEUE_PORT=#{config.port}
    BOOMQUEUE_KEY=#{config.license_key}
    BOOMQUEUE_SECRET=#{config.secret}
    BOOMQUEUE_LARAVEL_URL=#{config.laravel_url}
    """

    File.write!(".boomqueue.env", content)
    IO.puts("✓ BoomQueue config written")
  end

  # ─────────────────────────────────────
  # WRITE INTO LARAVEL .ENV
  # Adds BoomQueue vars automatically
  # User never copies anything manually
  # ─────────────────────────────────────

  defp write_to_laravel_env(laravel_env_path, vars) do
    existing = File.read!(laravel_env_path)

    # Build the new lines to add
    new_lines = vars
    |> Enum.map(fn {key, value} -> "#{key}=#{value}" end)
    |> Enum.join("\n")

    # Check if BoomQueue section already exists
    updated = if String.contains?(existing, "# BoomQueue") do
      # Already installed before
      # Replace the existing BoomQueue section
      Regex.replace(
        ~r/# BoomQueue.*?(?=\n\n|\z)/s,
        existing,
        "# BoomQueue\n#{new_lines}"
      )
    else
      # First install
      # Append to end of .env
      existing <> """


      # BoomQueue
      #{new_lines}
      """
    end

    File.write!(laravel_env_path, updated)

    IO.puts("✓ Laravel .env updated automatically")
    IO.puts("  Added QUEUE_CONNECTION, BOOMQUEUE_URL, BOOMQUEUE_SECRET")
  end

  # ─────────────────────────────────────
  # SUCCESS
  # ─────────────────────────────────────

  defp print_success do
    IO.puts("""

    ✅ BoomQueue is ready!
    ──────────────────────────────────
    Dashboard → http://localhost:#{@port}
    ──────────────────────────────────

    Start with:   ./boomqueue start
    Dashboard:    http://localhost:#{@port}
    Docs:         https://docs.boomqueue.com

    Your Laravel app is already configured.
    Just dispatch your jobs as normal.
    """)
  end

  # ─────────────────────────────────────
  # HELPERS
  # ─────────────────────────────────────

  defp ask_input(label, default) do
    default_hint = if default != "", do: " (#{default})", else: ""
    IO.write("  #{label}#{default_hint}: ")
    answer = IO.gets("") |> String.trim()
    if answer == "", do: default, else: answer
  end

  defp generate_secret do
    :crypto.strong_rand_bytes(32)
    |> Base.encode64()
    |> String.replace(~r/[^a-zA-Z0-9]/, "")
    |> String.slice(0, 32)
  end
end