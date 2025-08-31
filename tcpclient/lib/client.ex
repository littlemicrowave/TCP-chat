defmodule Client do
  def connect(ip, port) do
    ip_tuple = String.trim(ip) |> String.split(".") |> stringsToInts()
    case :gen_tcp.connect(ip_tuple, port, [:binary, packet: :line, active: false]) do
      {:ok, socket} ->
        spawn(fn -> recieve_messages(socket) end)
        loop(socket)
      {:error, reason} ->
      IO.puts("Connection Error! #{reason}")
      IO.puts("Reconnecting...")
      Process.sleep(1000)
      connect(ip, port)
    end
  end

  defp loop(socket) do
    input = IO.gets(">")
    :gen_tcp.send(socket, input)
    loop(socket)
  end

  defp stringsToInts(stringsArr, tuple \\ {}) do
    case stringsArr do
    [first | rest] -> stringsToInts(rest, Tuple.append(tuple, String.to_integer(first)))
    [] -> tuple
    end
  end



  defp recieve_messages(socket) do
    case :gen_tcp.recv(socket, 0) do
      {:ok, message} ->
        IO.write("\r#{message}> ")
        recieve_messages(socket)
      {:error, :closed} ->
        IO.puts("Disconnected.")
    end
  end
end
