defmodule BoomqueueEngine.Repo do
  use Ecto.Repo,
    otp_app: :boomqueue_engine,
    adapter: Ecto.Adapters.Postgres
end
