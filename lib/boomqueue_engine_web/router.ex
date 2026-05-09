defmodule BoomqueueEngineWeb.Router do
  use BoomqueueEngineWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api", BoomqueueEngineWeb do
    pipe_through :api
  end
end
