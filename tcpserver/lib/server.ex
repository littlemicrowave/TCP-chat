defmodule Server do
    require Logger
    def accept(port) do
        :ets.new(:clients, [:set, :named_table])
        {:ok, socket} = :gen_tcp.listen(port, [:binary, packet: :line, active: false, reuseaddr: true])
        Logger.info("Accepting connections on port #{port}")
        serverPID = self()
        spawn(fn -> acceptor(serverPID, socket) end)
        loop(serverPID)
    end

    defp loop(serverPID) do
      receive do
        {:new_client, client} ->
       #   clients = [client | clients]
          {:ok, pid} = Task.Supervisor.start_child(Server.TaskSupervisor, fn -> serve(client, serverPID) end)
          :ok = :gen_tcp.controlling_process(client, pid)
          :ets.insert(:clients, {client, pid})
          loop(serverPID)
        {:disconnect, client, name} ->
        #  clients = List.delete(clients, client)
          :ets.delete(:clients, client)
          Logger.info("#{name} has disconnected")
          loop(serverPID)
      end
    end

    defp acceptor(serverPID, socket) do
      {:ok, client} = :gen_tcp.accept(socket)
      :ok = :gen_tcp.controlling_process(client, serverPID)
      send(serverPID, {:new_client, client})
      acceptor(serverPID, socket)
    end


  defp serve(socket, serverPID) do
    write_line(socket, {:ok, "Enter your chat name: \r\n"})
    {:ok, name} = read_line(socket)
    name = String.trim(name)
    :gen_tcp.send(socket, "Hi #{name}!\r\n")
    broadcast(:ets.tab2list(:clients), "#{name} has joined the chat!\r\n")
    receive_and_broadcast(socket, name, serverPID)
end

defp read_line(socket) do
    :gen_tcp.recv(socket, 0)
end

defp write_line(socket, {:ok, text}) do
    :gen_tcp.send(socket, text)
end

defp write_line(_socket, {:error, :closed}) do
    exit(:shutdown)
end

defp broadcast([first | rest], msg) do
    {socket, _pid} = first
    write_line(socket, {:ok, msg})
    broadcast(rest, msg)
end

defp broadcast([], _msg) do
  {:ok}
end

defp receive_and_broadcast(socket, name, serverPID) do
  clients = :ets.tab2list(:clients)
  case :gen_tcp.recv(socket, 0) do
    {:ok, message} ->
      broadcast(clients, "#{name}: #{String.trim(message)}\r\n")
      receive_and_broadcast(socket, name, serverPID)
    {:error, :closed} ->
      :gen_tcp.close(socket)
      clients = List.delete(clients, socket)
      broadcast(clients, "#{name} - Disconnected\r\n")
      send(serverPID, {:disconnect, socket, name})
    end
end
end
