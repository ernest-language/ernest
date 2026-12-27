%% Report §12, §12.5, Appendix E.1: the room a look-up of a name needs. The
%% host looks names up through a program of its own, inet_gethost, which it
%% starts at the first name it is asked for and keeps for its life. A
%% look-up comes here before it asks the host (ern_tcp:looked_up/1,
%% ern_epmd:address_please/3), and where a limit of the host's leaves no
%% room for that program it answers the limit, as any operation beyond one
%% does.
-module(ern_host_resolver).

-export([started/0]).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [started/0, start/0]}).

%% The files held at once beside the program's own as the room is looked
%% for, and the ports and the processes that must be free. The program
%% takes one port and two processes, and five files as it starts, the two
%% pipes of its port and a copy of standard error, of which the port keeps
%% two. The rest is for what other processes open between the look and the
%% start, some 0.3 ms.
-define(MARGIN, 16).

%% `ok` where the host's program runs, or is one the host does not ask, or
%% has been started now, and else why there is no room for it, by the
%% host's word for the limit. Once the program runs nothing is asked. A
%% process of its own looks and starts, so that a caller killed as it
%% waits, a connect's at its time among them, leaves the start whole; at a
%% full table of processes there is none, and no room.
-spec started() -> ok | {error, atom()}.
started() ->
    case erlang:whereis(inet_gethost_native) =:= undefined andalso is_asked() of
        true ->
            try erlang:spawn_monitor(fun starter/0) of
                {Starter, MonitorRef} ->
                    receive {'DOWN', MonitorRef, process, Starter, Answer} -> Answer end
            catch
                error:system_limit -> {error, system_limit}
            end;
        false ->
            ok
    end.

%% Whether the host asks its program for a name, and not its own reader of
%% files and its own DNS client alone, as a host configured so does.
is_asked() ->
    Methods = proplists:get_value(lookup, inet:get_rc(), [native]),
    Methods -- [file, dns, string] =/= [].

%% The process that looks and starts, which ends with its answer.
-spec starter() -> no_return().
starter() ->
    exit(start()).

%% One process at a time looks for room and starts the program, by the name
%% it registers, so that no look holds the files another's start needs, and
%% one that finds another at it takes its answer.
start() ->
    try erlang:register(?MODULE, erlang:self()) of
        true ->
            case erlang:whereis(inet_gethost_native) of
                undefined -> started_in_room();
                _ -> ok
            end
    catch
        error:badarg ->
            MonitorRef = erlang:monitor(process, ?MODULE),
            receive
                {'DOWN', MonitorRef, process, _, noproc} -> start();
                {'DOWN', MonitorRef, process, _, Answer} -> Answer
            end
    end.

%% The program started, by a look-up of an address, which asks no name
%% server.
started_in_room() ->
    {ok, [Directory]} = init:get_argument(bindir),
    case is_free(port_limit, port_count) andalso is_free(process_limit, process_count) of
        true ->
            case room(filename:join(Directory, "inet_gethost"), ?MARGIN) of
                ok ->
                    _ = inet:getaddr("127.0.0.1", inet),
                    ok;
                Error ->
                    Error
            end;
        false ->
            {error, system_limit}
    end.

is_free(Limit, Count) ->
    erlang:system_info(Limit) - erlang:system_info(Count) > ?MARGIN.

%% Whether the host has room to run Program with Count more files open, each
%% held until the program has been run and closed. The program ends as its
%% port closes, having written nothing.
room(Program, 0) ->
    try erlang:open_port({spawn_executable, Program},
                         [{args, ["1"]}, {packet, 4}, eof, binary]) of
        Port ->
            true = erlang:port_close(Port),
            ok
    catch
        error:Error -> {error, Error}
    end;
room(Program, Count) ->
    case file:open(Program, [read, raw, binary]) of
        {ok, File} ->
            Room = room(Program, Count - 1),
            ok = file:close(File),
            Room;
        Error ->
            Error
    end.
