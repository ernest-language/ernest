%% Report §6.5, §12.6: a node's gateway's worker for a peer, as the gateway
%% starts it, the test standing in for the gateway, which hands the worker
%% each of the peer's frames and losses and answers its ask to end, and for
%% the peer, whose frames are messages to an adapted address this node
%% made: the process the worker keeps for each such address. Each runs in a
%% program, whose reaper the processes kept are linked to. Regression tests,
%% written after the code, the worker's across a loss before the tag among
%% them. And report §12.5, §8.7: the gateway itself as it watches the
%% handshakes with its peers, the test standing for the host's processes
%% that shake hands and for the host as it tells of a connection. Real nodes
%% are test/ern_nodes_tests.erl's.
-module(ern_gateway_tests).

-export([lines/2]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("nodes/include/ern_node.hrl").

%% The peer whose frames the worker reads, a node no host holds.
-define(PEER, 'peer@nowhere.ernest').

%% report §6.5, §6.4, §12.6, §12.9: a peer's messages to one adapted
%% address are applied in the order their frames came, in one process the
%% worker for the peer keeps for the address, which a message handed while
%% another waits keeps, so that a function that waits holds the messages
%% after it; once none waits the process ends, and the next message starts
%% another
adapted_in_order_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Main = erlang:self(),
               Worker = spawn(fun() -> ern_gateway:work(?PEER, Main) end),
               Applying = fun({held, N}) ->
                                  Main ! {applying, erlang:self(), N},
                                  receive go -> {got, N} end;
                             (N) ->
                                  Main ! {applying, erlang:self(), N},
                                  {got, N}
                          end,
               Address = ern_rt:adapted(Main, Applying),
               %% the waits count as timed, so that they are no deadlock
               ern_rt:timed(),
               Worker ! frame(Address, {held, 1}),
               First = applying(1),
               MonitorRef = erlang:monitor(process, First),
               Worker ! frame(Address, 2),
               Worker ! frame(Address, 3),
               First ! go,
               Applied = [applying(N) || N <- [2, 3]],
               Got = [got() || _ <- [1, 2, 3]],
               Ended = ended(MonitorRef),
               Worker ! frame(Address, 4),
               Next = applying(4),
               4 = got(),
               ern_rt:untimed(),
               exit(Worker, kill),
               Self ! {kept, {First, Applied, Got, Ended, Next}}
           end, <<"main">>, ern_helpers:silent()),
    {First, Applied, Got, Ended, Next} = wait(kept),
    ?assertEqual({[First, First], [1, 2, 3], normal}, {Applied, Got, Ended}),
    ?assertNotEqual(First, Next).

%% report §6.5, §8.7, §11.2: a process the worker keeps that ends otherwise
%% than told, as each ends with the run it was started in, is forgotten.
%% In the next run, in one host, as `ern test` runs a directory's tests, a
%% message to the earlier run's address is dropped, no process kept for it
%% and its function not applied, and a message to an address the next run
%% made starts another, which applies it. A regression test, written after
%% the code; the drop since the address holds its run, before which the
%% earlier run's function was applied
adapted_forgotten_test() ->
    Self = self(),
    Worker = spawn(fun() -> ern_gateway:work(?PEER, Self) end),
    Applying = fun(Run) ->
                   fun({held, Main}) ->
                           Main ! {applying, erlang:self(), held},
                           receive never -> held end;
                      ({applied, Main}) ->
                           Main ! {applying, erlang:self(), Run},
                           {got, erlang:self()}
                   end
               end,
    %% the first run: an address it makes, a message to it handed, which
    %% names the run's entry process, and the process kept for it named
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:timed(),
               Address = ern_rt:adapted(Self, Applying(first)),
               Worker ! frame(Address, {held, erlang:self()}),
               Kept = applying(held),
               ern_rt:untimed(),
               Self ! {kept, {Address, Kept}}
           end, <<"main">>, ern_helpers:silent()),
    {Earlier, First} = wait(kept),
    _ = ended(erlang:monitor(process, First)),
    %% the worker has taken the process's end once it no longer monitors it
    ok = ern_waits:until(Worker, fun() -> not is_monitored(Worker, First) end),
    %% the second: a message to the first run's address, then one to an
    %% address of its own, which the run waits on until the process kept for
    %% it has ended, which the worker asks for once it has applied, and then
    %% until the worker holds no process kept, so that the first run's
    %% address, whose frame came before, has been read
    ok = ern_rt:run_main(
           fun() ->
               ern_rt:timed(),
               Worker ! frame(Earlier, {applied, erlang:self()}),
               Worker ! frame(ern_rt:adapted(Self, Applying(second)), {applied, erlang:self()}),
               Kept = applying(second),
               _ = ended(erlang:monitor(process, Kept)),
               ok = ern_waits:until(Worker, fun() ->
                                                erlang:process_info(Worker, monitors)
                                                    =:= {monitors, []}
                                            end),
               Dropped = receive {applying, _, first} -> applied after 0 -> dropped end,
               ern_rt:untimed(),
               Self ! {kept, {Kept, Dropped}}
           end, <<"main">>, ern_helpers:silent()),
    {Second, Dropped} = wait(kept),
    exit(Worker, kill),
    ?assertNotEqual(First, Second),
    ?assertEqual(dropped, Dropped),
    ?assertEqual(Second, got()).

%% report §6.5, §6.4, §8.7: a loss of the peer's connection while the
%% process the worker keeps for an address holds a message ends nothing:
%% the worker runs the loss and reads the frames that come after the
%% connection is opened again, handing the reconnected peer's message to
%% the same process, which applies it after the one it held, and ends once
%% none waits; the worker, holding nothing, asks the gateway to end it with
%% how many of its messages it has taken, and goes on where the gateway has
%% handed it more since, its next message to the address starting another
%% process, until it asks again and the gateway ends it.
%%
%% A regression test, written after the code: at the loss the worker told
%% each process it kept to stop and ended, and the gateway handed the
%% frames after the loss to another worker, whose process for the address
%% applied the later message before the held one
adapted_across_a_loss_test() ->
    Self = self(),
    ok = ern_peer:tables(),
    try
        ok = ern_rt:run_main(
               fun() ->
                   Main = erlang:self(),
                   Worker = spawn(fun() -> ern_gateway:work(?PEER, Main) end),
                   WorkerRef = erlang:monitor(process, Worker),
                   Applying = fun({held, N}) ->
                                      Main ! {applying, erlang:self(), N},
                                      receive go -> {got, N} end;
                                 (N) ->
                                      Main ! {applying, erlang:self(), N},
                                      {got, N}
                              end,
                   Address = ern_rt:adapted(Main, Applying),
                   ern_rt:timed(),
                   Worker ! frame(Address, {held, 1}),
                   Kept = applying(1),
                   KeptRef = erlang:monitor(process, Kept),
                   Worker ! {lost, erlang:unique_integer([monotonic])},
                   Worker ! frame(Address, 2),
                   Kept ! go,
                   Again = applying(2),
                   Got = [got() || _ <- [1, 2]],
                   KeptEnded = ended(KeptRef),
                   Asked = idle(Worker),
                   %% handed more since it asked, it goes on
                   Worker ! frame(Address, 3),
                   Next = applying(3),
                   3 = got(),
                   AskedAgain = idle(Worker),
                   Worker ! stop,
                   WorkerEnded = ended(WorkerRef),
                   ern_rt:untimed(),
                   Self ! {lost, {Again =:= Kept, Next =/= Kept, Got, KeptEnded,
                                  [Asked, AskedAgain], WorkerEnded}}
               end, <<"main">>, ern_helpers:silent()),
        ?assertEqual({true, true, [1, 2], normal, [3, 4], normal}, wait(lost))
    after
        ets:delete(ern_spawns),
        ets:delete(ern_utilizations)
    end.

%% report §8.7, *A restart*, §12.6: a peer's frame that its process
%% restarted is answered once the delivery of `Restarted` it starts here
%% has ended, a wrap that has not finished holding the answer back, and the
%% worker waits for it in its state, reading the peer's next frame, a find
%% here, meanwhile; a loss then ends the worker only once the wait is over,
%% and once its connection opens again it asks to end no more. Report
%% §7.4, §12.5: the wait needs no process, which a full table of the host's
%% could keep from being made.
%%
%% Here a process of this host's stands in for the peer's, and the test for
%% the peer's gateway, which takes the answer. A regression test, written
%% after the code: a process of its own waited for the deliveries, and a
%% full table killed the worker as it was spawned
restart_waited_test() ->
    Self = self(),
    ok = ern_peer:tables(),
    try
        ok = ern_rt:run_main(
               fun() ->
                   Main = erlang:self(),
                   true = register(ern_gateway, Main),
                   Restarting = spawn(fun() -> receive stop -> ok end end),
                   ern_rt:monitor_restarts(Restarting, fun(Down) ->
                                                           Main ! {holding, erlang:self()},
                                                           receive go -> Down end
                                                       end),
                   Worker = spawn(fun() -> ern_gateway:work(?PEER, Main) end),
                   ern_rt:timed(),
                   Alias = make_ref(),
                   Worker ! {ern_frame, Restarting, {restarted, Alias}},
                   Delivery = receive {holding, Pid} -> Pid end,
                   Found = erlang:alias([reply]),
                   Worker ! {ern_frame, Restarting, {find, <<"s">>, <<"h">>, Found}},
                   Meanwhile = receive {Found, _} -> found end,
                   Early = receive {ern_frame, _, _} -> early after 0 -> held end,
                   Worker ! {lost, erlang:unique_integer([monotonic])},
                   Delivery ! go,
                   Answer = receive {ern_frame, Worker, Body} -> Body end,
                   Asked = idle(Worker),
                   Worker ! connected,
                   FoundAgain = erlang:alias([reply]),
                   Worker ! {ern_frame, Restarting, {find, <<"s">>, <<"h">>, FoundAgain}},
                   receive {FoundAgain, _} -> ok end,
                   AskedAgain = receive {idle, ?PEER, Worker, _} -> asked after 0 -> none end,
                   Down = receive {'Down', _, _, _} = Told -> Told end,
                   exit(Worker, kill),
                   Restarting ! stop,
                   ern_rt:untimed(),
                   Self ! {waited, {Meanwhile, Early, Answer =:= {watchers_told, Alias}, Asked,
                                    AskedAgain, Down =:= {'Down', Restarting, 'Restarted', <<>>}}}
               end, <<"main">>, ern_helpers:silent()),
        ?assertEqual({found, held, true, 3, none, true}, wait(waited))
    after
        ets:delete(ern_spawns),
        ets:delete(ern_utilizations)
    end.

%% The worker's ask to end, with how many of the gateway's messages it has
%% taken.
idle(Worker) ->
    receive {idle, ?PEER, Worker, Taken} -> Taken end.

%% A peer's frame to an adapted address, as the gateway hands it to the
%% worker.
frame(Address, Message) ->
    {ern_frame, self(), {adapted, Address, Message}}.

%% The process kept for an address, as the function applied to Message
%% names it.
applying(Message) ->
    receive {applying, Pid, Message} -> Pid end.

%% What the function's message to its target carried.
got() ->
    receive {got, Got} -> Got end.

%% How a monitored process ended.
ended(MonitorRef) ->
    receive {'DOWN', MonitorRef, process, _, ExitReason} -> ExitReason end.

%% Whether Pid monitors Watched.
is_monitored(Pid, Watched) ->
    {monitors, Monitors} = erlang:process_info(Pid, monitors),
    lists:member({process, Watched}, Monitors).

wait(Tag) ->
    receive {Tag, Value} -> Value end.

%% report §12.5, §2.5: the line a node says of a spawn it did not start
%% writes the site, a peer's text, with its control characters as escapes,
%% so that a site with a line feed forges no line of the node's. A
%% regression test, written after the code: the site went in raw
not_loaded_site_test() ->
    Self = self(),
    Site = <<"Main.w:1\e[2J\n2026-10-24T00:00:00.000Z the peer x connected">>,
    ok = ern_rt:run_main(fun() ->
                             ok = ern_gateway:outcome(?PEER, {not_loaded, spawn, Site,
                                                              "the binding Main.x has no value"
                                                              " here"})
                         end, <<"main">>, #{stderr => fun(Bytes) -> Self ! {said, Bytes} end}),
    Said = receive {said, Bytes} -> Bytes end,
    ?assertMatch([_], binary:split(Said, <<"\n">>, [global, trim_all])),
    ?assertMatch({_, _}, binary:match(Said, <<"'s spawn at Main.w:1\\u{1B}[2J\\n2026-10-24T00:00"
                                              ":00.000Z the peer x connected was not loaded: the"
                                              " binding Main.x has no value here\n">>)).

%% report §12.5: the node says a dial of a peer that failed once, by the
%% reason the host's process that dialed ended with, and again only where
%% the reason is another, where the peer has connected since, or where a
%% reload has removed the peer and another listed it again. A refusal of the
%% node that answered is said so too, by its own line alone. And nothing is
%% said of a dial the host ended for the peer's of this node, nor of one
%% whose floor the peer refused, which alone says so. A regression test,
%% written after the code: a refusal was said at each dial, and the other
%% cases no test held
failed_dials_test() ->
    #peer{public_key = Key} = Store = peer(<<"store">>),
    Host = ern_carrier:host(Key),
    Node = ern_carrier:name(Key),
    Line = <<"the peer desk was refused: it answered the dial of the peer store">>,
    Refused = {ssl_connect_failed, [], [], {error, econnrefused}},
    Fails = fun(Reason) -> handshake_ended(dialing(Host), Reason) end,
    Lines = lines([Store],
                  fun() ->
                      Fails(Refused),
                      Fails(Refused),
                      Fails(setup_timer_timeout),
                      Fails(Refused),
                      Fails(remarked),
                      Fails({recv_challenge_ack_failed, {error, closed}}),
                      ern_gateway ! {nodeup, Node, []},
                      Fails(Refused),
                      Fails(Refused),
                      reloaded([]),
                      reloaded([Store]),
                      Fails(Refused),
                      Answered = fun() ->
                                     Dial = dialing(Host),
                                     ok = ern_gateway:dial_failed(Dial, {refused, desk, Line}),
                                     handshake_ended(Dial, Refused)
                                 end,
                      Answered(),
                      Answered(),
                      Fails(Refused)
                  end),
    Unreached = <<"the peer store was not reached: connection refused">>,
    ?assertEqual([Unreached, <<"the peer store was not reached: it did not answer">>, Unreached,
                  <<"the peer store connected">>, Unreached, Unreached, Line, Unreached],
                 Lines).

%% report §8.7, §12.5: a reload ends the handshake with a peer it removed
%% before the gateway answers it, whichever side dialed, and one with a peer
%% that has connected and whose connection the host does not have up yet,
%% which the host's own ask to end it passes over. One with a peer that stays
%% goes on, and so does one whose process has said that the host has its
%% connection up, which the host is asked to end. The node says of the peer's
%% dial that no peer has its key, and nothing of its own. Written with the
%% code
reloaded_handshakes_test() ->
    [Dialed, Accepted, Rising, Risen, Staying] = Peers =
        [peer(Name) || Name <- [<<"dialed">>, <<"accepted">>, <<"rising">>, <<"risen">>,
                                <<"staying">>]],
    Host = fun(#peer{public_key = Key}) -> ern_carrier:host(Key) end,
    Self = self(),
    Lines = lines(Peers,
                  fun() ->
                      Dialing = [dialing(Host(Peer)) || Peer <- [Dialed, Staying]],
                      Accepting = [accepting(Host(Peer))
                                   || Peer <- [Accepted, Rising, Risen, Staying]],
                      [_, Up, HasRisen, _] = Accepting,
                      [ern_gateway ! {nodeup, ern_carrier:name(Key), []}
                       || #peer{public_key = Key} <- [Rising, Risen]],
                      %% the gateway has asked each of the two for its status
                      [status_asked(Handshake) || Handshake <- [Up, HasRisen]],
                      HasRisen ! answer,
                      unwatched(HasRisen),
                      MonitorRefs = [erlang:monitor(process, Handshake)
                                     || Handshake <- Dialing ++ Accepting],
                      reloaded([Staying]),
                      [DialedRef, StayingRef, AcceptedRef, RisingRef, RisenRef, StaysRef] =
                          MonitorRefs,
                      Ended = [ended(MonitorRef)
                               || MonitorRef <- [DialedRef, AcceptedRef, RisingRef]],
                      Living = [erlang:demonitor(MonitorRef, [flush, info])
                                || MonitorRef <- [StayingRef, RisenRef, StaysRef]],
                      [exit(Handshake, kill) || Handshake <- Dialing ++ Accepting],
                      Self ! {reloaded, {Ended, Living}}
                  end),
    ?assertEqual({[refused, refused, refused], [true, true, true]}, wait(reloaded)),
    #peer{public_key = AcceptedKey} = Accepted,
    ?assertEqual([<<"the peer rising connected">>, <<"the peer risen connected">>,
                  refused_line(AcceptedKey)],
                 Lines).

%% report §8.7, §12.5: a node that connects and that no peer is listed for
%% is refused, the node saying so as of any key no peer has: its handshake's
%% process is ended, and nothing it sends is taken until its connection's
%% end, which is said by nothing. Written with the code
unlisted_connected_test() ->
    #peer{public_key = Key} = peer(<<"store">>),
    Node = ern_carrier:name(Key),
    Self = self(),
    Lines = lines([],
                  fun() ->
                      Handshake = accepting(ern_carrier:host(Key)),
                      MonitorRef = erlang:monitor(process, Handshake),
                      ern_gateway ! {nodeup, Node, []},
                      Ended = ended(MonitorRef),
                      ern_gateway ! {ern_frame, far_process(Node), node_ends},
                      ern_gateway ! {nodedown, Node, [{nodedown_reason, connection_closed}]},
                      settled(),
                      Self ! {connected, Ended}
                  end),
    ?assertEqual(refused, wait(connected)),
    ?assertEqual([refused_line(Key)], Lines).

%% The line of a node refused whose key no peer has.
refused_line(Key) ->
    iolist_to_binary(["a node with the key ", ern_peer:digest(ern_carrier:host(Key)),
                      " was refused: no peer has its key"]).

%% The lines a node says while Work runs, its gateway running as at a node's
%% start and Peers listed. The gateway has taken every message sent it, and
%% every line is said, before the two end. ern_carrier_tests calls it too.
-spec lines([#peer{}], fun(() -> term())) -> [binary()].
lines(Peers, Work) ->
    listed(Peers),
    Device = ern_helpers:device(),
    ok = ern_job_line:set_error_device(Device),
    ok = persistent_term:put({ern_carrier, counts}, ern_carrier:counts()),
    ok = ern_gateway:start(),
    try
        Work(),
        settled(),
        ok = ern_rt:wait_for_later()
    after
        [begin
             MonitorRef = erlang:monitor(process, Name),
             exit(whereis(Name), kill),
             _ = ended(MonitorRef)
         end || Name <- [ern_gateway, ern_exchange]],
        persistent_term:erase({ern_carrier, counts}),
        persistent_term:erase({ern_job_line, error_device})
    end,
    binary:split(ern_helpers:device_bytes(Device), <<"\n">>, [global, trim_all]).

listed(Peers) ->
    ok = ern_carrier:list(#configuration{public_key = <<"the node's own">>, peers = Peers}).

%% A reload that lists Peers, as the gateway takes it.
reloaded(Peers) ->
    listed(Peers),
    ok = ern_gateway:reloaded().

%% A peer with an address and a key of its own, which nothing here reads as
%% one.
peer(Name) ->
    #peer{name = Name, public_key = <<"the key of ", Name/binary>>,
          address = {{127, 0, 0, 1}, 8654}}.

%% The gateway having taken every message sent it before this one.
settled() ->
    MonitorRef = make_ref(),
    ern_gateway ! {new_run, self(), MonitorRef},
    receive {MonitorRef, fresh} -> ok end.

%% A process that stands for the host's that dials Host, as the port map
%% has the gateway watch it, and one for the host's handshake with a peer
%% that dialed this node, as the connection's process does.
dialing(Host) ->
    Self = self(),
    Dial = spawn(fun() ->
                     ok = ern_gateway:dialing(Host),
                     Self ! {dialing, erlang:self()},
                     shaking(Self)
                 end),
    receive {dialing, Dial} -> Dial end.

accepting(Host) ->
    Self = self(),
    Handshake = spawn(fun() -> shaking(Self) end),
    ok = ern_gateway:accepting(Handshake, Host),
    Handshake.

%% The host's process of a handshake: it ends when it is told, and answers
%% the gateway's ask for its status once it is told to, as the host's does
%% once its connection is up.
shaking(Test) ->
    receive
        {'end', Reason} ->
            exit(Reason);
        {Gateway, get_status} ->
            Test ! {asked, erlang:self()},
            receive answer -> Gateway ! {erlang:self(), get_status, {ok, 0, 0}} end,
            shaking(Test)
    end.

status_asked(Handshake) ->
    receive {asked, Handshake} -> ok end.

%% A handshake's process ended with Reason, the gateway having taken it.
handshake_ended(Handshake, Reason) ->
    Handshake ! {'end', Reason},
    unwatched(Handshake).

unwatched(Handshake) ->
    Gateway = whereis(ern_gateway),
    ok = ern_waits:until(Gateway, fun() -> not is_monitored(Gateway, Handshake) end),
    settled().

%% A process of Node's, which no connection names, read from its external
%% term.
far_process(Node) ->
    binary_to_term(<<131, 88, (binary:part(term_to_binary(Node), 1,
                                           byte_size(term_to_binary(Node)) - 1))/binary,
                     0:32, 1:32, 1:32>>).
