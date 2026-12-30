%% Report §8.7, Appendix E.27: the module `Peer`'s shims, and the work its
%% frames give a node's gateway. A service holds its name and its message
%% type's hash, which the compiler supplies. An offer is a row of the
%% runtime's, kept while its process lives. A find asks the service's peers
%% in order through their gateways, each comparing the hash.
%%
%% A spawn sends the function's identity and captures to the peer's
%% gateway, which finds the function in the peer's code table and starts
%% the process through the peer's runtime, or answers `NotLoaded(text)`,
%% or, where the peer lacks the function, hands the spawn to the peer's
%% exchange (ern_exchange), and answers through the spawner's gateway,
%% which ends a process no one waits for any more. A compute sends them so
%% too, its frame the call's first note, and its process answers the
%% function's value, or its fault, through the caller's alias, its call the
%% runtime's (ern_rt:compute/4), on the peer named or on one the node picks
%% by the utilizations its peers told or answered it (pick/0), which the
%% gateway holds (hold_utilization/3). A utilization asks the peer's
%% gateway, which answers it (ern_gateway), and the process that asked
%% holds the answer as the gateway holds a telling where the peer tells
%% this node (hold_answer/3).
%%
%% A node's peers and services are the carrier's to give (configure/2); a
%% node started without `--config-dir` has none. A wait has no upper bound:
%% it is made against the moment its time ends, in slices the host takes
%% (ern_rt:remaining/1).
%%
%% How a node's name gives its key's digest is here (host_of/1, digest/1),
%% so that the carrier's lines and the printer of values (ern_show), which
%% calls nothing of the carrier's, read it the one way.
-module(ern_peer).

-export([configure/2, tables/0, name/1, peer_of/1, host_of/1, digest/1, service/1, service/2,
         offer/2, find/2, spawn/3, spawn/4, spawn_monitored/4, spawn_monitored/5, compute/3,
         compute/4, compute_anywhere/2, compute_anywhere/3, pick/0, utilization/2,
         utilization_answered/2, peers/0, utilizations/0, set_utilization/1, hold_utilization/3,
         hold_answer/3, drop_utilization/1, frame/2, restart_told/1, watchers_told/1, lacking/1,
         lacked_text/2, is_lack/1, failed/4, unstarted/2, time_limit/1, reach_lacked/2,
         foreign_lacked/1, key/1, absent/1, lost/2]).
-export_type([lack/0]).

-export_type([identity/0]).

-include_lib("emitter/include/ern_unit.hrl").
-include_lib("runtime/include/ern_rt.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md):
%% a find's, a spawn's and a utilization's wait on a peer's answer, a
%% process a peer's monitored spawn started here on the spawner's word
%% (released_by_spawner/4), and a restart's wait for a peer's answer
%% (watchers_told/1), none the look sees coming (ern_rt:entered_foreign/0);
%% the other shims read a table or a persistent term, or write a table.
-receives({foreign_wait, [alias_answer/3, spawn_answer/3, given_up/2, spawner_word/2,
                          watchers_told/1]}).

%% A spawn waiting for its answer, {{Node, Ref}, Caller, Order}, by the
%% peer's node and the spawn's reference: the process that called for it,
%% which waits for the answer, and the row's place in the order of the
%% node's moments as it was written, which a loss compares with its own
%% (lost/2). Ordered, so that a peer's loss
%% reads that peer's rows alone, and an answer is taken only from the peer
%% the spawn went to.
-define(SPAWNS, ern_spawns).

%% Report Appendix E.27: the utilization each peer last told this node, or
%% answered it, {Node, Utilization, At, Interval}, At the host's monotonic
%% milliseconds when its telling or its answer came and Interval the
%% milliseconds between the peer's tellings, which both carry, by the
%% peer's name on the carrier, which its key gives, so that a peer renamed
%% by a reload keeps its utilization; written by the gateway, which hears
%% the tellings and the losses, and by a process that asked a peer how busy
%% it is (hold_answer/3).
-define(UTILIZATIONS, ern_utilizations).

%% Report §12.6: the function a spawn frame or a compute frame names, as the
%% compiler writes it (ern_emitter's spawned/2): a declaration by its hash,
%% a foreign one by its qualified name as text, a lambda or a local fn by
%% its definition's hash, its position and its captures, and `restarting`
%% over one of these with its limit.
-type spawned() :: {function, binary()} | {foreign, [binary()]}
                 | {lambda, binary(), pos_integer(), [term()]}
                 | {restarting, term(), spawned()}.

%% Report §12.7: the identity of a function a spawn or a compute names, as
%% the exchange asks for its reach: a declaration's hash, a lambda's or a
%% local fn's definition's hash and its position, or a foreign function's
%% qualified name as text, which has no hash and crosses as its
%% declaration.
-type identity() :: {function, binary()} | {lambda, binary(), pos_integer()}
                  | {foreign, [binary()]}.

%% The function a spawn's or a compute's frame names, as this node runs it
%% (process_function/1): function, which runs it over its captures; held,
%% the #held_function{} the code table answers for it; identity, its
%% identity(), by which an exchange asks for it where the node lacks it,
%% though a unit holds it (not_loaded/4).
-record(found, {function, held, identity}).

%% Report §8.7, §12.7: what a node lacked of a spawn's or a compute's
%% reach, as it crosses to the asking node, which writes its text naming
%% the peer (lacked_text/2): a binding without its value, a host module
%% that is not there, or that its host refused, a host function not in it,
%% `seven/0`, a foreign declaration the node does not have, or a host
%% module that was not there when the code that calls it arrived; Named
%% the declaration's or the binding's qualified name, and each name as a
%% line writes it.
-type lack() :: {binding, binary()} | {undeclared, binary()}
              | {arrived_without, binary(), binary()} | host_lack().

%% What a node lacks of the host's function a foreign declaration calls,
%% the three of lack/0 that host_lacked/4 gives: its module, a module the
%% host refused to load, or the function in it.
-type host_lack() :: {module | refused, binary(), binary()}
                   | {function, binary(), binary(), binary()}.

%%
%% What the carrier gives
%%

%% Report §8.7: the peers this node lists, each with its name on the
%% carrier, and their names in the configuration's order, which peers/0
%% answers, and by their names on the carrier, which name/1 answers; and
%% the services, each with its peers' names in the order a find asks them.
-spec configure([{binary(), node()}], #{binary() => [binary()]}) -> ok.
configure(Peers, Services) ->
    persistent_term:put({?MODULE, names}, [Name || {Name, _} <- Peers]),
    persistent_term:put({?MODULE, nodes}, maps:from_list(Peers)),
    persistent_term:put({?MODULE, named}, maps:from_list([{Node, Name} || {Name, Node} <- Peers])),
    persistent_term:put({?MODULE, services}, Services).

%% The table of spawns waiting and the table of the peers' utilizations,
%% owned by the process that calls this, the gateway, which outlives every
%% run of a node's program, and written too by the processes that wait on a
%% spawn and by those that ask a peer how busy it is.
-spec tables() -> ok.
tables() ->
    ?SPAWNS = ets:new(?SPAWNS, [named_table, public, ordered_set]),
    ?UTILIZATIONS = ets:new(?UTILIZATIONS, [named_table, public, set,
                                            {read_concurrency, true}]),
    ok.

%% A peer's name on the carrier, or none where no peer has the name.
node_of(Name) ->
    maps:get(Name, persistent_term:get({?MODULE, nodes}, #{}), none).

%% Appendix E.21, report §8.7: the name the configuration lists the peer
%% of a node on the carrier under, a FaultReport's `spawnedBy`, or `None` for
%% none: no peer's spawn, or a peer a reload has removed since.
-spec name(node() | none) -> {'Some', binary()} | 'None'.
name(Node) ->
    case persistent_term:get({?MODULE, named}, #{}) of
        #{Node := Name} -> {'Some', Name};
        #{} -> 'None'
    end.

%% Appendix E.21: Process.peer, the name the configuration lists the node a
%% process is on under, or None for a process of this node and for one of
%% a node it does not list (name/1).
-spec peer_of(pid()) -> {'Some', binary()} | 'None'.
peer_of(Pid) when node(Pid) =:= node() -> 'None';
peer_of(Pid) -> name(node(Pid)).

%% Report §12.5: the host of a node's name on the carrier, the part after
%% its `@`, which holds the digest of the node's key as two labels
%% (ern_carrier:host/1).
-spec host_of(node()) -> string().
host_of(Node) ->
    lists:last(string:split(atom_to_list(Node), "@")).

%% Report §12.5: the digest of a node's key, which a host of a name on the
%% carrier holds as two labels (host_of/1), written whole, as a node's lines
%% name a node its configuration does not list (ern_carrier:named/1) and a
%% process of such a node prints (Appendix E.1, ern_show).
-spec digest(string()) -> string().
digest(Host) ->
    [Char || Char <- Host, Char =/= $.].

%%
%% The shims
%%

%% Report §8.7, Appendix H: a service, its name and its message type's
%% hash, which the compiler supplies at the call; it starts nothing.
%% service/1 is the declaration's, which no call reaches.
-spec service(binary()) -> no_return().
service(_Name) ->
    erlang:error(service_without_type).

-spec service(binary(), binary()) -> {'Service', binary(), binary()}.
service(Name, Hash) ->
    {'Service', Name, Hash}.

%% Report Appendix E.27: an offer under the service's name and its type's
%% hash, for as long as its process lives, a process of this node:
%% `Right(Unit)` where it took the service, and `Left(Holder)` where a
%% living process holds it.
-spec offer({'Service', binary(), binary()}, ern_rt:address()) ->
          {'Right', 'Unit'} | {'Left', pid()}.
offer({'Service', Name, Hash}, Address) ->
    ern_rt:offer({Name, Hash}, Address).

%% Report Appendix E.27: the first address offered under the service's name
%% at its type's hash by a peer `services` lists for it, asked in order,
%% each given the time left; a peer that cannot be reached, offers nothing
%% under the name, or offers it at a type of another hash is passed over,
%% the last such failure answered where no peer offers it, and `Timeout`
%% where the time runs out.
-spec find({'Service', binary(), binary()}, integer()) ->
          {'Right', term()} | {'Left', atom()}.
find({'Service', Name, Hash}, Ms) ->
    Since = ern_rt:monotonic(),
    Deadline = ern_rt:deadline(Since, Ms),
    Nodes = [node_of(Peer)
             || Peer <- maps:get(Name, persistent_term:get({?MODULE, services}, #{}), [])],
    on_peer(Since, fun() -> found(Nodes, Name, Hash, Deadline, 'NotListed') end).

found([], _Name, _Hash, _Deadline, Last) ->
    {'Left', Last};
%% report §8.7: a node's carrier runs once its bindings have their values,
%% and before that no connection opens
found(_Nodes, _Name, _Hash, _Deadline, _Last) when node() =:= nonode@nohost ->
    {'Left', 'Unreachable'};
found([Node | Nodes], Name, Hash, Deadline, _Last) ->
    case ern_rt:remaining(Deadline) of
        0 ->
            {'Left', 'Timeout'};
        _ ->
            case asked(Node, Name, Hash, Deadline) of
                {found, Address} -> {'Right', Address};
                timeout -> {'Left', 'Timeout'};
                Error -> found(Nodes, Name, Hash, Deadline, Error)
            end
    end.

%% A peer's answer to a find, through an alias that takes one answer and
%% drops a late one; `Unreachable` where its gateway cannot be reached. An
%% answer that came before the alias went at the time's end is taken, so
%% that none is left in the caller's mailbox.
asked(Node, Name, Hash, Deadline) ->
    {Alias, MonitorRef} = ask(Node, fun(To) -> {find, Name, Hash, To} end),
    gateway_answer(Alias, MonitorRef, Deadline).

%% Report §12.6: a frame that asks Node's gateway for one answer, Body made
%% of the alias the answer comes through, which takes one answer and drops
%% a late one, sent from the asking process with the gateway watched, so
%% that a loss of the connection, or the node's end, which ends its
%% gateway, ends the wait: the alias and the watch, as a find, a
%% utilization and a restart's ask take them.
ask(Node, Body) ->
    Gateway = {ern_gateway, Node},
    MonitorRef = erlang:monitor(process, Gateway),
    Alias = erlang:alias([reply]),
    erlang:send(Gateway, {ern_frame, erlang:self(), Body(Alias)}),
    {Alias, MonitorRef}.

%% Appendix E.21: a wait on a peer's answer that is no call, a find's, a
%% spawn's or a utilization's, begun at Since, which Process.status reads
%% as a call with a limit (ern_rt:peer_wait/1).
on_peer(Since, Wait) ->
    ern_rt:peer_wait(Since),
    try Wait() after ern_rt:peer_waited() end.

%% Report §8.6: the gateway's answer, waited for inside foreign code for
%% the look, since a peer's answer is none it sees coming.
gateway_answer(Alias, MonitorRef, Deadline) ->
    ern_rt:entered_foreign(),
    try alias_answer(Alias, MonitorRef, Deadline) after ern_rt:left_foreign() end.

%% The answer through the alias, `Unreachable` at the gateway's end, or
%% timeout.
alias_answer(Alias, MonitorRef, Deadline) ->
    receive
        {Alias, Answer} ->
            erlang:demonitor(MonitorRef, [flush]),
            Answer;
        {'DOWN', MonitorRef, process, _, _} ->
            erlang:unalias(Alias),
            'Unreachable'
    after ern_rt:remaining(Deadline) ->
        case ern_rt:remaining(Deadline) of
            0 ->
                erlang:unalias(Alias),
                erlang:demonitor(MonitorRef, [flush]),
                receive {Alias, Answer} -> Answer after 0 -> timeout end;
            _ ->
                alias_answer(Alias, MonitorRef, Deadline)
        end
    end.

%% Report §8.7, Appendix E.27: a process started on the peer named, running
%% the function the frame names, its address answered, or a failure, within
%% the time; spawn/3 and spawn_monitored/4 are the declarations', which the
%% compiler calls with the function's identity and captures in place of the
%% function (ern_emitter's spawned/2), and the spawn's site after them.
-spec spawn(binary(), fun(), integer()) -> no_return().
spawn(_Name, _Function, _Ms) ->
    erlang:error(spawn_without_site).

-spec spawn(binary(), spawned(), integer(), binary()) -> {'Right', pid()} | {'Left', term()}.
spawn(Name, Spawned, Ms, Site) ->
    spawned(Name, Spawned, none, Ms, Site).

-spec spawn_monitored(binary(), fun(), fun(), integer()) -> no_return().
spawn_monitored(_Name, _Function, _Wrap, _Ms) ->
    erlang:error(spawn_without_site).

-spec spawn_monitored(binary(), spawned(), fun(), integer(), binary()) ->
          {'Right', pid()} | {'Left', term()}.
spawn_monitored(Name, Spawned, Wrap, Ms, Site) ->
    spawned(Name, Spawned, Wrap, Ms, Site).

%% The spawn: its frame to the peer's gateway, carrying the milliseconds
%% the spawner waits, by which the peer's exchange gives up a reach that
%% does not arrive (ern_exchange), whose answer comes through this node's
%% gateway to the waiting process while it waits; a monitored spawn's
%% process waits on the peer until its monitor is made, so that it is
%% monitored from its start, and a failed one leaves no monitor. One given
%% 0 or less has run out as it begins, nothing sent (Appendix E.0 rule 8).
spawned(Name, Spawned, Wrap, Ms, Site) ->
    case node_of(Name) of
        none ->
            {'Left', 'NotListed'};
        _ when node() =:= nonode@nohost ->
            {'Left', 'Unreachable'};
        _ when Ms =< 0 ->
            {'Left', 'Timeout'};
        Node ->
            Since = ern_rt:monotonic(),
            Deadline = ern_rt:deadline(Since, Ms),
            Ref = make_ref(),
            true = ets:insert(?SPAWNS, {{Node, Ref}, erlang:self(),
                                        erlang:unique_integer([monotonic])}),
            Gateway = {ern_gateway, Node},
            MonitorRef = erlang:monitor(process, Gateway),
            erlang:send(Gateway, {ern_frame, erlang:self(),
                                  #spawn{ref = Ref, function = Spawned, site = Site,
                                         monitored = Wrap =/= none, ms = Ms}}),
            ern_rt:entered_foreign(),
            Answer = try on_peer(Since,
                                 fun() -> spawn_answer({Node, Ref}, MonitorRef, Deadline) end)
                     after ern_rt:left_foreign()
                     end,
            erlang:demonitor(MonitorRef, [flush]),
            started(Answer, Ref, Wrap, Name)
    end.

spawn_answer({_, Ref} = Key, MonitorRef, Deadline) ->
    receive
        {Ref, Answer} ->
            Answer;
        {'DOWN', MonitorRef, process, _, _} ->
            given_up(Key, 'Unreachable')
    after ern_rt:remaining(Deadline) ->
        case ern_rt:remaining(Deadline) of
            0 -> given_up(Key, 'Timeout');
            _ -> spawn_answer(Key, MonitorRef, Deadline)
        end
    end.

%% The wait given up: where this node's gateway has taken the row, its
%% answer, or the loss's `Unreachable` (lost/2), is on its way here and is
%% taken; otherwise none will come, and a late one ends the process it
%% names.
given_up({_, Ref} = Key, Error) ->
    case ets:take(?SPAWNS, Key) of
        [_] -> {failed, Error};
        [] -> receive {Ref, Answer} -> Answer end
    end.

started({spawned, Pid}, _Ref, none, _Name) ->
    {'Right', Pid};
started({spawned, Pid}, Ref, Wrap, _Name) ->
    ern_rt:monitor(Pid, Wrap),
    Pid ! {ern_go, Ref},
    {'Right', Pid};
started({failed, {'NotLoaded', Lack}}, _Ref, _Wrap, Name) ->
    {'Left', {'NotLoaded', lacked_text(Lack, Name)}};
started({failed, Error}, _Ref, _Wrap, _Name) ->
    {'Left', Error}.

%% Report §8.7, Appendix E.27: a function run on the peer named, in a
%% process started there as a spawn starts one, its value answered within
%% the time, or a failure, and a fault in it the caller's. compute/3 is the
%% declaration's, which the compiler calls with the function's identity and
%% captures in place of the function (ern_emitter's spawned/2) and the
%% compute's site after them.
-spec compute(binary(), fun(), integer()) -> no_return().
compute(_Name, _Function, _Ms) ->
    erlang:error(compute_without_site).

-spec compute(binary(), spawned(), integer(), binary()) -> {'Right', term()} | {'Left', term()}.
compute(Name, Spawned, Ms, Site) ->
    case node_of(Name) of
        none ->
            {'Left', 'NotListed'};
        _ when node() =:= nonode@nohost ->
            {'Left', 'Unreachable'};
        Node ->
            computed(Node, Name, Spawned, Ms, Site)
    end.

%% Report §8.7, Appendix E.27: a function run on a peer the node picks by
%% the utilizations it holds (pick/0), as compute/4 runs it on the peer
%% named once the pick is made; `NotListed` where no peer is listed, and
%% `Unreachable` where none has a utilization to use. compute_anywhere/2 is
%% the declaration's, which the compiler calls as it calls compute/3's.
-spec compute_anywhere(fun(), integer()) -> no_return().
compute_anywhere(_Function, _Ms) ->
    erlang:error(compute_without_site).

-spec compute_anywhere(spawned(), integer(), binary()) -> {'Right', term()} | {'Left', term()}.
compute_anywhere(Spawned, Ms, Site) ->
    case pick() of
        {picked, Node, Name} -> computed(Node, Name, Spawned, Ms, Site);
        Error -> {'Left', Error}
    end.

%% The compute on the peer's node, whose frame is the call's first note,
%% carrying the milliseconds the caller waits as a spawn's frame does, and
%% whose wait is a call's (ern_rt:compute/4); a fault it carries back names
%% the peer by Name and the compute by its site (§8.7). One given 0 or less
%% has run out as it begins, nothing sent (Appendix E.0 rule 8).
computed(_Node, _Name, _Spawned, Ms, _Site) when Ms =< 0 ->
    {'Left', 'Timeout'};
computed(Node, Name, Spawned, Ms, Site) ->
    ern_rt:compute(Node, fun(Alias) ->
                             #compute{alias = Alias, function = Spawned, site = Site, ms = Ms}
                         end, ern_rt:deadline(Ms), {Name, Site}).

%% Report Appendix E.27: the peer a compute that names none runs on, the one
%% picked: of the peers whose utilization this node may use, each heard from
%% within two of its own intervals, which its telling or its answer
%% carried, so that a peer that tells seldom is as usable as one that tells
%% often, two drawn at random by the host, and the less busy taken, the
%% first drawn of two equally busy, and one taken as it is; `NotListed`
%% where no peer is listed, and `Unreachable` where none has a utilization
%% to use, in an initializer among them, before the node holds any. The
%% peer is answered by its name on the carrier and the name the
%% configuration lists it under as it was picked, which a compute's carried
%% fault names. A read of the peers' rows and a draw, and no frame (§10).
%% Exported for its tests.
-spec pick() -> {picked, node(), binary()} | 'NotListed' | 'Unreachable'.
pick() ->
    case peers() of
        [] ->
            'NotListed';
        Names ->
            Now = ern_rt:monotonic(),
            drawn(list_to_tuple([{Utilization, Node, Name}
                                 || Name <- Names, Node <- [node_of(Name)],
                                    {Utilization, At, Interval} <- held_utilization(Node),
                                    Now - At =< 2 * Interval]))
    end.

%% Report Appendix E.27: two of the usable peers drawn at random, one after
%% the other, and the second taken where it is less busy than the first, the
%% first otherwise, so that of two equally busy the first drawn is taken,
%% either of the two as the draw falls.
drawn({}) ->
    'Unreachable';
drawn({{_, Node, Name}}) ->
    {picked, Node, Name};
drawn(Usable) ->
    Count = tuple_size(Usable),
    First = rand:uniform(Count),
    Second = case rand:uniform(Count - 1) of
                 Drawn when Drawn >= First -> Drawn + 1;
                 Drawn -> Drawn
             end,
    {FirstUtilization, FirstNode, FirstName} = element(First, Usable),
    case element(Second, Usable) of
        {SecondUtilization, SecondNode, SecondName} when SecondUtilization < FirstUtilization ->
            {picked, SecondNode, SecondName};
        _ ->
            {picked, FirstNode, FirstName}
    end.

%% Report §12.6, Appendix E.27: how busy the peer named is, the Float its
%% gateway answers through an alias, as a find's is answered, within the
%% time; `Unreachable` where its gateway cannot be reached
%% (utilization_answered/2), and `Timeout`, nothing sent, where the time is
%% 0 or less (Appendix E.0 rule 8).
%%
%% The hold always finds the table: the node asks a peer only once it is on
%% the carrier, whose start starts the gateway, which makes the table,
%% first (ern_carrier:start/1); before then, in an initializer among them,
%% it answers `Unreachable` here.
-spec utilization(binary(), integer()) -> {'Right', float()} | {'Left', atom()}.
utilization(Name, Ms) ->
    case node_of(Name) of
        none ->
            {'Left', 'NotListed'};
        _ when node() =:= nonode@nohost ->
            {'Left', 'Unreachable'};
        _ when Ms =< 0 ->
            {'Left', 'Timeout'};
        Node ->
            Since = ern_rt:monotonic(),
            Deadline = ern_rt:deadline(Since, Ms),
            {Alias, MonitorRef} = ask(Node, fun(To) -> {utilization, To} end),
            utilization_answered(
              Node, on_peer(Since, fun() -> gateway_answer(Alias, MonitorRef, Deadline) end))
    end.

%% Report §12.6, Appendix E.27: what `Peer.utilization` answers for the
%% Answer of Node's gateway. A peer that tells this node answers the
%% interval of its tellings beside its Float, and the answer is held as a
%% telling is before it is answered (hold_answer/3), where it passes the
%% check a telling passes (ern_gateway), a utilization of 0.0 or above and
%% an interval of 1 or more; an attached shell's own node tells none and
%% answers the Float alone, which is not held, and no other answer is held.
%% Exported for its test.
-spec utilization_answered(node(), term()) -> {'Right', float()} | {'Left', atom()}.
utilization_answered(Node, {Utilization, Interval})
  when is_float(Utilization), Utilization >= 0.0, is_integer(Interval), Interval >= 1 ->
    ok = hold_answer(Node, Utilization, Interval),
    {'Right', Utilization};
utilization_answered(_, {Utilization, _}) when is_float(Utilization) ->
    {'Right', Utilization};
utilization_answered(_, Utilization) when is_float(Utilization) ->
    {'Right', Utilization};
utilization_answered(_, timeout) ->
    {'Left', 'Timeout'};
utilization_answered(_, Error) ->
    {'Left', Error}.

%% Report §8.7: the peers this node lists, in the configuration's order.
-spec peers() -> [binary()].
peers() ->
    persistent_term:get({?MODULE, names}, []).

%% Report Appendix E.27: the utilizations this node holds, each listed
%% peer's name, its utilization and the milliseconds since its telling or
%% its answer came, in the configuration's order; a peer not heard from is
%% left out, and a utilization too old for a pick to use is answered as it
%% is, with its age.
-spec utilizations() -> [{binary(), float(), integer()}].
utilizations() ->
    Now = ern_rt:monotonic(),
    [{Name, Utilization, Now - At}
     || Name <- peers(), {Utilization, At, _} <- held_utilization(node_of(Name))].

%% The utilization a peer last told or answered, with its moment and the
%% peer's interval, or none: none heard, or no table, on a node started
%% without `--config-dir` and in an initializer, before the gateway starts.
held_utilization(Node) ->
    try ets:lookup(?UTILIZATIONS, Node) of
        [{_, Utilization, At, Interval}] -> [{Utilization, At, Interval}];
        [] -> []
    catch
        error:badarg -> []
    end.

%% Report Appendix E.27, §7.4, §12.8: the utilization this node tells its
%% peers and answers them from now on, set by its program, on the node's
%% scale, 1.0 every scheduler busy and above it work waiting, at or above
%% 0.0; one below faults the caller.
-spec set_utilization(float()) -> 'Unit'.
set_utilization(Utilization) when Utilization >= 0.0 ->
    ok = ern_rt:set_utilization(Utilization),
    'Unit';
set_utilization(_Utilization) ->
    ern_rt:fault(<<"a utilization is 0.0 or above">>).

%% Report Appendix E.27: a peer's telling, held by the gateway as it comes,
%% or its answer to an ask, held by the process that asked (hold_answer/3):
%% its utilization, the moment it came and the peer's interval, in place of
%% the one before.
-spec hold_utilization(node(), float(), pos_integer()) -> ok.
hold_utilization(Node, Utilization, Interval) ->
    Row = {Node, Utilization, ern_rt:monotonic(), Interval},
    true = ets:insert(?UTILIZATIONS, Row),
    ok.

%% Report Appendix E.27, §8.7: a peer's answer to an ask, held as a telling
%% is by the process that asked, and dropped again where the peer's
%% connection is gone, since the gateway drops the peer's row at its loss
%% and that drop may come between the answer and the hold. The host takes
%% the connection out of nodes(connected) before it sends the `nodedown`
%% the gateway drops the row at, and holds a new connection's `nodeup` until
%% that `nodedown` is sent (erts_do_net_exits and suspended_nodeup in OTP's
%% dist.c): a row held after the drop is seen here as no longer connected
%% and dropped, and one held before it the drop removes. A connection
%% opened again between the answer and the hold keeps the answer as that
%% connection's, until the peer's next telling replaces it. Exported for
%% its test.
-spec hold_answer(node(), float(), pos_integer()) -> ok.
hold_answer(Node, Utilization, Interval) ->
    ok = hold_utilization(Node, Utilization, Interval),
    case lists:member(Node, nodes(connected)) of
        true -> ok;
        false -> drop_utilization(Node)
    end.

%% Report §8.7: a peer's utilization dropped at its loss, with its
%% connection.
-spec drop_utilization(node()) -> ok.
drop_utilization(Node) ->
    true = ets:delete(?UTILIZATIONS, Node),
    ok.

%%
%% The gateway's work
%%

%% Report §12.6: a frame a peer sent, read by the gateway's worker for that
%% peer, each field of it checked. A find is answered at once. A spawn is
%% started through this node's runtime, or answered `NotLoaded(text)`,
%% `text` what this node lacked, which the gateway says; a compute so too,
%% its process answering its caller, the gateway having noted it as it came
%% (ern_rt:note_compute/2). A spawn or a compute of a function this node
%% lacks gives the identity the exchange asks the peer for (ern_exchange),
%% which answers it, with `none`, or with what the node lacked of a
%% function it holds and lacks again (ern_code:is_lacked/1). A spawn's
%% answer is handed to the process that waits for it, where it lives, or
%% else its process is ended.
%%
%% A message to an adapted address this node made, the address and the
%% message, the worker hands to the process it keeps for the address
%% (ern_rt:kept/1), so that it goes on with the next frame while the
%% function is applied. A kill of a process of this node the runtime
%% started this node carries out as its own kill (ern_rt:kill/1), one of
%% any other process doing nothing: a process of the runtime's own, a
%% foreign one, and one that has ended since the peer sent it. A restart of
%% the peer's process that sent the frame is told to this node's restart
%% monitors of it and answered once every delivery has ended, which the
%% worker waits for, and that answer is handed to the restarting process of
%% this node that waits for it.
%%
%% A find, a spawn or a compute is asked of the run in progress, and one
%% that comes while none is answers `Unreachable`: between two runs of
%% `ern test` over a directory, in one host, and from the moment a run's end
%% ends its program's processes, through the flush that follows (§8.7,
%% ern_rt:asked_of_run/1). Any other frame is one the gateway cannot read;
%% the gateway answers a utilization itself, and hands the exchange's four
%% to the exchange.
-spec frame(pid(), term()) ->
          ok | unreadable | {not_loaded, spawn | compute, binary(), iodata()}
          | {exchange, identity(), none | lack()} | {adapted, ern_rt:address(), term()}
          | {restart_waits, [pid()], fun(() -> term())}.
%% report §12.6: a find is answered through the asker's alias, which is of
%% the peer's node, so that a frame naming another node's is one this node
%% cannot read, as a compute's is
frame(From, {find, Name, Hash, Alias})
  when is_binary(Name), is_binary(Hash), is_reference(Alias), node(Alias) =:= node(From) ->
    Answer = case ern_rt:asked_of_run({offered, Name, Hash}) of
                 {answered, Offered} -> Offered;
                 none -> 'Unreachable'
             end,
    Alias ! {Alias, Answer},
    ok;
%% report §12.6: a spawn's site is the spawner's words, read as UTF-8 here,
%% once, as the frame arrives: a site that is not is a frame no compiler
%% writes, which this node cannot read
frame(From, #spawn{ref = Ref, function = Spawned, site = Site, monitored = Monitored, ms = Ms})
  when is_reference(Ref), is_binary(Site), is_boolean(Monitored), is_integer(Ms) ->
    with_function(Spawned, Site,
                  fun(Found) ->
                      case spawned_here(Found, Ref, From, Monitored, Site) of
                          {exchange, _, _} = Exchange ->
                              Exchange;
                          {Answer, Read} ->
                              erlang:send({ern_gateway, node(From)},
                                          {ern_frame, erlang:self(), {answer, Ref, Answer}}),
                              Read
                      end
                  end);
%% report §12.6: a compute's site, read as a spawn's is
frame(From, #compute{alias = Alias, function = Spawned, site = Site, ms = Ms})
  when is_reference(Alias), node(Alias) =:= node(From), is_binary(Site), is_integer(Ms) ->
    with_function(Spawned, Site,
                  fun(Found) ->
                      case computed_here(Found, Alias, From, Site) of
                          {exchange, _, _} = Exchange ->
                              Exchange;
                          {started, Read} ->
                              Read;
                          {{failed, Error}, Read} ->
                              ern_rt:computed(Alias, Error),
                              Read
                      end
                  end);
frame(From, {answer, Ref, {spawned, Pid} = Answer})
  when is_reference(Ref), is_pid(Pid), node(Pid) =:= node(From) ->
    answered(From, Ref, Answer);
frame(From, {answer, Ref, {failed, 'Unreachable'} = Answer}) when is_reference(Ref) ->
    answered(From, Ref, Answer);
%% report §12.6: a peer's reason, its words, a limit's words, and what it
%% lacked, the names of a lack/0, read as UTF-8 as a site is
frame(From, {answer, Ref, {failed, {Tag, Text}} = Answer})
  when is_reference(Ref), Tag =:= 'Other' orelse Tag =:= 'AtLimit' ->
    case is_text(Text) of
        true -> answered(From, Ref, Answer);
        false -> unreadable
    end;
frame(From, {answer, Ref, {failed, {'NotLoaded', Lack}} = Answer}) when is_reference(Ref) ->
    case is_lack(Lack) of
        true -> answered(From, Ref, Answer);
        false -> unreadable
    end;
frame(_From, {adapted, {adapted, Function, _Target, Maker, Launch} = Address, Message})
  when is_function(Function, 1), is_pid(Maker), node(Maker) =:= node(), is_reference(Launch) ->
    {adapted, Address, Message};
%% report §6.9, §12.6: a peer's kill, carried out as the runtime's own,
%% which no full table of the host's stops (ern_rt:killed/2)
frame(_From, {kill, Pid}) when is_pid(Pid), node(Pid) =:= node() ->
    case ern_rt:is_started(Pid) of
        true -> ern_rt:killed(Pid, {ern, killed});
        false -> ok
    end;
%% report §8.7, *A restart*: "Each node told delivers `Restarted` through
%% the wraps of the restart monitors it holds and answers once every
%% delivery has ended, at once where it holds none": the restart of From,
%% the process that sent the frame, told to this node's restart monitors
%% of it (ern_rt:peer_restarted/1), and answered through the alias it
%% carries by a frame to its node's gateway, over the connection that
%% stands, since a loss has ended the wait where none does; the worker
%% waits for the deliveries and then answers
frame(From, {restarted, Alias}) when is_reference(Alias), node(Alias) =:= node(From) ->
    Frame = {ern_frame, erlang:self(), {watchers_told, Alias}},
    Answer = fun() -> erlang:send({ern_gateway, node(From)}, Frame, [noconnect]) end,
    case ern_rt:peer_restarted(From) of
        [] ->
            _ = Answer(),
            ok;
        Deliveries ->
            {restart_waits, Deliveries, Answer}
    end;
%% report §12.6, *A restart's frames*: a peer's answer that its watchers have been
%% told of a restart here, handed to the restarting process through its
%% alias, which takes one answer (watchers_told/1), as `{watchers_told,
%% Alias}`, a shape no call's wait takes, so that an alias a peer names
%% wrongly faults no caller
frame(_From, {watchers_told, Alias}) when is_reference(Alias), node(Alias) =:= node() ->
    Alias ! {watchers_told, Alias},
    ok;
frame(_From, _Body) ->
    unreadable.

%% Report §12.6: what a spawn's or a compute's frame does with the function
%% it names, read once as the frame arrives, its site the spawner's words,
%% read as UTF-8: a frame whose site is not is one no compiler writes,
%% which this node cannot read; the exchange where this node lacks the
%% function; and Start of the function found.
with_function(Spawned, Site, Start) ->
    case ern_fs:is_utf8(Site) andalso process_function(Spawned) of
        false -> unreadable;
        unreadable -> unreadable;
        {lacks, Identity} -> {exchange, Identity, none};
        #found{} = Found -> Start(Found)
    end.

%% Report §12.6, *A restart's frames*: the restart's ask of Node, which
%% watchers_told/1 waits on: the frame `restarted` to the node's gateway,
%% from the restarting process, carrying an alias of the process's that the
%% answer comes back through, which takes one answer; the gateway watched,
%% so that a loss of the connection, or the node's end, which ends its
%% gateway, ends the wait. A connection lost since the host listed the
%% monitor is dialed by the watch, as the next operation towards a peer
%% dials one, and the node answers at once, since its monitors of the
%% process went with the loss.
-spec restart_told(node()) -> {reference(), reference()}.
restart_told(Node) ->
    ask(Node, fun(To) -> {restarted, To} end).

%% Report §8.7, *A restart*, §12.6: the restart's wait on one node's answer that
%% its watchers have been told, which this node's gateway hands to the
%% alias (frame/2), or on the end of the watch on that node's gateway, a
%% loss or the node's end; "the answer comes through an alias of the
%% restarting process's, which takes one answer and is let go when the
%% wait ends, so nothing of the wait reaches the new run": an answer that
%% came before the watch's end is taken, and one that comes after is
%% dropped at the alias let go. Report §8.6: a peer's answer is none the
%% look sees coming.
-spec watchers_told({reference(), reference()}) -> ok.
watchers_told({Alias, MonitorRef}) ->
    ern_rt:entered_foreign(),
    try
        receive
            {watchers_told, Alias} ->
                erlang:demonitor(MonitorRef, [flush]);
            {'DOWN', MonitorRef, process, _, _} ->
                erlang:unalias(Alias),
                receive {watchers_told, Alias} -> true after 0 -> true end
        end
    after
        ern_rt:left_foreign()
    end,
    ok.

%% A process a peer's spawn starts here, where this node holds the function
%% and every module its reach's foreign declarations call, and the run in
%% progress holds the value of every binding its reach names, each as the
%% code of the unit that runs it reads it (ern_code:called/1), its row
%% keeping the peer's node, which its fault's line names (§11.2); else
%% `NotLoaded(text)`, `text` what this node lacked, the first met,
%% `Unreachable` where no run is in progress to start it, or `AtLimit` with
%% the host's class and reason where its table of processes is full
%% (ern_io:limited/0), answered as a spawn of its own faults, since the
%% peer's spawn faults for nothing the peer does (§7.4, §12.5, Appendix
%% E.27); the exchange answers one so too (ern_exchange).
spawned_here(#found{function = Function, held = Held} = Found, Ref, From, Monitored, Site) ->
    Released = released_by_spawner(Function, Ref, From, Monitored),
    case started_here(spawn, Found, Site, {spawn, Released, Held, Site, node(From)}) of
        {started, Pid} -> {{spawned, Pid}, ok};
        Failed -> Failed
    end.

%% Report §8.7, Appendix E.27: a process a peer's compute starts here as a
%% spawn's is started, where this node would start it for a spawn, which
%% runs the function and answers the caller itself; else `NotLoaded(text)`
%% with what this node lacked, or `Unreachable` where no run is in progress
%% to start it, or where the compute's note has gone before its process could
%% start, its caller no longer waiting, or never was written, the compute
%% having come between two runs (ern_rt:asked_of_run/1), or `AtLimit` where
%% its table of processes is full (ern_io:limited/0).
computed_here(#found{function = Function, held = Held} = Found, Alias, From, Site) ->
    case started_here(compute, Found, Site,
                      {compute, Function, Held, Site, node(From), From, Alias}) of
        {started, _} -> {started, ok};
        Failed -> Failed
    end.

%% Report §8.7, Appendix E.27: the process a peer's spawn or compute, Kind,
%% asks the run in progress to start, Asked, where this node has every host
%% function the reach's foreign declarations call: `{started, Pid}`, or what
%% the peer is answered, with what the node says of it, where none starts,
%% as spawned_here/5 and computed_here/4 say.
started_here(Kind, #found{held = #held_function{unit = Unit, reach = {_, Foreigns}},
                          identity = Identity}, Site, Asked) ->
    case absent_host_function(Unit, Foreigns) of
        none ->
            case ern_rt:asked_of_run(Asked) of
                {answered, Pid} when is_pid(Pid) -> {started, Pid};
                {answered, over} -> {{failed, 'Unreachable'}, ok};
                {answered, {absent, Binding}} -> not_loaded(Kind, Identity, Site, absent(Binding));
                {answered, system_limit} -> {{failed, ern_io:limited()}, ok};
                none -> {{failed, 'Unreachable'}, ok}
            end;
        Lack ->
            not_loaded(Kind, Identity, Site, Lack)
    end.

%% Report §12.7: a spawn or a compute refused for Lack: the exchange that
%% links the function anew, where this node lacks it again
%% (ern_code:is_lacked/1), and else
%%
%% Report §8.7, §12.5, §11.2: the `NotLoaded` that carries what this node
%% lacked, Lack, of which the spawner makes its text (lacking/1); and what
%% the gateway says of the spawn or the compute after `was not loaded:`,
%% the same words with `here` (lacked_text/2), the site the caller's words
%% as they came, read as UTF-8 as the frame arrived (frame/2), and written
%% as they are, as a fault's line and the end's lines write a site.
not_loaded(Kind, Identity, Site, Lack) ->
    case ern_code:is_lacked(key(Identity)) of
        true -> {exchange, Identity, Lack};
        false -> {{failed, lacking(Lack)}, {not_loaded, Kind, Site, lacked_text(Lack, here)}}
    end.

%% Report §8.7, §12.7: the `NotLoaded` a peer is answered, carrying what
%% this node lacked as data, of which the peer's node makes the text that
%% names this node (lacked_text/2).
-spec lacking(lack()) -> {'NotLoaded', lack()}.
lacking(Lack) ->
    {'NotLoaded', Lack}.

%% Report §8.7, Appendix E.1: what a node lacked, as the words of
%% `NotLoaded`'s text and of the node's own line, one writer for both:
%% Where is `here` on the node that lacked it, whose line names its host
%% `the host`, and the name the asking node's configuration gives the peer
%% on that node, `on the peer b` and `its host`. Each name of a lack is
%% the peer's text, its controls shown once more where it crosses.
-spec lacked_text(lack(), here | binary()) -> binary().
lacked_text(Lack, Where) ->
    ern_show:controls(iolist_to_binary(lacked_words(Lack, Where)), line).

lacked_words({binding, Named}, Where) ->
    ["the binding ", Named, " has no value ", where(Where)];
lacked_words({module, Named, Module}, Where) ->
    [called_module(Module, Named), "is not ", where(Where)];
lacked_words({refused, Named, Module}, here) ->
    [called_module(Module, Named), "is here and the host refused it"];
lacked_words({refused, Named, Module}, Peer) ->
    [called_module(Module, Named), "is ", where(Peer), " and its host refused it"];
lacked_words({function, Named, Module, Function}, Where) ->
    [called_module(Module, Named), "has no function ", Function, " ", where(Where)];
lacked_words({undeclared, Named}, here) ->
    ["this node does not have ", Named];
lacked_words({undeclared, Named}, Peer) ->
    ["the peer ", Peer, " does not have ", Named];
lacked_words({arrived_without, Named, Module}, Where) ->
    [called_module(Module, Named), "was not ", where(Where), " when its code arrived"].

where(here) -> "here";
where(Peer) -> ["on the peer ", Peer].

%% Report §12.6: whether a peer's answer of what it lacked is one a peer's
%% runtime writes, each name text, read as UTF-8 as a site is (frame/2,
%% ern_rt's answer_taken/1).
-spec is_lack(term()) -> boolean().
is_lack({Kind, Named}) when Kind =:= binding; Kind =:= undeclared ->
    is_text(Named);
is_lack({Kind, Named, Module}) when Kind =:= module; Kind =:= refused;
                                    Kind =:= arrived_without ->
    is_text(Named) andalso is_text(Module);
is_lack({function, Named, Module, Function}) ->
    is_text(Named) andalso is_text(Module) andalso is_text(Function);
is_lack(_) ->
    false.

is_text(Text) ->
    is_binary(Text) andalso ern_fs:is_utf8(Text).

%% Report §8.7, §12.5: a spawn or a compute frame, read by frame/2 and handed to
%% the exchange, that this node starts no process for, answered with Error,
%% `NotLoaded(text)`, `AtLimit(text)` or `Other(text)`, as frame/2 answers
%% one; and what the node says of it, Lacked being what it lacked or why it
%% did not start it.
-spec failed(pid(), #spawn{} | #compute{},
             {'NotLoaded', lack()} | {'AtLimit' | 'Other', binary()}, iodata()) ->
          {not_loaded, spawn | compute, binary(), iodata()}.
failed(From, #spawn{ref = Ref} = Body, Error, Lacked) ->
    erlang:send({ern_gateway, node(From)},
                {ern_frame, erlang:self(), {answer, Ref, {failed, Error}}}),
    unstarted(Body, Lacked);
failed(_From, #compute{alias = Alias} = Body, Error, Lacked) ->
    ern_rt:computed(Alias, Error),
    unstarted(Body, Lacked).

%% Report §12.5: what the node says of a spawn or a compute frame, read by
%% frame/2, that it starts no process for, Lacked being what it lacked or
%% why it did not start it, answered or not.
-spec unstarted(#spawn{} | #compute{}, iodata()) ->
          {not_loaded, spawn | compute, binary(), iodata()}.
unstarted(#spawn{site = Site}, Lacked) ->
    {not_loaded, spawn, Site, Lacked};
unstarted(#compute{site = Site}, Lacked) ->
    {not_loaded, compute, Site, Lacked}.

%% Report §12.6: the milliseconds the sender of a spawn or a compute frame,
%% read by frame/2, waits for its answer, which the frame carries.
-spec time_limit(#spawn{} | #compute{}) -> integer().
time_limit(#spawn{ms = Ms}) -> Ms;
time_limit(#compute{ms = Ms}) -> Ms.

%% Report §12.7: what this node lacks of a reach a peer gave, before any of
%% its code crosses, a lack/0, or none: the first foreign declaration whose
%% module is not here, or whose function is not in it, each a
%% #foreign_function{} whose names, its module and its function are text,
%% then the first binding without its value here, each `{QualifiedName,
%% Hash}`. The names are a peer's text, which makes no atom here where none
%% is; a host module or function is written as the host writes its atom
%% (host_name/1), and each name with its controls shown, as a foreign
%% function's name a spawn gives is.
-spec reach_lacked([{[binary()], binary()}], [#foreign_function{}]) -> lack() | none.
reach_lacked(Bindings, Foreigns) ->
    case first_lacked([foreign_lacked(Foreign) || Foreign <- Foreigns]) of
        none ->
            case [Binding || {QualifiedName, Hash} = Binding <- Bindings,
                             not has_value(QualifiedName, Hash)] of
                [] -> none;
                [Binding | _] -> absent(Binding)
            end;
        Lack ->
            Lack
    end.

%% Report §12.7: what this node lacks of a foreign declaration's
%% implementation (host_lacked/4), or none. A unit an exchange makes asks
%% it of each foreign function its definitions call beyond the reach
%% (ern_arrival).
-spec foreign_lacked(#foreign_function{}) -> host_lack() | none.
foreign_lacked(#foreign_function{qualified_name = QualifiedName, scheme = Scheme,
                                 host_module = HostModule, host_function = HostFunction}) ->
    host_lacked(HostModule, HostFunction, ern_canonical:scheme_arity(Scheme),
                qualified_text(QualifiedName)).

%% Report §8.7, §12.7: what this node lacks of the host's function a
%% foreign declaration calls, Named the declaration's name as a line writes
%% it: its module, a module here that the host refused to load, or the
%% function in it at the declaration's arity, a lack/0, or none; the module
%% is loaded first where it is on the code path, as the declaring module's
%% call would load it, so that its name and its functions' are atoms here
%% once it answers none.
-spec host_lacked(binary(), binary(), arity(), binary()) -> host_lack() | none.
host_lacked(HostModule, HostFunction, Arity, Named) ->
    Module = host_name(HostModule),
    case is_present(HostModule) andalso code:ensure_loaded(binary_to_atom(HostModule)) of
        {module, Loaded} ->
            Exported = case existing_atoms([HostFunction]) of
                           [Function] -> erlang:function_exported(Loaded, Function, Arity);
                           none -> false
                       end,
            case Exported of
                true ->
                    none;
                false ->
                    {function, Named, Module,
                     iolist_to_binary([host_name(HostFunction), "/", integer_to_list(Arity)])}
            end;
        %% report §8.7: a file here that the host refuses to load, whose
        %% reason the host's report beside the line gives (§12.3)
        {error, Refused} when Refused =/= nofile ->
            {refused, Named, Module};
        _ ->
            {module, Named, Module}
    end.

%% The host's module a line names first, written (host_name/1), by the
%% declaration that calls it.
called_module(Module, Named) ->
    ["the module ", Module, ", which ", Named, " calls, "].

%% Report Appendix E.27, §12.3: a host module or function, a peer's text or
%% the text of this node's atom, as the host writes the atom of that name,
%% quoted where the host quotes one, `'Elixir.Foo'`, as a cause names it
%% (ern_namespace:atom_text/1), making no atom; and on one line, its
%% controls shown (§11.2): the host escapes a control in a quoted name,
%% and writes a format character or a separator as itself.
host_name(Name) ->
    ern_show:controls(ern_namespace:atom_text(Name), line).

%% A qualified name as a line writes it, its segments atoms of this node's
%% or a peer's text, which may be any bytes, its controls shown, and a
%% session's namespace without the node's key (Appendix H).
qualified_text(QualifiedName) ->
    ern_show:controls(iolist_to_binary(lists:join(".",
                                                  ern_namespace:printed_segments(QualifiedName))),
                      line).

%% Whether a module a peer names by its text is on this node, loaded or
%% where the host loads it from (ern_code:present/1); one whose name is no
%% atom here is not loaded, and is looked for on the code path by its file.
is_present(HostModule) ->
    case existing_atoms([HostModule]) of
        [Module] -> ern_code:present(Module);
        none -> code:where_is_file(unicode:characters_to_list(HostModule) ++ ".beam")
                    =/= non_existing
    end.

%% Whether a binding a peer names has its value here, in a unit that holds
%% it, or as a constant a unit lists, by its hash (report §4.6); one whose
%% names are no atoms here is held nowhere but so.
has_value(QualifiedName, Hash) ->
    ern_code:is_constant(Hash)
        orelse case existing_atoms(QualifiedName) of
                   none -> false;
                   Names -> ern_code:absent_binding([{Names, Hash}]) =:= none
               end.

%% Report §8.7: the function a spawn or a compute frame names, as this node
%% runs it: the unit the code table answers for its identity, one in which
%% each binding its reach names has its value where a unit holds it so
%% (§11.2), runs it over the values it captured ('$spawned'/2), in the
%% process, and `restarting` runs it so; with that unit and the reach it
%% names, or the identity this node lacks, which the exchange asks for, a
%% foreign function's its qualified name as text, whose declaration
%% crosses, or unreadable where the frame names it in no way the compiler
%% writes. A peer's names make no atom here: the code table holds a foreign
%% function by its name as text.
process_function({restarting, 'Unlimited' = Limit, Inner})
  when element(1, Inner) =/= restarting ->
    restarting(Limit, process_function(Inner));
process_function({restarting, {'RestartLimit', Restarts, Within} = Limit, Inner})
  when is_integer(Restarts), is_integer(Within), element(1, Inner) =/= restarting ->
    restarting(Limit, process_function(Inner));
process_function({function, Hash} = Identity) when is_binary(Hash), byte_size(Hash) =:= 32 ->
    unit_function(Identity, []);
process_function({lambda, Hash, Position, Captures})
  when is_binary(Hash), byte_size(Hash) =:= 32, is_integer(Position), Position > 0,
       is_list(Captures) ->
    unit_function({lambda, Hash, Position}, Captures);
process_function({foreign, Names}) when is_list(Names), Names =/= [] ->
    case lists:all(fun(Name) -> is_binary(Name) andalso ern_fs:is_utf8(Name) end, Names) of
        false -> unreadable;
        true -> unit_function({foreign, Names}, [])
    end;
process_function(_) ->
    unreadable.

restarting(Limit, #found{function = Function} = Found) ->
    Found#found{function = ern_rt:restarting(Limit, Function)};
restarting(_, Other) ->
    Other.

%% The function a unit runs over the captures, where the unit's function
%% takes as many as came; a function of the identity that takes another
%% number is one no compiler writes a frame for.
unit_function(Identity, Captures) ->
    case ern_code:spawnable(key(Identity)) of
        #held_function{unit = Unit, function = Function, arity = Arity} = Held
          when length(Captures) =:= Arity ->
            #found{function = fun() -> Unit:'$spawned'(Function, Captures) end, held = Held,
                   identity = Identity};
        #held_function{} ->
            unreadable;
        none ->
            {lacks, Identity}
    end.

%% The key the code table holds an identity under (ern_code:spawnable/1).
-spec key(identity()) -> {hash, binary()} | {lambda, binary(), pos_integer()}
                         | {foreign, [binary()]}.
key({function, Hash}) -> {hash, Hash};
key(Identity) -> Identity.

existing_atoms(Names) ->
    try [binary_to_existing_atom(Name) || Name <- Names]
    catch error:badarg -> none
    end.

%% Report §8.7: the first foreign declaration of a reach whose host's
%% function this node lacks, as what it lacked (host_lacked/4), or none:
%% each found in the units the code of Unit, which runs the function,
%% calls (ern_code:called/1), one whose call a unit an exchange made linked
%% to a fault, the node lacking its module or its function as its code
%% arrived, by the declaration that unit records (ern_code:declared/2),
%% which names them.
absent_host_function(_Unit, []) ->
    none;
absent_host_function(Unit, QualifiedNames) ->
    Called = ern_code:called(Unit),
    first_lacked([lacked_host_function(Called, QualifiedName) || QualifiedName <- QualifiedNames]).

lacked_host_function(Called, QualifiedName) ->
    Named = qualified_text(QualifiedName),
    case ern_code:foreign(Called, QualifiedName) of
        [] ->
            case ern_code:declared(Called, QualifiedName) of
                [{_, #foreign_function{host_module = HostModule,
                                       host_function = HostFunction} = Declaration} | _] ->
                    linked_to_fault(Declaration#foreign_function{
                                      qualified_name = ern_namespace:text_segments(QualifiedName),
                                      host_module = ern_namespace:text_segment(HostModule),
                                      host_function = ern_namespace:text_segment(HostFunction)},
                                    Named);
                [] ->
                    {undeclared, Named}
            end;
        Implementations ->
            first_lacked([host_lacked(atom_to_binary(HostModule), atom_to_binary(HostFunction),
                                      Arity, Named)
                          || {_, {HostModule, HostFunction, Arity}} <- Implementations])
    end.

%% The first of what was asked after that this node lacks, or none.
first_lacked(Asked) ->
    case [Lack || Lack <- Asked, Lack =/= none] of
        [] -> none;
        [First | _] -> First
    end.

%% Report §12.7: what this node lacks of a declaration whose call a unit an
%% exchange made linked to a fault, as a spawn whose reach named it before
%% the code arrived is told; and where the module and the function have
%% come since, that they were not here when the code arrived, which the
%% unit's code still calls the fault for.
linked_to_fault(#foreign_function{host_module = HostModule} = Declaration, Named) ->
    case foreign_lacked(Declaration) of
        none -> {arrived_without, Named, host_name(HostModule)};
        Lack -> Lack
    end.

%% A binding of the reach without its value here, as what this node lacked.
-spec absent({[atom() | binary()], binary()}) -> {binding, binary()}.
absent({QualifiedName, _}) ->
    {binding, qualified_text(QualifiedName)}.

%% A spawn's answer, taken only from the peer the spawn went to: handed to
%% the process that waits for it, where it lives; where it does not, or none
%% waits, the process it names is ended.
answered(From, Ref, Answer) ->
    case ets:take(?SPAWNS, {node(From), Ref}) of
        [{_, Caller, _}] ->
            case erlang:is_process_alive(Caller) of
                true -> Caller ! {Ref, Answer};
                false -> ended(Answer)
            end;
        [] ->
            ended(Answer)
    end,
    ok.

%% Report §8.7: the spawns waiting on a peer whose connection is lost, once
%% the gateway's worker has read every frame that came before the loss:
%% each row written before the gateway learned of the loss, Order its place
%% in the order of the node's moments, goes, its waiter answered
%% `Unreachable`, as its own watch on the peer's gateway answers it, so
%% that no row outlives a waiter that died. A row written later is a spawn
%% whose wait began after the loss, its frame gone on the connection opened
%% again, which the loss does not end. A row its waiter took first is its
%% own.
-spec lost(node(), integer()) -> ok.
lost(Node, Order) ->
    lists:foreach(fun({{_, Ref} = Key, Caller, _}) ->
                      case ets:take(?SPAWNS, Key) of
                          [_] -> Caller ! {Ref, {failed, 'Unreachable'}};
                          [] -> ok
                      end
                  end, ets:select(?SPAWNS, [{{{Node, '_'}, '_', '$1'}, [{'<', '$1', Order}],
                                             ['$_']}])).

%% Report Appendix E.27: a process the spawner no longer waits for is ended
%% as its answer arrives.
ended({spawned, Pid}) -> ern_rt:kill(Pid);
ended({failed, _}) -> ok.

%% The function a spawned process runs, released by the spawner: a
%% monitored spawn's waits until the spawner has made its monitor, and ends
%% where the spawner ends first. Report §8.6: the spawner's word comes from
%% a peer, which the look does not see coming, so the wait is inside
%% foreign code for it.
released_by_spawner(Function, _Ref, _Spawner, false) ->
    Function;
released_by_spawner(Function, Ref, Spawner, true) ->
    fun() ->
        MonitorRef = erlang:monitor(process, Spawner),
        ern_rt:entered_foreign(),
        Word = try spawner_word(Ref, MonitorRef) after ern_rt:left_foreign() end,
        case Word of
            go -> Function();
            ended -> ok
        end
    end.

%% The spawner's word that its monitor is made, or its end.
spawner_word(Ref, MonitorRef) ->
    receive
        {ern_go, Ref} ->
            erlang:demonitor(MonitorRef, [flush]),
            go;
        {'DOWN', MonitorRef, process, _, _} ->
            ended
    end.
