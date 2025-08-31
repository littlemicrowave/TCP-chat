defmodule Client.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

def start(_type, _args) do
    Client.connect("127.0.0.1", 4040)
end
end
