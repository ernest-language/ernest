%% A node's carrier (report §12.5): its name on the carrier, the floor's
%% cookie, the flags its host boots with, the rule that accepts a peer
%% by its key, and the lines it says. Real nodes on one machine are
%% test/ern_nodes_tests.erl's.
-module(ern_carrier_tests).

-export([counted_at_a_full_table/0, dialed_at_a_full_port_table/0]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("public_key/include/public_key.hrl").
-include_lib("nodes/include/ern_node.hrl").

tmp() ->
    ern_helpers:tmp("ern_carrier_").

%% A configuration directory `ern config` made, read.
configured() ->
    Dir = filename:join(tmp(), "node"),
    _ = ern_node:create(Dir, "0.0.0.0:8654", fun(_) -> ok end),
    ern_node:read(Dir).

certificate(#configuration{config_dir = Dir}) ->
    {ok, Pem} = file:read_file(filename:join(Dir, "certificate.pem")),
    [{'Certificate', Der, not_encrypted}] = public_key:pem_decode(Pem),
    public_key:pkix_decode_cert(Der, otp).

digest(Key) ->
    binary_to_list(binary:encode_hex(crypto:hash(sha256, Key), lowercase)).

%% report §12.5: a node's name on the carrier is a constant at the host its
%% key gives, the key's SHA-256 digest as two labels of 32 hexadecimal
%% digits, holding no network address; its certificate names that host and
%% no other, as the host's check of a name reads it
name_test() ->
    #configuration{public_key = Key} = Configuration = configured(),
    {First, Second} = lists:split(32, digest(Key)),
    ?assertEqual(First ++ "." ++ Second, ern_carrier:host(Key)),
    ?assertEqual(list_to_atom("ernest@" ++ First ++ "." ++ Second), ern_carrier:name(Key)),
    Certificate = certificate(Configuration),
    ?assert(ern_carrier:names_own_host(Certificate)),
    ?assert(public_key:pkix_verify_hostname(Certificate, [{dns_id, ern_carrier:host(Key)}])),
    Other = (configured())#configuration.public_key,
    ?assertNot(public_key:pkix_verify_hostname(Certificate, [{dns_id, ern_carrier:host(Other)}])).

%% report §12.5, Appendix H: the cookie is the digest of the floor: for a
%% release, the protocol's version, the form's version, `ern`'s major and
%% minor and OTP's major release, so that two patch levels of one minor
%% stand on one floor and two minors do not;
%% for a build that is no release, development, the digest of its own
%% code, the code of the repository's build, and two codes stand apart; and
%% nothing of a program's build, the same for every load path and not
%% changed by a module built.
%%
%% A regression test, written after the code: the fingerprint held every
%% compiled module of the load path, the cookie held `ern`'s whole version
%% and no form's version, and a development build stood on the floor of the
%% release it came after. It does not cover the code digest's change with a
%% module of the toolchain's
cookie_test() ->
    Digest = fun(Floor) ->
                 binary_to_list(binary:encode_hex(
                                  crypto:hash(sha256, term_to_binary(Floor, [deterministic])),
                                  lowercase))
             end,
    Unasked = fun() -> erlang:error(code_digest_asked) end,
    Otp = erlang:system_info(otp_release),
    ?assertEqual(Digest({7, 6, 0, 3, Otp}), ern_carrier:cookie({0, 3, 1}, Unasked)),
    ?assertEqual(ern_carrier:cookie({0, 3, 1}, Unasked), ern_carrier:cookie({0, 3, 7}, Unasked)),
    ?assertNotEqual(ern_carrier:cookie({0, 3, 1}, Unasked), ern_carrier:cookie({0, 4, 0}, Unasked)),
    ?assertNotEqual(ern_carrier:cookie({0, 3, 1}, Unasked), ern_carrier:cookie({1, 3, 1}, Unasked)),
    Code = fun(Bytes) -> fun() -> Bytes end end,
    ?assertEqual(Digest(<<1>>), ern_carrier:cookie(development, Code(<<1>>))),
    ?assertNotEqual(ern_carrier:cookie(development, Code(<<1>>)),
                    ern_carrier:cookie(development, Code(<<2>>))),
    %% report §12.5: a release's version is three whole numbers, each part
    %% its digits alone, which ern_release reads, the carrier parsing
    %% nothing; one of another shape is refused plainly, naming it. A
    %% regression test: one of another shape raised a badmatch, and `+0.4.0`
    %% was taken
    ?assertEqual({0, 4, 0}, ern_release:release("0.4.0")),
    ?assertEqual({0, 4, 0}, ern_release:release("00.4.0")),
    [?assertThrow({cli_error, _}, ern_release:release(Text))
     || Text <- ["0.3", "0.3.1.2", "0.x.1", "0.3.1-rc1", "-1.3.1", "+0.4.0", "0.+4.0", "0..1", ""]],
    ?assertThrow({cli_error, "the version 0.3 is not a release's, three whole numbers"},
                 ern_release:release("0.3")),
    %% the repository's build is no release, and stands on its code's digest
    {ok, Version} = file:read_file("VERSION"),
    Release = binary_to_list(string:trim(Version)),
    ?assertEqual(Release ++ "-dev", ern_release:version_text()),
    Cookie = ern_carrier:cookie(),
    ?assertEqual(development, ern_release:release()),
    ?assertNotEqual(ern_carrier:cookie(ern_release:release(Release), Unasked), Cookie),
    Dir = tmp(),
    ok = file:write_file(filename:join(Dir, "one.ern"), "export fn f() : Int = 1\n"),
    ?assertEqual(0, ern_cli:ern(["build", Dir], group_leader())),
    ?assertEqual(Cookie, ern_carrier:cookie()),
    Configuration = configured(),
    ?assert(contains(ern_carrier:boot_flags(Configuration), ["-setcookie", Cookie])).

%% report §12.5, §12.6: a node's host boots with TLS 1.3 by the node's own
%% distribution module, whatever its listener's family, which the module
%% reads from the configuration (ern_tls_dist), the node's certificate and
%% key on each side, the rule as the verification, no port-mapper daemon,
%% no mesh, the detector's times, the buffer, and the floor's digest as the
%% cookie; the listener's interface is the kernel's to bind where it is
%% one, and an IPv6 listener's family alone (Appendix E.18). Report §8.7,
%% §12.6: each dialed socket and the listener a linger of no time, and a
%% node without a listener no listener's options. The linger's part is a
%% regression test, written after the code; it does not show that the host
%% gives the sockets the linger, which the nodes' tests show
boot_flags_test() ->
    Configuration = configured(),
    Dir = filename:absname(Configuration#configuration.config_dir),
    Flags = ern_carrier:boot_flags(Configuration#configuration{listen = {{127, 0, 0, 1}, 0}}),
    Cookie = ern_carrier:cookie(),
    ?assertMatch(["-proto_dist", "ern_tls", "-ssl_dist_opt" | _], Flags),
    lists:foreach(fun(Pair) -> ?assert(contains(Flags, Pair)) end,
                  [["server_certfile", filename:join(Dir, "certificate.pem")],
                   ["server_keyfile", filename:join(Dir, "private-key.pem")],
                   ["server_cacertfile", filename:join(Dir, "certificate.pem")],
                   ["server_verify", "verify_peer"], ["server_versions", "tlsv1.3"],
                   ["server_verify_fun", "{ern_carrier,verify,server}"],
                   ["client_verify_fun", "{ern_carrier,verify,client}"],
                   ["server_fail_if_no_peer_cert", "true"],
                   ["client_verify", "verify_peer"], ["client_versions", "tlsv1.3"],
                   ["-epmd_module", "ern_epmd"], ["-start_epmd", "false"],
                   ["-connect_all", "false"], ["-kernel", "net_ticktime", "60"],
                   ["-kernel", "net_setuptime", "7"], ["+zdbbl", "1024"],
                   ["-setcookie", Cookie],
                   ["-kernel", "inet_dist_use_interface", "{127,0,0,1}"]]),
    ?assertNot(contains(Flags, ["client_fail_if_no_peer_cert", "true"])),
    Linger = ["-kernel", "inet_dist_connect_options", "[{linger,{true,0}}]"],
    ?assert(contains(Flags, Linger)),
    ?assert(contains(Flags, ["-kernel", "inet_dist_listen_options", "[{linger,{true,0}}]"])),
    All = ern_carrier:boot_flags(Configuration#configuration{listen = {{0, 0, 0, 0, 0, 0, 0, 0},
                                                                         8654}}),
    ?assertMatch(["-proto_dist", "ern_tls" | _], All),
    ?assertNot(lists:member("inet_dist_use_interface", All)),
    ?assert(contains(All, Linger)),
    ?assert(contains(All, ["-kernel", "inet_dist_listen_options",
                           "[{linger,{true,0}},{ipv6_v6only,true}]"])),
    Dialing = ern_carrier:boot_flags(Configuration#configuration{listen = none}),
    ?assertMatch(["-proto_dist", "ern_tls" | _], Dialing),
    ?assertNot(lists:member("inet_dist_use_interface", Dialing)),
    ?assert(contains(Dialing, Linger)),
    ?assertNot(lists:member("inet_dist_listen_options", Dialing)).

%% report §12.5: a node's host boots with the limits `limits` names, `+P`
%% the processes and `+Q` the ports, each the least power of two at or
%% above the number given, the least and the most a field takes among
%% them, and with neither flag where a field or the section is absent, the
%% host's own. A regression test, written after the code; what the host
%% then holds is ern_nodes_tests' limits/1
limit_flags_test() ->
    Configuration = configured(),
    Flags = fun(Limits) -> ern_carrier:boot_flags(Configuration#configuration{limits = Limits}) end,
    Both = Flags(#{processes => 50000, ports => 4097}),
    ?assert(contains(Both, ["+P", "65536"])),
    ?assert(contains(Both, ["+Q", "8192"])),
    [?assert(contains(Flags(#{processes => Given}), ["+P", Power]))
     || {Given, Power} <- [{1024, "1024"}, {1025, "2048"}, {65536, "65536"},
                           {33554433, "67108864"}, {67108864, "67108864"}]],
    Processes = Flags(#{processes => 65536}),
    ?assertNot(lists:member("+Q", Processes)),
    [?assertNot(lists:member(Flag, Flags(#{}))) || Flag <- ["+P", "+Q"]].

contains(List, Part) ->
    lists:prefix(Part, List) orelse (List =/= [] andalso contains(tl(List), Part)).

%% report §12.5: the rule accepts a node whose key the configuration lists,
%% and refuses any other, the node's own among them
listed_test() ->
    Own = configured(),
    Peer = configured(),
    Stranger = configured(),
    ok = ern_carrier:list(Own#configuration{
                            peers = [#peer{name = <<"store">>,
                                           public_key = Peer#configuration.public_key}]}),
    ?assertMatch({listed, #peer{name = <<"store">>}}, ern_carrier:listed(certificate(Peer))),
    Unlisted = digest(Stranger#configuration.public_key),
    ?assertEqual({unlisted, Unlisted}, ern_carrier:listed(certificate(Stranger))),
    ?assertEqual({unlisted, digest(Own#configuration.public_key)},
                 ern_carrier:listed(certificate(Own))),
    ?assertEqual({unknown, server},
                 ern_carrier:verify(certificate(Peer), {extension, x}, server)),
    ?assertEqual({valid, server},
                 ern_carrier:verify(certificate(Peer), {bad_cert, selfsigned_peer}, server)).

%% report §12.5: a node it dials must answer under the name it dialed: on
%% the client's side the rule takes a listed key only where it gives the
%% host the process that dialed recorded as it asked the peer's address,
%% the process the connection's own monitors, and refuses another listed
%% key, the node saying which peer answered the dial of which, and a key
%% not listed, the node saying whose dial it answered, once where the next
%% dial fails for the same. A check that finds a process that dialed no
%% host refuses the key, saying so, and fails in nothing of the host's; and
%% one whose dial has ended, as the host ends one of two nodes' dials of
%% each other, refuses it and says nothing.
%%
%% A regression test: a listed key was taken for any peer dialed, a check
%% that found none that had dialed raised a badmatch, the line of a key not
%% listed named no peer, and a dial that had ended was said to be not known;
%% test/ern_nodes_tests.erl's answered_by_another_key_test_ dials through
%% the host's TLS
dialed_test() ->
    Peer = configured(),
    Other = configured(),
    Stranger = configured(),
    Self = self(),
    Peers = [#peer{name = <<"store">>, public_key = Peer#configuration.public_key,
                   address = {{127, 0, 0, 1}, 8654}},
             #peer{name = <<"desk">>, public_key = Other#configuration.public_key,
                   address = {{127, 0, 0, 1}, 8655}}],
    Dialed = ern_carrier:host(Peer#configuration.public_key),
    Dials = fun() -> {ok, _, 8654, _} = ern_epmd:address_please("ernest", Dialed, inet) end,
    DialsNone = fun() -> ok end,
    Lines = ern_gateway_tests:lines(
              Peers,
              fun() ->
                  Self ! {verified,
                          [verified(Dials, living, Node) || Node <- [Peer, Other, Stranger,
                                                                     Stranger]],
                          [verified(DialsNone, living, Node) || Node <- [Peer, Stranger]],
                          [verified(Dials, ended, Node) || Node <- [Peer, Other, Stranger]]}
              end),
    {verified, Known, Unknown, Ended} = receive {verified, _, _, _} = Verified -> Verified end,
    ?assertEqual([{valid, client}, {fail, not_dialed}, {fail, not_listed}, {fail, not_listed}],
                 Known),
    ?assertEqual([{fail, not_dialed}, {fail, not_listed}], Unknown),
    ?assertEqual([{fail, not_dialed}, {fail, not_dialed}, {fail, not_listed}], Ended),
    Unlisted = "a node with the key " ++ digest(Stranger#configuration.public_key)
               ++ " was refused: no peer has its key",
    ?assertEqual([iolist_to_binary(Line)
                  || Line <- ["the peer desk was refused: it answered the dial of the peer store",
                              Unlisted ++ "; it answered the dial of the peer store",
                              "the peer store was refused: the dial it answered is not known",
                              Unlisted]],
                 Lines).

%% What the rule answers of Node's certificate on the client's side, run as
%% the host's TLS runs it, in a process that monitors the one that ran
%% Dials, which lives or has ended.
verified(Dials, State, Node) ->
    Self = self(),
    Dialer = spawn(fun() ->
                       _ = Dials(),
                       Self ! {dialing, erlang:self()},
                       receive done -> ok end
                   end),
    receive {dialing, Dialer} -> ok end,
    spawn(fun() ->
              MonitorRef = erlang:monitor(process, Dialer),
              case State of
                  living -> ok;
                  ended -> Dialer ! done, receive {'DOWN', MonitorRef, process, _, _} -> ok end
              end,
              Self ! {answered, ern_carrier:verify(certificate(Node), {bad_cert, selfsigned_peer},
                                                   client)}
          end),
    Answer = receive {answered, Answered} -> Answered end,
    Dialer ! done,
    Answer.

%% report §12.5: the lines a node says of its connections: a peer connected,
%% by its name, or by its key's digest where it is not listed; a peer lost,
%% fallen silent or closed; a peer ended, having told this node it ends; a
%% living connection replaced by another from the same node
said_test() ->
    Own = configured(),
    Peer = configured(),
    ok = ern_carrier:list(Own#configuration{
                            peers = [#peer{name = <<"store">>,
                                           public_key = Peer#configuration.public_key}]}),
    Store = ern_carrier:name(Peer#configuration.public_key),
    Other = list_to_atom("ernest@" ++ lists:duplicate(32, $a) ++ "." ++ lists:duplicate(32, $a)),
    Said = fun(Event) -> iolist_to_binary(ern_carrier:said(Event)) end,
    ?assertEqual(<<"the peer store connected">>, Said({nodeup, Store, []})),
    ?assertEqual(<<"the node ", (list_to_binary(lists:duplicate(64, $a)))/binary, " connected">>,
                 Said({nodeup, Other, []})),
    ?assertEqual(<<"the peer store was lost: it fell silent">>,
                 Said({nodedown, Store, [{nodedown_reason, net_tick_timeout}]})),
    ?assertEqual(<<"the peer store was lost: it closed">>,
                 Said({nodedown, Store, [{nodedown_reason, connection_closed}]})),
    ?assertEqual(<<"the peer store ended">>, Said({ended, Store})),
    ?assertEqual(<<"the peer store's connection was replaced by another from the same node">>,
                 Said({nodedown, Store, [{nodedown_reason, wait_pending}]})).

%% report §11.2 *The attached shell*, Appendix E.27: an attached shell's own
%% node tells no peer how busy it is, and says nothing of the end or the
%% loss of the node its session runs on, while it says that node's
%% connection and every change of another peer's. Written after the code,
%% a regression test; the nodes tests hold the two on running nodes
%% (ern_nodes_tests' attached_utilization, attached_terminal_ends).
attached_said_test() ->
    Own = configured(),
    [Session, Peer] = [configured(), configured()],
    ok = ern_carrier:list(Own#configuration{
                            peers = [#peer{name = <<"node">>,
                                           public_key = Session#configuration.public_key},
                                     #peer{name = <<"store">>,
                                           public_key = Peer#configuration.public_key}]}),
    [Node, Store] = [ern_carrier:name(Key) || #configuration{public_key = Key} <- [Session, Peer]],
    Said = fun(Event) -> iolist_to_binary(ern_carrier:said(Event)) end,
    ?assert(ern_carrier:tells()),
    try
        ok = ern_carrier:attaching(<<"node">>),
        ?assertNot(ern_carrier:tells()),
        ?assertEqual(<<"the peer node connected">>, Said({nodeup, Node, []})),
        ?assertEqual(none, ern_carrier:said({ended, Node})),
        [?assertEqual(none, ern_carrier:said({nodedown, Node, [{nodedown_reason, Reason}]}))
         || Reason <- [net_tick_timeout, connection_closed, wait_pending]],
        ?assertEqual(<<"the peer store ended">>, Said({ended, Store})),
        ?assertEqual(<<"the peer store was lost: it closed">>,
                     Said({nodedown, Store, [{nodedown_reason, connection_closed}]}))
    after
        persistent_term:erase({ern_carrier, attached})
    end.

%% report §12.5, §11.2: a name a connecting node gave in a handshake the
%% host refused is said with its control characters escaped, as a cause's
%% are: the name its key does not give, and on another floor the host of
%% its name, where no peer is listed by it. A regression test: the lines
%% wrote the name as the node gave it, its control characters with it
handshake_name_escaped_test() ->
    persistent_term:put({ern_job_line, error_device}, group_leader()),
    try
        ?assertEqual(stop, ern_carrier:filter(
                             #{msg => {"** Connection attempt from disallowed node ~s ** ~n",
                                       ["ghost\e[2J@node"]}}, [])),
        ?assertEqual(stop, ern_carrier:filter(
                             #{msg => {"** Connection attempt from node ~w rejected. Invalid"
                                       " challenge reply. **~n", ['ernest@x\ey.z']}}, [])),
        %% the floor's line is said later, by the runtime's own process
        ern_rt:wait_for_later()
    after
        persistent_term:erase({ern_job_line, error_device})
    end,
    ?assertEqual(<<"a node named ghost\\u{1B}[2J@node was refused: its key gives another"
                   " name\n"
                   "the node x\\u{1B}yz was refused: it stands on another floor, another"
                   " release or build of ern or another major release of OTP\n">>,
                 iolist_to_binary(?capturedOutput)).

%% report §12.5: the host's own report of a process that crashed as it shook
%% hands with a peer is not written, and one of any other process is. A
%% dial that a full table of processes left no room to time, the host's
%% first step, ends before the gateway watches it, and is said by a line
%% that names no peer. Written with the code
handshake_crash_test() ->
    Timer = {dist_util, start_timer, 1, []},
    Filtered = fun(Reason) ->
                   ern_carrier:filter(#{msg => {"Error in process ~p on node ~p with exit value:~n"
                                                "~p~n", [self(), node(), Reason]}}, [])
               end,
    Dial = {inet_tls_dist, do_setup, 7, []},
    Lines = ern_gateway_tests:lines(
              [],
              fun() ->
                  ?assertEqual(stop, Filtered({{badmatch, {error, enotconn}}, [Dial]})),
                  ?assertEqual(stop, Filtered({system_limit,
                                               [Timer, {inet_tls_dist, do_accept, 7, []}]})),
                  ?assertEqual(ignore, Filtered({system_limit, [{erlang, spawn, 1, []}]})),
                  ?assertEqual(ignore, Filtered(shutdown)),
                  ?assertEqual(stop, Filtered({system_limit, [Timer, Dial]}))
              end),
    ?assertEqual([<<"a connection was refused: this node's table of processes is full">>], Lines).

%% report §12.5, §8.7: a reload says that it read the file, and then each
%% peer removed, each renamed and each added, so that a peer whose key
%% changed is said removed and then added under its one name, and one added
%% under the name another left is said after that one's new name. A
%% regression test: a peer whose key changed was said added and then
%% removed, as if it were gone, and the renames came last
reload_lines_test() ->
    #configuration{config_dir = Dir} = Own = configured(),
    [Store, StoreAgain, Desk, Till, Gate] =
        [Key || #configuration{public_key = Key} <- [configured() || _ <- lists:seq(1, 5)]],
    Running = Own#configuration{peers = [#peer{name = <<"store">>, public_key = Store},
                                         #peer{name = <<"desk">>, public_key = Desk},
                                         #peer{name = <<"till">>, public_key = Till}]},
    Listed = [#{<<"name">> => Name,
                <<"public-key">> =>
                    public_key:pem_encode([{'SubjectPublicKeyInfo', Key, not_encrypted}])}
              || {Name, Key} <- [{<<"store">>, StoreAgain}, {<<"counter">>, Till},
                                 {<<"till">>, Gate}]],
    ok = file:write_file(filename:join(Dir, "ernest.conf"),
                         json:encode(#{<<"listen">> => <<"0.0.0.0:8654">>, <<"peers">> => Listed})),
    Self = self(),
    Main = fun() ->
                   ok = ern_carrier:list(Running),
                   ok = ern_carrier:reload()
           end,
    Said = fun(Bytes) -> Self ! {said, Bytes} end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, #{stdout => Said, stderr => Said})),
    [?assertEqual({said, <<Line/binary, "\n">>}, receive {said, _} = Got -> Got end)
     || Line <- [<<"ernest.conf was read again">>, <<"the peer store was removed">>,
                 <<"the peer desk was removed">>, <<"the peer till is now named counter">>,
                 <<"the peer store was added">>, <<"the peer till was added">>]].

%% report §12.5: a reload whose reading fails with anything but a refusal,
%% as a failure of the runtime's helper would, is refused, the node saying
%% so with the host's reason, and the configuration stays; the signal
%% handler, which runs it, goes on taking signals. A regression test: such
%% a failure removed the handler, and the node took no signal after it,
%% `ern stop` among them. Here a directory no read can take stands for the
%% failure
reload_failure_test() ->
    Running = (configured())#configuration{config_dir = {not_a_directory}},
    Self = self(),
    Main = fun() ->
                   ok = ern_carrier:list(Running),
                   Self ! {handled, ern_signals:handle_event(sighup, [])},
                   Self ! {kept, ern_carrier:configuration() =:= Running}
           end,
    Said = fun(Bytes) -> Self ! {said, Bytes} end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, #{stdout => Said, stderr => Said})),
    ?assertEqual({handled, {ok, []}}, receive {handled, _} = Handled -> Handled end),
    ?assertEqual({kept, true}, receive {kept, _} = Kept -> Kept end),
    {said, Line} = receive {said, _} = Got -> Got end,
    ?assertMatch(<<"the reload was refused, and the configuration stays as it was: ", _/binary>>,
                 Line).

%% A certificate signed with the key in a configuration directory that names
%% the host given, for the rule to refuse: the key is one node's, the host
%% another's.
forged(#configuration{config_dir = Dir}, Host) ->
    public_key:pkix_decode_cert(ern_helpers:forged_certificate(Dir, Host), otp).

%% report §12.5: a certificate that names another host than its key gives is
%% refused, though its key is listed, and the node says so, the first such
%% at once, in the node's counts, which the test puts as the carrier's
%% start does; the rule's refusals are said once a run's standard error is
%% there
other_host_test() ->
    Own = configured(),
    Peer = configured(),
    Other = configured(),
    Forged = forged(Peer, ern_carrier:host(Other#configuration.public_key)),
    ?assertNot(ern_carrier:names_own_host(Forged)),
    Self = self(),
    Peers = [#peer{name = <<"store">>, public_key = Peer#configuration.public_key},
             #peer{name = <<"desk">>, public_key = Other#configuration.public_key}],
    Main = fun() ->
                   ok = ern_carrier:list(Own#configuration{peers = Peers}),
                   Self ! {verified, ern_carrier:verify(Forged, {bad_cert, selfsigned_peer},
                                                        server)}
           end,
    Said = fun(Bytes) -> Self ! {said, Bytes} end,
    persistent_term:put({ern_carrier, counts}, ern_carrier:counts()),
    try
        ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, #{stdout => Said, stderr => Said}))
    after
        persistent_term:erase({ern_carrier, counts})
    end,
    ?assertEqual({verified, {fail, other_host}}, receive {verified, _} = Verified -> Verified end),
    ?assertEqual({said, <<"the peer store was refused: its certificate names another host than"
                          " its key gives\n">>},
                 receive {said, _} = Line -> Line end).

%% report §12.5: three lines are said the first time at once and then
%% counted, each with its own count: a waiting connection closed, a node
%% refused for a key no peer has, and one refused for a certificate that
%% names another host. Of those that come in the time after one is said,
%% the node says only how many, in one line as the time ends, `1 more` for
%% one and nothing for none, and the first after that is said at once
%% again. One kind's first is said at once while another kind's count
%% runs. The test gives counts of its own, half a second in place of 60
%% seconds and its own first lines, and waits for each count's process to
%% end; the count lines of one time come in the order their processes end
counted_lines_test() ->
    Self = self(),
    First = fun(Kind) -> ["the first ", atom_to_list(Kind)] end,
    Main = fun() ->
                   Counts = ern_carrier:counts(),
                   Count = fun(Kind) -> ern_carrier:counted(Kind, First(Kind), Counts, 500) end,
                   Phase = fun(Mores) ->
                                   Countings = [Counting || {Kind, _} <- Mores,
                                                            {counting, Counting} <- [Count(Kind)]],
                                   Counted = [Count(Kind) || {Kind, More} <- Mores,
                                                             _ <- lists:seq(1, More)],
                                   MonitorRefs = [erlang:monitor(process, Counting)
                                                  || Counting <- Countings],
                                   %% the wait counts as timed, so that it is no deadlock
                                   ern_rt:timed(),
                                   [receive {'DOWN', MonitorRef, process, _, _} -> ok end
                                    || MonitorRef <- MonitorRefs],
                                   ern_rt:untimed(),
                                   {length(Countings), lists:usort(Counted)}
                           end,
                   Phases = [Phase([{unlisted, 41}, {closed, 1}, {other_host, 41}]),
                             Phase([{unlisted, 1}, {closed, 41}, {other_host, 1}]),
                             Phase([{unlisted, 0}])],
                   ok = ern_rt:wait_for_later(),
                   Self ! {phases, Phases}
           end,
    Said = fun(Bytes) -> Self ! {said, Bytes} end,
    ?assertEqual(ok, ern_rt:run_main(Main, <<"main">>, #{stdout => Said, stderr => Said})),
    ?assertEqual({phases, [{3, [counted]}, {3, [counted]}, {1, []}]},
                 receive {phases, _} = Phases -> Phases end),
    Heard = fun(N) -> [begin
                           {said, Line} = receive {said, _} = Got -> Got end,
                           Line
                       end || _ <- lists:seq(1, N)]
            end,
    Lines = fun(Texts) -> [iolist_to_binary([Text, "\n"]) || Text <- Texts] end,
    Firsts = Lines([First(Kind) || Kind <- [unlisted, closed, other_host]]),
    ?assertEqual(Firsts, Heard(3)),
    ?assertEqual(lists:sort(Lines(["41 more nodes were refused: no peer has their key",
                                   "1 more connection was closed: 128 connections waited to"
                                   " shake hands",
                                   "41 more dials were refused: a certificate names another"
                                   " host than its key gives"])),
                 lists:sort(Heard(3))),
    ?assertEqual(Firsts, Heard(3)),
    ?assertEqual(lists:sort(Lines(["1 more node was refused: no peer has its key",
                                   "41 more connections were closed: 128 connections waited to"
                                   " shake hands",
                                   "1 more dial was refused: a certificate names another host"
                                   " than its key gives"])),
                 lists:sort(Heard(3))),
    ?assertEqual(Lines([First(unlisted)]), Heard(1)),
    ?assertEqual(none, receive {said, _} = Late -> Late after 0 -> none end).

%% report §12.5: at a full table of processes, which leaves no room for the
%% process that ends a count, each line of a kind is said and none counted;
%% once there is room, the next is said and those after it counted. A
%% regression test, written after the code
counted_at_a_full_table_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual({[uncounted, uncounted, counting, counted],
                       <<"the table fills\nat a full table\nstill full\nwith room\n">>},
                      ern_helpers:in_a_small_host(?MODULE, counted_at_a_full_table, []))
     end}.

%% The program of counted_at_a_full_table_test_, run in its host: what each
%% call answers, and the lines said.
-spec counted_at_a_full_table() -> {[atom()], binary()}.
counted_at_a_full_table() ->
    Device = ern_helpers:device(),
    ok = ern_job_line:set_error_device(Device),
    Counts = ern_carrier:counts(),
    Count = fun(Line) ->
                case ern_carrier:counted(unlisted, Line, Counts, 60000) of
                    {counting, _} -> counting;
                    Answer -> Answer
                end
            end,
    %% the process that says the lines, started while there is room
    ok = ern_carrier:say_later("the table fills"),
    Filling = ern_helpers:filled_table(),
    Full = [Count(Line) || Line <- ["at a full table", "still full"]],
    MonitorRefs = [erlang:monitor(process, Process) || Process <- Filling],
    [exit(Process, kill) || Process <- Filling],
    [receive {'DOWN', MonitorRef, process, _, _} -> ok end || MonitorRef <- MonitorRefs],
    Roomy = [Count(Line) || Line <- ["with room", "counted"]],
    ok = ern_rt:wait_for_later(),
    {Full ++ Roomy, ern_helpers:device_bytes(Device)}.

%% report §12.5: a peer's name is resolved at each dial, where its family is
%% checked: a name that resolves only to the other family fails the dial
%% as a refused one does, and the node says why; an address is given as it
%% stands. A regression test, written after the code that moved the check
%% from the reading of the configuration. The host's own table of hosts
%% gives the name, for the test's run alone
dial_family_test() ->
    Peer = configured(),
    Other = configured(),
    Peers = [#peer{name = <<"store">>, public_key = Peer#configuration.public_key,
                   address = {"only6.ernest.invalid", 8654}},
             #peer{name = <<"desk">>, public_key = Other#configuration.public_key,
                   address = {{127, 0, 0, 1}, 8655}}],
    Lookup = inet_db:res_option(lookup),
    ok = inet_db:add_host({0, 0, 0, 0, 0, 0, 0, 1}, ["only6.ernest.invalid"]),
    ok = inet_db:set_lookup([file | Lookup]),
    Self = self(),
    Dial = fun(#configuration{public_key = Key}, Family) ->
               ern_epmd:address_please("ernest", ern_carrier:host(Key), Family)
           end,
    Lines = try
                ern_gateway_tests:lines(
                  Peers,
                  fun() ->
                      Self ! {dialed, Dial(Peer, inet), Dial(Peer, inet6), Dial(Other, inet)}
                  end)
            after
                ok = inet_db:set_lookup(Lookup),
                ok = inet_db:del_host({0, 0, 0, 0, 0, 0, 0, 1})
            end,
    ?assertMatch({dialed, {error, _}, {ok, {0, 0, 0, 0, 0, 0, 0, 1}, 8654, _},
                  {ok, {127, 0, 0, 1}, 8655, _}},
                 receive {dialed, _, _, _} = Dialed -> Dialed end),
    ?assertEqual([<<"the peer store was not dialed: its network-address names"
                    " only6.ernest.invalid, which resolves only to IPv6, and this node runs"
                    " over IPv4">>],
                 Lines).

%% report §12.5: a peer's name looked up first at a full table of ports
%% fails the dial with the limit, and once there is room the name is looked
%% up. A regression test, written after the code; the line of the dial is
%% the gateway's, which the test does not run
dial_at_a_full_port_table_test_() ->
    {timeout, 60,
     fun() ->
         ?assertMatch({{error, system_limit}, {ok, {127, 0, 0, 1}, 8654, _}},
                      ern_helpers:in_a_small_host(?MODULE, dialed_at_a_full_port_table, []))
     end}.

%% The program of dial_at_a_full_port_table_test_, run in its host.
-spec dialed_at_a_full_port_table() -> {term(), term()}.
dialed_at_a_full_port_table() ->
    Own = configured(),
    #configuration{public_key = Key} = configured(),
    ok = ern_carrier:list(Own#configuration{peers = [#peer{name = <<"store">>, public_key = Key,
                                                           address = {"localhost", 8654}}]}),
    Dial = fun() -> ern_epmd:address_please("ernest", ern_carrier:host(Key), inet) end,
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Ports = ern_helpers:filled_ports(),
               Refused = Dial(),
               lists:foreach(fun erlang:port_close/1, Ports),
               Self ! {dialed, {Refused, Dial()}}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(dialed).
