%% Report Appendix E.23: the process behind a program Os.start starts.
-module(ern_os_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

-export([run_at_a_full_table/0]).

%% The size a terminal of the tests begins with, `Terminal.Size(24, 80)`.
-define(SIZE, {'Size', 24, 80}).

%% A shell that ignores the hangup, which its `sleep` inherits, and says
%% `ready` once it has set that.
-define(IGNORING_HANGUP, <<"trap '' HUP; echo ready; exec sleep 1000">>).

%% A job that says its number and then writes nothing (with_a_job/4).
-define(SILENT_JOB, <<"echo $$; exec sleep 1000">>).

%% Appendix E.23, report §7.4: a write, a read, a read without a time, a
%% signal, a resize and a `closeInput` that wait while the helper ends fault
%% their callers, the runtime's own failure, and a resize to a size the host
%% cannot take answers `Left(Invalid(_))` as it does while the helper runs; a
%% read without a time and a `closeInput` after the failure fault too. A
%% regression test: the process gave them to the port the helper's end had
%% closed, and crashed with badarg; and of the rule, before which they were
%% answered `Left(Other(...))`. The resize's fault is not a regression
%% test: it was written before the resize waited on the helper, which it
%% answered `Right(Unit)` without; nor are the reads without a time,
%% written with the request. The closes were written after the code, the
%% first waiting for a hangup the failed helper never makes.
%%
%% The process is held only once the helper has answered the start's input,
%% so that the write is given it at once and not dropped by the close
%% behind it
helper_ends_under_a_write_and_a_read_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start_terminal(<<"sleep">>, [<<"3">>], ?SIZE),
               ok = start_input_answered(Program),
               Helper = helper_of(Program),
               {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
               erlang:suspend_process(Program),
               WriteReply = alias(),
               Program ! {'Write', <<"x">>, 5000, {WriteReply, self()}},
               ReadReply = alias(),
               Program ! {'Read', 5000, {ReadReply, self()}},
               ForeverReply = alias(),
               Program ! {'ReadForever', {ForeverReply, self()}},
               SignalReply = alias(),
               Program ! {'SendSignal', 'Termination', {SignalReply, self()}},
               ResizeReply = alias(),
               Program ! {'Resize', {'Size', 30, 100}, {ResizeReply, self()}},
               InvalidReply = alias(),
               Program ! {'Resize', {'Size', 65536, 80}, {InvalidReply, self()}},
               CloseReply = alias(),
               Program ! {'CloseInput', {CloseReply, self()}},
               PortRef = erlang:monitor(port, Helper),
               _ = os:cmd("kill -9 " ++ integer_to_list(HelperNumber)),
               %% the port closes once the host has seen the helper end
               receive {'DOWN', PortRef, port, Helper, _} -> ok end,
               erlang:resume_process(Program),
               Self ! {write, answer(WriteReply)},
               Self ! {read, answer(ReadReply)},
               Self ! {read_forever, answer(ForeverReply)},
               Self ! {signal, answer(SignalReply)},
               Self ! {resize, answer(ResizeReply)},
               Self ! {invalid, answer(InvalidReply)},
               Self ! {close, answer(CloseReply)},
               LaterReply = alias(),
               Program ! {'ReadForever', {LaterReply, self()}},
               Self ! {later, answer(LaterReply)},
               LaterCloseReply = alias(),
               Program ! {'CloseInput', {LaterCloseReply, self()}},
               Self ! {later_close, answer(LaterCloseReply)}
           end, <<"main">>, ern_helpers:quiet()),
    Failed = {fault, <<"the runtime's helper ern_exec failed">>},
    ?assertEqual(Failed, ern_waits:wait(write)),
    ?assertEqual(Failed, ern_waits:wait(read)),
    ?assertEqual(Failed, ern_waits:wait(read_forever)),
    ?assertEqual(Failed, ern_waits:wait(later)),
    ?assertEqual(Failed, ern_waits:wait(signal)),
    ?assertEqual(Failed, ern_waits:wait(resize)),
    ?assertEqual({'Left', {'Invalid', <<"the rows 65536 are not from 0 to 65535">>}},
                 ern_waits:wait(invalid)),
    ?assertEqual(Failed, ern_waits:wait(close)),
    ?assertEqual(Failed, ern_waits:wait(later_close)).

%% Appendix E.23: the helper answers each 'i' in order, one taken after the
%% input's end among them, so that a write returns only once the program
%% has taken the bytes before it. A regression test: an 'i' after 'e' was
%% answered at once, ahead of one the program had not taken, which let its
%% writer go
helper_answers_input_in_order_test() ->
    Helper = helper(["sh", "-c", "echo ready; exec tail -f /dev/null"]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    %% more than a pipe holds, which the program never reads
    true = port_command(Helper, <<"i", (binary:copy(<<"x">>, 200000))/binary>>),
    true = port_command(Helper, <<"e">>),
    true = port_command(Helper, <<"i", "y">>),
    %% the helper takes its commands in order, and answers a request for
    %% output the program has written once it takes it, so an answer to
    %% the last input comes first if it comes at once
    true = port_command(Helper, <<"n">>),
    ?assertMatch(<<"o", _/binary>>, receive {Helper, {data, Frame}} -> Frame end),
    port_close(Helper).

%% Appendix E.23: an input larger than a pipe holds reaches the program
%% whole and in order, taken by the program a part at a time. A regression
%% test of the helper's buffer, which moved what was left to its front
%% after each part the program took, a cost that grew as the square of the
%% input: 128 MB took 16 s and takes 3 s now. It checks the bytes, not the
%% time, which the measure in the log's entry shows
helper_gives_a_large_input_whole_test() ->
    Helper = helper(["cat"]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    Input = << <<(N rem 251)>> || N <- lists:seq(1, 4000000) >>,
    true = port_command(Helper, <<"i", Input/binary>>),
    true = port_command(Helper, <<"i", "more">>),
    true = port_command(Helper, <<"e">>),
    true = port_command(Helper, <<"n">>),
    ?assert(<<Input/binary, "more">> =:= output(Helper, <<>>)).

%% What the program wrote to its standard output, read a piece at a time,
%% until the helper's exit status.
output(Helper, Output) ->
    receive
        {Helper, {data, <<"o", Bytes/binary>>}} ->
            true = port_command(Helper, <<"n">>),
            output(Helper, <<Output/binary, Bytes/binary>>);
        {Helper, {data, <<"x", _/binary>>}} -> Output;
        {Helper, {data, _}} -> output(Helper, Output)
    after 20000 -> timeout
    end.

%% Appendix E.23: the program takes its input until it closes it or exits,
%% after its output and its standard error have ended too. The test asks
%% for a piece first, so that the helper watches both and sees them end,
%% and gives the line once the program has said through a named pipe that
%% it has closed them. A regression test, written after the code: the
%% helper closed the program's input once both had ended, and dropped the
%% bytes given after it without an answer
helper_gives_input_after_the_outputs_end_test() ->
    Dir = filename:join(ern_helpers:run_dir(), "ern_os_input_" ++ os:getpid()),
    ok = filelib:ensure_path(Dir),
    Fifo = filename:join(Dir, "fifo"),
    Mark = filename:join(Dir, "mark"),
    [] = os:cmd("mkfifo " ++ Fifo),
    Helper = helper(["sh", "-c", "exec > /dev/null 2>&1; echo closed > \"$0\"; read line;"
                     " echo \"$line\" > \"$1\"", Fifo, Mark]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    true = port_command(Helper, <<"n">>),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, binary, exit_status]),
    receive {Reader, {data, <<"closed\n">>}} -> ok after 5000 -> erlang:error(not_closed) end,
    true = port_command(Helper, <<"i", "hi\n">>),
    ?assertEqual(<<"a">>, receive {Helper, {data, Frame}} -> Frame after 5000 -> none end),
    ?assertMatch(<<"x", 0:32>>, receive {Helper, {data, Exit}} -> Exit after 5000 -> none end),
    port_close(Helper),
    Written = file:read_file(Mark),
    ok = file:del_dir_r(Dir),
    ?assertEqual({ok, <<"hi\n">>}, Written).

%% Appendix E.23: pieces come in the order the host delivered them, so a
%% standard output that is ready at every ask holds back no word of the
%% standard error: the ask after both have come is answered with the one not
%% read last, and the ask after it with the other. A regression test: the
%% standard output was read first at every ask
helper_reads_the_outputs_in_turn_test() ->
    Fifo = filename:join(ern_helpers:tmp("ern_os_turn_"), "fifo"),
    [] = os:cmd("mkfifo " ++ Fifo),
    Helper = helper(["sh", "-c", "yes & read go; echo wrong >&2; echo written > \"$0\"; wait",
                     Fifo]),
    Frame = fun() -> receive {Helper, {data, Data}} -> Data after 5000 -> none end end,
    ?assertEqual(<<"s">>, Frame()),
    true = port_command(Helper, <<"n">>),
    ?assertMatch(<<"oy\n", _/binary>>, Frame()),
    true = port_command(Helper, <<"i", "go\n">>),
    ?assertEqual(<<"a">>, Frame()),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, binary, exit_status]),
    receive {Reader, {data, <<"written\n">>}} -> ok after 5000 -> erlang:error(not_written) end,
    true = port_command(Helper, <<"n">>),
    ?assertEqual(<<"r", "wrong\n">>, Frame()),
    true = port_command(Helper, <<"n">>),
    ?assertMatch(<<"o", _/binary>>, Frame()),
    port_close(Helper).

%% Appendix E.23: bytes given once the program has closed its input are
%% dropped, and the helper says so with `d`, where it says `a` of bytes the
%% program took. The program closes its input and says so, so that the
%% bytes do not reach the pipe before it is closed
helper_says_input_was_dropped_test() ->
    Helper = helper(["sh", "-c", "exec 0<&-; echo closed; exec tail -f /dev/null"]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    true = port_command(Helper, <<"n">>),
    receive {Helper, {data, <<"o", _/binary>>}} -> ok end,
    true = port_command(Helper, <<"i", "x">>),
    ?assertEqual(<<"d">>, receive {Helper, {data, Frame}} -> Frame after 5000 -> none end),
    port_close(Helper).

%% Appendix E.23: a program the host cannot start, here for want of a file
%% descriptor for its pipes, is answered with the host's reason, the run's
%% last frame, after which the helper waits to be let go. A regression
%% test: the helper ended without a word, and `start` answered only that
%% the helper failed. Under `make sanitize` the leak checker, which needs
%% descriptors of its own as the helper ends, is off for this run alone,
%% since where it was on it starved, and the helper hung as it failed
helper_gives_the_hosts_reason_test() ->
    Helper = under_file_limit(7, ["run"]),
    true = port_command(Helper, command(["true"])),
    ?assertEqual(<<"femfile">>,
                 receive {Helper, {data, Frame}} -> Frame after 5000 -> none end),
    port_close(Helper).

%% report §8.6, Appendix E.23: a program whose helper ended waits for a read
%% to fault, and holds nothing the check for a deadlock would read as work.
%% A regression test of the run's time limit the program once had, whose
%% message came later and stayed, so the process never read as waiting; it
%% reads the program's mailbox once the program waits, and does not cover a
%% timer set for later than that
lost_program_holds_no_timer_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sleep">>, [<<"3">>]),
               Helper = helper_of(Program),
               {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
               PortRef = erlang:monitor(port, Helper),
               _ = os:cmd("kill -9 " ++ integer_to_list(HelperNumber)),
               %% the port closes once the host has seen the helper end, and
               %% the program waits once it has taken that: the port's exit,
               %% which ends their link, and the monitor's Down are no signal
               %% of one sender, so the Down may come first
               ern_rt:timed(),
               receive {'DOWN', PortRef, port, Helper, _} -> ok end,
               ok = ern_waits:until(Program,
                                    fun(Status) ->
                                        {links, Links} = process_info(Program, links),
                                        Status =:= waiting andalso not lists:member(Helper, Links)
                                    end),
               ern_rt:untimed(),
               Self ! {queued, process_info(Program, message_queue_len)},
               ReadReply = alias(),
               Program ! {'Read', 5000, {ReadReply, self()}},
               Self ! {read, answer(ReadReply)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({message_queue_len, 0}, ern_waits:wait(queued)),
    ?assertEqual({fault, <<"the runtime's helper ern_exec failed">>}, ern_waits:wait(read)).

%% report Appendix E.23: a write of no bytes sends the program nothing, and
%% may answer `Right(Unit)` where no process holds its standard input open,
%% as it does until a write with bytes has met the closed input: both then
%% answer `Left(Closed)`. Written after the code
write_of_no_bytes_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               Given = [write(Cat, Bytes, 5000) || Bytes <- [<<>>, <<"x">>, <<>>]],
               'Unit' = close_input(Cat),
               Self ! {read, {Given, read_to_end(Cat, <<>>)}},
               {'Right', Closed} = start(<<"sh">>, [<<"-c">>, <<"exec 0<&-; echo closed;"
                                                                " exec tail -f /dev/null">>]),
               _ = read_until(Closed, <<"closed\n">>, <<>>),
               Self ! {closed, [write(Closed, Bytes, 5000) || Bytes <- [<<>>, <<"x">>, <<>>]]},
               ern_rt:kill(Closed)
           end, <<"main">>, ern_helpers:quiet()),
    Taken = {'Right', 'Unit'},
    ?assertEqual({[Taken, Taken, Taken], {<<"x">>, 0}}, ern_waits:wait(read)),
    ?assertEqual([Taken, {'Left', 'Closed'}, {'Left', 'Closed'}], ern_waits:wait(closed)).

%% report §8.6, Appendix E.23: a program `Os.start` started counts as a
%% computation whose completion would deliver until a read has answered its
%% exit or it has been killed. Here `true` has exited, as the host shows of
%% it, and no read has asked: the reaper's look answers that something can
%% still deliver while the run's one process waits as Ernest waits, and
%% once the program is killed the same wait is a deadlock. A regression
%% test, written after the code; a program `Os.startTerminal` started is not
%% covered
unread_exit_is_no_deadlock_test_() ->
    {timeout, 30, fun unread_exit_is_no_deadlock/0}.

unread_exit_is_no_deadlock() ->
    Self = self(),
    Observer = spawn(fun() ->
                         receive {started, EntryProcess, Program} ->
                             %% killed however the look went, so that the
                             %% run ends
                             try
                                 ok = unread_exited(Program),
                                 ok = ern_waits:waiting(EntryProcess),
                                 Self ! {looked, next_look()}
                             after
                                 ern_rt:kill(Program)
                             end
                         end
                     end),
    Outcome = ern_rt:run_main(fun() ->
                                  {'Right', Program} = start(<<"true">>, []),
                                  Observer ! {started, self(), Program},
                                  ern_waits:forever()
                              end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(delivering, ern_waits:wait(looked)),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome).

%% report §8.6, Appendix E.23: once a read has answered a program's exit,
%% it is no computation that could deliver, and a run whose one process
%% then waits as Ernest waits is a deadlock, the program's process living
%% on. A regression test, written after the code
answered_exit_is_a_deadlock_test() ->
    Outcome = ern_rt:run_main(fun() ->
                                  {'Right', Program} = start(<<"true">>, []),
                                  {<<>>, 0} = read_to_end(Program, <<>>),
                                  ern_waits:forever()
                              end, <<"main">>, ern_helpers:quiet()),
    ?assertMatch({fault, <<"deadlock">>, _}, Outcome).

%% report §8.6, Appendix E.18, E.23: a run whose one process waits without
%% a time, in `Tcp.acceptForever`, `Tcp.readForever` or `Os.readForever`,
%% is no deadlock: the reaper's look answers that something can still
%% deliver, and once a connection, a byte or a piece of output comes the
%% wait answers it and the run ends. The far end, the client and the
%% program's input are given from outside the run once the look has
%% answered. Written with the functions, called through their modules
waits_without_a_time_are_no_deadlock_test_() ->
    {timeout, 30, fun waits_without_a_time_are_no_deadlock/0}.

waits_without_a_time_are_no_deadlock() ->
    Tcp = ern_named:functions('ern@tcp'),
    Os = ern_named:functions('ern@os'),
    {ok, Listen} = gen_tcp:listen(0, [binary, {active, false}, {ip, loopback}]),
    {ok, FarPort} = inet:port(Listen),
    Accepting = fun(Observer) ->
                    {'Right', Listener} = (Tcp(listen))(<<"127.0.0.1">>, 0),
                    {'Right', Port} = (Tcp(port))(Listener),
                    Observer ! {given, fun() -> connected(Port) end},
                    Answer = (Tcp(acceptForever))(Listener),
                    {'Right', Socket} = Answer,
                    (Tcp(close))(Socket),
                    ern_helpers:side(Answer)
                end,
    Reading = fun(Observer) ->
                  {'Right', Socket} = (Tcp(connect))(<<"127.0.0.1">>, FarPort, 5000),
                  {ok, FarEnd} = gen_tcp:accept(Listen, 5000),
                  Observer ! {given, fun() -> ok = gen_tcp:send(FarEnd, <<"x">>) end},
                  (Tcp(readForever))(Socket)
              end,
    Output = fun(Observer) ->
                 {'Right', Cat} = (Os(start))(inheriting(<<"cat">>, [])),
                 Observer ! {given, fun() -> written(Cat, <<"x">>) end},
                 Answer = (Os(readForever))(Cat),
                 ern_rt:kill(Cat),
                 Answer
             end,
    Outcomes = [looked_while_waiting(Pending) || Pending <- [Accepting, Reading, Output]],
    gen_tcp:close(Listen),
    ?assertEqual([{delivering, 'Right', ok}, {delivering, {'Right', <<"x">>}, ok},
                  {delivering, {'Right', {'Stdout', <<"x">>}}, ok}],
                 Outcomes).

%% What the reaper's look answers while the run's one process waits in
%% Pending, what the wait answers once the observer has given what it waits
%% for, and how the run ends. Pending tells the observer what to give.
looked_while_waiting(Pending) ->
    Self = self(),
    Observer = spawn(fun() ->
                         receive {waiting, EntryProcess} -> ok end,
                         receive {given, Give} -> ok end,
                         ok = ern_waits:calling(EntryProcess),
                         Self ! {looked, next_look()},
                         Give()
                     end),
    Outcome = ern_rt:run_main(fun() ->
                                  Observer ! {waiting, self()},
                                  Self ! {answered, Pending(Observer)}
                              end, <<"main">>, ern_helpers:quiet()),
    {ern_waits:wait(looked), ern_waits:wait(answered), Outcome}.

%% A client's connection to Port made and closed.
connected(Port) ->
    {ok, Client} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}]),
    gen_tcp:close(Client).

%% Bytes given to a running program, from outside the run, once it has
%% taken them.
written(Program, Bytes) ->
    Reply = alias(),
    Program ! {'Write', Bytes, 5000, {Reply, self()}},
    {'Right', 'Unit'} = answer(Reply),
    ok.

%% Until the program a running program's process started has exited, as
%% the host shows it: a child of the helper that is a zombie, since the
%% helper reaps it only as it reports the exit, which no read has asked for
%% (ern_exec.c), and which a pidfd tells (ern_waits:number_ended/1).
unread_exited(Program) ->
    Helper = helper_of(Program),
    {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
    Children = lists:concat(["/proc/", HelperNumber, "/task/", HelperNumber, "/children"]),
    {ok, Listed} = file:read_file(Children),
    [Child] = string:lexemes(binary_to_list(Listed), " \n"),
    ended = ern_waits:number_ended(Child),
    ok.

%% The fields the host shows of the process of Number, a string, after the
%% command's name, which ends at the last `)`: its state first, `Z` for a
%% zombie, then its parent's number; none where the host holds no such
%% process.
stat_fields(Number) ->
    case file:read_file("/proc/" ++ Number ++ "/stat") of
        {ok, Stat} ->
            [_, After] = string:split(binary_to_list(Stat), ")", trailing),
            string:lexemes(After, " ");
        {error, _} ->
            none
    end.

%% Report §8.6: what the reaper's next look for a deadlock answers,
%% `deadlock`, `running` or `delivering`, which the host shows by tracing
%% the look's return; a look begun before the trace is not traced.
next_look() ->
    Reaper = ern_rt:launch_reaper(),
    MFA = {ern_rt, look, 0},
    1 = erlang:trace_pattern(MFA, [{'_', [], [{return_trace}]}], [local]),
    erlang:trace(Reaper, true, [call]),
    try
        receive {trace, Reaper, return_from, MFA, Answer} -> Answer end
    after
        erlang:trace(Reaper, false, [call]),
        erlang:trace_pattern(MFA, false, [local])
    end.

%% Appendix E.23: an argument longer than the host takes is the program's
%% failure to start, with the host's reason. A regression test: the
%% arguments were the helper's own, which the host would not start, and
%% `start` answered that the helper failed
argument_too_long_test() ->
    Self = self(),
    Long = binary:copy(<<"x">>, 200000),
    ok = ern_rt:run_main(fun() -> Self ! {started, start(<<"echo">>, [Long])} end,
                         <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Left', {'Other', <<"argument list too long">>}}, ern_waits:wait(started)).

%% Appendix E.23, E.0 shape rule 8: a read answers `Left(Timeout)` when its
%% milliseconds pass, the program running on; the piece asked for it is the
%% next read's, and the exit status comes last. The program writes a line
%% only once it is given one, so the first read times out before anything
%% comes. A regression test of the rule, before which the program's one
%% time limit killed it; whether the piece comes before the next read or
%% while it waits is the host's, and the test does not tell them apart
read_times_out_and_the_piece_is_kept_test() ->
    Self = self(),
    Echo = [<<"-c">>, <<"read l; echo $l; read m; echo $m">>],
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, Echo),
               TimedOut = read(Program, 50),
               {'Right', 'Unit'} = write(Program, <<"hi\n">>, 5000),
               Hi = read(Program, 5000),
               {'Right', 'Unit'} = write(Program, <<"there\n">>, 5000),
               Self ! {reads, [TimedOut, Hi, read(Program, 5000), read(Program, 5000)]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{'Left', 'Timeout'}, {'Right', {'Stdout', <<"hi\n">>}},
                  {'Right', {'Stdout', <<"there\n">>}}, {'Right', {'Exited', 0}}],
                 ern_waits:wait(reads)).

%% Appendix E.23, E.0 shape rule 8: a read given no time, 0 or below, has
%% run out as it begins and answers `Left(Timeout)`, whatever has arrived,
%% the exit status the runtime holds among it, and takes nothing: the reads
%% with time after each take what came. A regression test: before the rule,
%% a read given no time answered what had arrived; a piece kept for the next
%% read while the program runs is not covered apart, its read taking the
%% same first clause
read_given_no_time_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Echo} = start(<<"echo">>, [<<"hi">>]),
               Running = read(Echo, 0),
               Piece = read(Echo, 5000),
               Exited = read(Echo, 5000),
               Self ! {reads, [Running, Piece, Exited, read(Echo, 0), read(Echo, -5),
                               read(Echo, 5000)]}
           end, <<"main">>, ern_helpers:quiet()),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual([Timeout, {'Right', {'Stdout', <<"hi\n">>}}, {'Right', {'Exited', 0}}, Timeout,
                  Timeout, {'Right', {'Exited', 0}}],
                 ern_waits:wait(reads)).

%% Appendix E.23, E.0 shape rule 8: a write given no time, 0 or below, has
%% run out as it begins, answers `Left(Timeout)` and gives the program
%% nothing: `cat` writes back the one write that had time, and once it has
%% exited a write given no time answers `Left(Timeout)` still, where one
%% with time answers `Left(Closed)`. A regression test: before the rule, the
%% bytes went to the program and the write answered whichever came first,
%% its time or the program's taking them
write_given_no_time_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               Writes = [write(Cat, <<"x\n">>, 0), write(Cat, <<"y\n">>, -1),
                         write(Cat, <<"z\n">>, 5000)],
               'Unit' = close_input(Cat),
               Ran = read_to_end(Cat, <<>>),
               Self ! {ran, {Writes, Ran, write(Cat, <<"w">>, 0), write(Cat, <<"w">>, 5000)}}
           end, <<"main">>, ern_helpers:quiet()),
    Timeout = {'Left', 'Timeout'},
    ?assertEqual({[Timeout, Timeout, {'Right', 'Unit'}], {<<"z\n">>, 0}, Timeout,
                  {'Left', 'Closed'}},
                 ern_waits:wait(ran)).

%% Appendix E.23, E.0 shape rule 8: a write to a program that takes no input
%% answers `Left(Timeout)` when its milliseconds pass, more than a pipe holds
%% being given. A regression test of the rule, before which the write
%% waited without a limit
write_times_out_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sleep">>, [<<"3">>]),
               Self ! {written, write(Program, binary:copy(<<"x">>, 400000), 200)},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Left', 'Timeout'}, ern_waits:wait(written)).

%% report Appendix E.23: once the program has taken the input it was behind
%% on, its helper holds none of it. The runtime gives the helper a write a
%% piece at a time (write_given_a_piece_at_a_time_test), and the helper
%% takes an input of any size: here one is given it whole, as one frame,
%% which the program takes nothing of until it is told. The helper has read
%% the whole input once the signal sent after it is answered; its memory,
%% as the host counts what it holds, is read before the input, then, and
%% once the program has taken it all, which the answer to the input after
%% it shows. The helper held the input, and gives back at least half of
%% what it held. A program that exits instead of reading is
%% exit_lets_input_go_test_'s
drained_input_let_go_test_() ->
    plain_helper(fun() ->
                     Size = 32 bsl 20,
                     {Before, Held, After} =
                         held_and_given_back(<<"exec cat > /dev/null">>, <<"a">>, Size),
                     ?assert(Held - Before >= Size div 1024),
                     ?assert(After - Before < (Held - Before) div 2)
                 end).

%% report Appendix E.23: once the program has exited, its helper holds none
%% of the input it was behind on, though no read has taken the exit and the
%% helper lives on for one. An input after the exit is answered `d` once
%% the helper has dropped the input before it, and the helper's memory is
%% read as drained_input_let_go_test_ reads it
exit_lets_input_go_test_() ->
    plain_helper(fun() ->
                     Size = 32 bsl 20,
                     {Before, Held, After} = held_and_given_back(<<"exit 3">>, <<"d">>, Size),
                     ?assert(Held - Before >= Size div 1024),
                     ?assert(After - Before < (Held - Before) div 2)
                 end).

%% A test of the memory the helper gives back, run where the helper is the
%% plain build: under `make sanitize` the address sanitizer's allocator
%% keeps what the helper frees, in its quarantine first, so that the host
%% is given none of it back; `make test` and `make test-full` run it.
plain_helper(Test) ->
    case os:getenv("ASAN_OPTIONS") of
        false -> Test;
        _ -> []
    end.

%% The helper's resident memory, in kilobytes, before an input of Size bytes
%% is given it whole, as one frame, for a program behind it (behind/1); once
%% the helper has read the input; and once the program, told to run Then,
%% has had the helper answer that input and one after it, each Answer.
held_and_given_back(Then, Answer, Size) ->
    Helper = helper(["sh", "-c", behind(Then)]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    true = port_command(Helper, <<"n">>),
    Number = receive {Helper, {data, <<"o", Line/binary>>}} -> binary_to_integer(string:trim(Line))
             end,
    {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
    Before = status_kb(HelperNumber, "VmRSS"),
    true = port_command(Helper, [$i, binary:copy(<<"x">>, Size)]),
    true = port_command(Helper, <<"k", 2>>),
    ?assertEqual(<<"g">>, receive {Helper, {data, Signaled}} -> Signaled end),
    Held = status_kb(HelperNumber, "VmRSS"),
    signaled(Number, "USR1"),
    true = port_command(Helper, <<"i", "x">>),
    Answers = [receive {Helper, {data, Frame}} -> Frame end || _ <- [whole, later]],
    After = status_kb(HelperNumber, "VmRSS"),
    port_close(Helper),
    ?assertEqual([Answer, Answer], Answers),
    {Before, Held, After}.

%% Appendix E.23: once every input is answered, the helper holds no record
%% of one. A hundred thousand empty inputs wait behind one the program is
%% behind on, each with its record, and are answered once the program takes
%% that one; the helper's memory is read as drained_input_let_go_test_
%% reads it
answered_inputs_let_go_test_() ->
    plain_helper(fun() ->
                     {Before, Held, After} = inputs_held_and_given_back(100000),
                     ?assert(Held > Before),
                     ?assert(After - Before < (Held - Before) div 2)
                 end).

%% The helper's resident memory, in kilobytes, before Count empty inputs
%% wait behind one, once it has read them, and once all are answered.
inputs_held_and_given_back(Count) ->
    Helper = helper(["sh", "-c", behind(<<"exec cat > /dev/null">>)]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    true = port_command(Helper, <<"n">>),
    Number = receive {Helper, {data, <<"o", Line/binary>>}} -> binary_to_integer(string:trim(Line))
             end,
    {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
    Before = status_kb(HelperNumber, "VmRSS"),
    %% more than a pipe holds, so that every input after it waits
    true = port_command(Helper, <<"i", (binary:copy(<<"x">>, 1 bsl 17))/binary>>),
    lists:foreach(fun(_) -> true = port_command(Helper, <<"i">>) end, lists:seq(1, Count)),
    true = port_command(Helper, <<"k", 2>>),
    ?assertEqual(<<"g">>, receive {Helper, {data, Frame}} -> Frame end),
    Held = status_kb(HelperNumber, "VmRSS"),
    signaled(Number, "USR1"),
    ok = taken(Helper, Count + 1),
    After = status_kb(HelperNumber, "VmRSS"),
    port_close(Helper),
    {Before, Held, After}.

%% Until the helper has said of Count inputs that the program took them.
taken(_Helper, 0) ->
    ok;
taken(Helper, Count) ->
    receive {Helper, {data, <<"a">>}} -> taken(Helper, Count - 1) end.

%% report Appendix E.23: a write after `closeInput` answers `Left(Closed)` at
%% once, its bytes dropped, under pipes as under a terminal. Under pipes the
%% program is behind on what was written before, which is still its input:
%% `cat`, told to begin once the input has been closed, takes it and writes
%% it back whole before it exits. Without the mend the write waited behind
%% that input its whole time and answered `Left(Timeout)`. Under a terminal
%% the hangup drops what the program has not taken, and the write was
%% answered so before; that half is a regression test
write_after_close_input_closed_test() ->
    Self = self(),
    Input = << <<(N rem 251)>> || N <- lists:seq(1, 1 bsl 18) >>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"sh">>, [<<"-c">>, behind(<<"exec cat">>)]),
               Number = first_line(Cat),
               {'Left', 'Timeout'} = write(Cat, Input, 1),
               'Unit' = close_input(Cat),
               Late = write(Cat, <<"late">>, 2000),
               signaled(Number, "USR1"),
               Self ! {piped, {Late, read_to_end(Cat, <<>>)}},
               ern_rt:kill(Cat),
               {'Right', Terminal} = start_terminal(<<"cat">>, [], ?SIZE),
               'Unit' = close_input(Terminal),
               Self ! {hung_up, write(Terminal, <<"late">>, 2000)},
               ern_rt:kill(Terminal)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Left', 'Closed'}, {Input, 0}}, ern_waits:wait(piped)),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(hung_up)).

%% report Appendix E.23, and CLAUDE.md's *What the user wants of Ernest*: a write's time running
%% out costs the program's process the same however many writes wait
%% beside it, so that writes that run out together are each answered on
%% time. The work is the host's count of the process's reductions, from the
%% moment every write is in its mailbox to the last answer, for a number of
%% writes and for four times as many. Work that grows with the writes that
%% wait grows sixteen times, and work that does not four times and a
%% little more; the bound is eight, between the two
writes_time_out_without_a_scan_test_() ->
    {timeout, 60, fun() ->
                      One = timed_out_reductions(500),
                      ?assert(timed_out_reductions(2000) < 8 * One)
                  end}.

%% The reductions of a program's process as Count writes of a millisecond
%% each, all in its mailbox before it takes the first, wait behind one more
%% than a pipe holds and are answered `Left(Timeout)`.
timed_out_reductions(Count) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sleep} = start(<<"sleep">>, [<<"1000">>]),
               {'Left', 'Timeout'} = write(Sleep, binary:copy(<<"x">>, 1 bsl 17), 1),
               EntryProcess = self(),
               erlang:suspend_process(Sleep),
               Callers = [erlang:spawn(fun() ->
                                           EntryProcess ! {written, write(Sleep, <<"x">>, 1)}
                                       end)
                          || _ <- lists:seq(1, Count)],
               lists:foreach(fun(Caller) -> ok = ern_waits:calling(Caller) end, Callers),
               {reductions, Before} = erlang:process_info(Sleep, reductions),
               erlang:resume_process(Sleep),
               lists:foreach(fun(_) -> receive {written, {'Left', 'Timeout'}} -> ok end end,
                             Callers),
               {reductions, After} = erlang:process_info(Sleep, reductions),
               Self ! {reductions, After - Before},
               ern_rt:kill(Sleep)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

%% report Appendix E.23, and CLAUDE.md's *What the user wants of Ernest*: a read's time running
%% out, and the end of a read's caller, cost the program's process the same
%% however many reads wait beside it, each counted as the writes' are
%% (writes_time_out_without_a_scan_test_). A regression test, written after
%% the mend and seen to fail without it: the reads were a list rebuilt at
%% each time that ran out and each caller that ended, and counted at each
%% read that came, and a read let go of its caller's monitor by looking
%% through the mailbox for its `DOWN`, which the `DOWN`s of the other
%% callers fill. It does not cover a read whose caller is found ended as
%% a piece comes (given/5), nor the answers that go to every read at once
%% as the program exits or its helper fails
reads_time_out_without_a_scan_test_() ->
    {timeout, 60, fun() ->
                      One = timed_out_read_reductions(500),
                      ?assert(timed_out_read_reductions(2000) < 8 * One)
                  end}.

%% report Appendix E.23: the same, of the callers that end.
reads_dropped_without_a_scan_test_() ->
    {timeout, 60, fun() ->
                      One = dropped_read_reductions(500),
                      ?assert(dropped_read_reductions(2000) < 8 * One)
                  end}.

%% The reductions of a program's process as Count reads of a millisecond
%% each, all in its mailbox before it takes the first, of a program that
%% writes nothing, are answered `Left(Timeout)`.
timed_out_read_reductions(Count) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sleep} = start(<<"sleep">>, [<<"1000">>]),
               EntryProcess = self(),
               erlang:suspend_process(Sleep),
               Readers = [erlang:spawn(fun() -> EntryProcess ! {read, read(Sleep, 1)} end)
                          || _ <- lists:seq(1, Count)],
               lists:foreach(fun(Reader) -> ok = ern_waits:calling(Reader) end, Readers),
               {reductions, Before} = erlang:process_info(Sleep, reductions),
               erlang:resume_process(Sleep),
               lists:foreach(fun(_) -> receive {read, {'Left', 'Timeout'}} -> ok end end,
                             Readers),
               {reductions, After} = erlang:process_info(Sleep, reductions),
               Self ! {reductions, After - Before},
               ern_rt:kill(Sleep)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

%% The reductions of a program's process as the callers of Count reads of a
%% program that writes nothing, all taken, end, from the moment the first is
%% killed to the moment the process has taken every caller's `DOWN`, which
%% the host shows by tracing what the process takes into its mailbox, and
%% answered a read given no time after them.
dropped_read_reductions(Count) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sleep} = start(<<"sleep">>, [<<"1000">>]),
               Readers = [erlang:spawn(fun() -> read(Sleep, 600000) end)
                          || _ <- lists:seq(1, Count)],
               lists:foreach(fun(Reader) -> ok = ern_waits:calling(Reader) end, Readers),
               ok = ern_waits:until(Sleep, fun() ->
                                               erlang:process_info(Sleep, message_queue_len)
                                                   =:= {message_queue_len, 0}
                                           end),
               1 = erlang:trace(Sleep, true, ['receive']),
               {reductions, Before} = erlang:process_info(Sleep, reductions),
               lists:foreach(fun(Reader) -> exit(Reader, kill) end, Readers),
               lists:foreach(fun(_) ->
                                 receive {trace, Sleep, 'receive', {_, _, process, _, _}} -> ok end
                             end, Readers),
               1 = erlang:trace(Sleep, false, ['receive']),
               {'Left', 'Timeout'} = read(Sleep, 0),
               {reductions, After} = erlang:process_info(Sleep, reductions),
               Self ! {reductions, After - Before},
               ern_rt:kill(Sleep)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

%% report Appendix E.23, §7.4: a helper that ends while a frame is on its
%% way to it has failed, every time, and the write that meets its end
%% faults with E.23's cause, its program's process living on. The host
%% learns of the end two ways: from the helper's exit status, which the
%% host's forker, erl_child_setup, reports, and from a write to the
%% helper's closed pipe, which ends the port with the host's `epipe`. The
%% forker is held still here while the helper is killed, so that the write
%% comes first; it is signaled through a shell opened before, since an open
%% waits on it. The helper is killed once it has answered the start's
%% input, so that the write is given it. Without the mend the program's
%% process ended with the host's `epipe`, the write unanswered; a failure
%% as the program starts is not covered
helper_ended_under_a_write_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sleep">>, [<<"1000">>]),
               ok = start_input_answered(Program),
               Helper = helper_number(Program),
               Shell = open_port({spawn_executable, os:find_executable("sh")}, [binary]),
               Forker = parent_number(Helper),
               MonitorRef = erlang:monitor(process, Program),
               %% watched before the forker stops, which a watch's start needs
               Watcher = ern_waits:number_watched(integer_to_list(Helper)),
               Met = try
                         ok = ern_waits:number_stopped(
                                Forker, fun() -> commanded(Shell, ["kill -STOP ", Forker]) end),
                         commanded(Shell, ["kill -KILL ", Helper]),
                         ended = ern_waits:number_ended(Watcher),
                         WriteReply = alias(),
                         Program ! {'Write', <<"x">>, 5000, {WriteReply, self()}},
                         receive
                             {WriteReply, fault, Cause} -> {fault, Cause};
                             {'DOWN', MonitorRef, process, _, ExitReason} -> {ended, ExitReason}
                         after 5000 -> timeout
                         end
                     after
                         commanded(Shell, ["kill -CONT ", Forker]),
                         port_close(Shell)
                     end,
               Self ! {met, {Met, erlang:is_process_alive(Program)}},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{fault, <<"the runtime's helper ern_exec failed">>}, true}, ern_waits:wait(met)).

%% A command run by the shell Shell opened, once the shell has said so.
commanded(Shell, Command) ->
    true = port_command(Shell, [lists:concat(Command), "; echo done\n"]),
    receive {Shell, {data, <<"done\n">>}} -> ok end.

%% The number of the process of the operating system's that started the
%% process of Number, from what the host shows of it (stat_fields/1).
parent_number(Number) ->
    [_State, Parent | _] = stat_fields(integer_to_list(Number)),
    Parent.

%% The number of the one process the process of Number started.
child_number(Number) ->
    Task = integer_to_list(Number),
    {ok, Listed} = file:read_file(lists:concat(["/proc/", Task, "/task/", Task, "/children"])),
    [Child] = string:lexemes(binary_to_list(Listed), " \n"),
    Child.

%% report Appendix E.23: a write's bytes are held once on the node, the
%% caller's own, and of them a piece at most in the host's port and in the
%% helper, which the runtime gives them a piece at a time. The program
%% takes nothing until it is told and then takes it all, which the answer
%% to a write after it shows. The node's allocators of binaries, of
%% temporary copies and of its ports' data are read for the most each held,
%% and the helper's memory for the most it held. A piece is 64 KiB, which the
%% helper reads into a buffer of twice its size, so each grows by less
%% than a MiB, sixteen pieces, for a write of 10 MiB. A regression test:
%% the host's port copied a write given it whole twice, as its command and
%% in its queue, and the helper read it whole.
%%
%% Under `make sanitize` the helper's figure is left out and the node's
%% kept: the address sanitizer's allocator keeps each piece the helper
%% frees, in its quarantine, so that the helper grows by the whole write
%% (plain_helper/1). That case written with the fix, without which the
%% test failed there, the helper grown by 14.9 MB
write_held_once_test() ->
    Grown = held_for_a_write(10 bsl 20),
    Counted = case os:getenv("ASAN_OPTIONS") of
                  false -> Grown;
                  _ -> [Held || {node, _} = Held <- Grown]
              end,
    ?assertMatch([{node, _} | _], Counted),
    ?assertEqual([], [{Where, Bytes} || {Where, Bytes} <- Counted, Bytes >= 1 bsl 20]).

%% The most bytes the node's allocators that hold a command's bytes and the
%% helper grew by, the write's caller's own bytes not counted, for one
%% write of Size bytes to a program that takes it once it is told.
held_for_a_write(Size) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, behind(<<"exec cat > /dev/null">>)]),
               Number = first_line(Program),
               Helper = helper_number(Program),
               Bytes = binary:copy(<<"x">>, Size),
               {Base, _} = allocated(),
               HelperBase = status_kb(Helper, "VmHWM"),
               {'Left', 'Timeout'} = write(Program, Bytes, 1),
               signaled(Number, "USR1"),
               {'Right', 'Unit'} = write(Program, <<"x">>, 60000),
               {_, Most} = allocated(),
               Self ! {held, [{node, Most - Base},
                              {helper, 1024 * (status_kb(Helper, "VmHWM") - HelperBase)}]},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(held).

%% The bytes the host's allocators of binaries, of temporary copies and of
%% its drivers' data hold, and the most each held since this was last
%% asked, each summed over the allocators and their instances.
allocated() ->
    Sizes = [Size || Allocator <- [binary_alloc, temp_alloc, driver_alloc],
                     {instance, _, Info} <- erlang:system_info({allocator, Allocator}),
                     {Kind, Carriers} <- Info, Kind =:= mbcs orelse Kind =:= sbcs,
                     {blocks, Blocks} <- [lists:keyfind(blocks, 1, Carriers)],
                     {_, Block} <- Blocks,
                     {size, _, _, _} = Size <- [lists:keyfind(size, 1, Block)]],
    {lists:sum([Now || {size, Now, _, _} <- Sizes]),
     lists:sum([Most || {size, _, Most, _} <- Sizes])}.

%% report Appendix E.23: a write is given the helper a piece at a time, as
%% `i` frames of at most 65,536 bytes, the most the helper reads of its
%% input at once, each given once the helper has answered the one before:
%% the pieces of two writes that wait reach it whole and in order, and the
%% end of the input closeInput makes comes after the last. The program
%% takes nothing until it is told, so both writes time out first and wait.
%% The helper's port is traced once it has answered every input before,
%% the trace showing each command it takes and each frame it sends, in
%% order. A regression test: a write was given the helper whole, as one
%% frame, which the host's port copied and queued and the helper read whole
write_given_a_piece_at_a_time_test() ->
    Self = self(),
    First = << <<(N rem 251)>> || N <- lists:seq(1, 300000) >>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, behind(<<"exec cat > /dev/null">>)]),
               Number = first_line(Program),
               {'Right', 'Unit'} = write(Program, <<>>, 60000),
               Helper = helper_of(Program),
               1 = erlang:trace(Helper, true, ['receive', send]),
               Written = [write(Program, First, 1), write(Program, <<"last">>, 1)],
               'Unit' = close_input(Program),
               signaled(Number, "USR1"),
               {<<>>, 0} = read_to_end(Program, <<>>),
               TraceRef = erlang:trace_delivered(all),
               receive {trace_delivered, all, TraceRef} -> ok end,
               Self ! {given, {Written, inputs_given(Helper, 0, [])}},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    {Written, Given} = ern_waits:wait(given),
    Pieces = [Piece || {piece, Piece, _} <- Given],
    ?assertEqual({[{'Left', 'Timeout'}, {'Left', 'Timeout'}], <<First/binary, "last">>, ended},
                 {Written, iolist_to_binary(Pieces), lists:last(Given)}),
    ?assertEqual([], [{byte_size(Piece), Unanswered} || {piece, Piece, Unanswered} <- Given,
                                                         byte_size(Piece) > 65536
                                                             orelse Unanswered > 0]).

%% report Appendix E.23: a command's input is the program's first, given
%% the helper a piece at a time as a write's bytes are, and `closeInput`
%% ends the input after it: `cat`, given 300,000 bytes and its input closed
%% at once, writes them back whole and in order, and exits. Written after
%% the code, which gives the input at the start in pieces; it passed under
%% the old code too, which gave it whole
input_given_at_the_start_test() ->
    Self = self(),
    Input = << <<(N rem 251)>> || N <- lists:seq(1, 300000) >>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = started(setelement(4, inheriting(<<"cat">>, []), Input)),
               'Unit' = close_input(Cat),
               Self ! {ran, read_to_end(Cat, <<>>)},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({Input, 0}, ern_waits:wait(ran)).

%% The inputs the traced port of a helper took, in order, until no trace of
%% it is left: `{piece, Bytes, Unanswered}` for each `i` frame, Unanswered
%% the count of those before it the helper had yet to answer with `a` or
%% `d`, and `ended` for the end of the input.
inputs_given(Helper, Unanswered, Given) ->
    receive
        {trace, Helper, 'receive', {_, {command, <<"i", Piece/binary>>}}} ->
            inputs_given(Helper, Unanswered + 1, [{piece, Piece, Unanswered} | Given]);
        {trace, Helper, 'receive', {_, {command, <<"e">>}}} ->
            inputs_given(Helper, Unanswered, [ended | Given]);
        {trace, Helper, send, {Helper, {data, <<Answer>>}}, _} when Answer =:= $a; Answer =:= $d ->
            inputs_given(Helper, Unanswered - 1, Given);
        {trace, Helper, _, _} ->
            inputs_given(Helper, Unanswered, Given);
        {trace, Helper, _, _, _} ->
            inputs_given(Helper, Unanswered, Given)
    after 0 ->
        lists:reverse(Given)
    end.

%% report Appendix E.23: a request answered holds no timer: a write and a
%% read answered before their milliseconds pass each cancel the timer they
%% armed, which the program's process does before it answers. A regression
%% test: each timer stayed armed until its time, and a write's then
%% answered `Left(Timeout)` to a reply already answered
answered_requests_hold_no_timer_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"cat">>, []),
               Ms = 600000,
               Requests = fun() -> {write(Program, <<"x">>, Ms), read(Program, Ms)} end,
               Self ! {timers, ern_waits:timers(Program, Requests, fun() -> ok end)},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    {Answers, Armed, Canceled} = ern_waits:wait(timers),
    ?assertEqual({{'Right', 'Unit'}, {'Right', {'Stdout', <<"x">>}}}, Answers),
    ?assertEqual({2, Armed}, {length(Armed), Canceled}).

%% Appendix E.0 rule 8, E.23: a program's request has no upper bound on its
%% time: a write and a read each given more than the host's longest timer,
%% 2^32 - 1 ms, wait on as that timer ends, and are answered as any other,
%% the write once the program, told through a named pipe, takes its input,
%% which is more than the host's pipe holds. Written after the code
requests_given_a_long_time_test() ->
    Fifo = filename:join(node_dir("ern_os_long_"), "go"),
    "" = os:cmd("mkfifo " ++ Fifo),
    Takes = <<"read go < \"$0\"; cat > /dev/null; echo done">>,
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, Takes, list_to_binary(Fifo)]),
               Long = 5000000000,
               Bytes = binary:copy(<<1>>, 1 bsl 20),
               Write = ern_waits:armed_again(Program,
                                             {write, fun() -> write(Program, Bytes, Long) end}),
               "" = os:cmd("echo go > " ++ Fifo),
               Self ! {write, {Write, ern_waits:wait(write)}},
               Read = ern_waits:armed_again(Program, {read, fun() -> read(Program, Long) end}),
               'Unit' = close_input(Program),
               Self ! {read, {Read, ern_waits:wait(read)}},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    Slices = {1 bsl 32 - 1, 1 bsl 32 - 1},
    ?assertEqual({Slices, {'Right', 'Unit'}}, ern_waits:wait(write)),
    ?assertEqual({Slices, {'Right', {'Stdout', <<"done\n">>}}}, ern_waits:wait(read)).

%% report Appendix E.23: a program starts with no signal ignored and none
%% blocked, under pipes and under a terminal, though the runtime and its
%% helper ignore some: the program writes what the host shows of itself.
%% Written after the code
no_signal_ignored_test() ->
    Self = self(),
    Shown = [<<"-E">>, <<"^Sig(Blk|Ign)">>, <<"/proc/self/status">>],
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Piped} = start(<<"grep">>, Shown),
               {'Right', Terminal} = start_terminal(<<"grep">>, Shown, ?SIZE),
               Self ! {shown, [read_to_end(Piped, <<>>), read_to_end(Terminal, <<>>)]}
           end, <<"main">>, ern_helpers:quiet()),
    [{Piped, 0}, {Terminal, 0}] = ern_waits:wait(shown),
    None = <<"0000000000000000">>,
    ?assertEqual(lists:duplicate(2, [<<"SigBlk:">>, None, <<"SigIgn:">>, None]),
                 [binary:split(Text, [<<"\t">>, <<"\r">>, <<"\n">>], [global, trim_all])
                  || Text <- [Piped, Terminal]]).

%% report §6.9, Appendix E.23: `give` makes another process a program's
%% owner, so that it outlives the process that started it and is killed
%% when its new owner dies. A regression test of the rule, before which a
%% program could not be given
give_test() ->
    given(fun start/2).

%% report Appendix E.23: a program under a terminal is given, and killed
%% with its owner, as one `start` started is
terminal_give_test() ->
    given(fun(Program, Arguments) -> start_terminal(Program, Arguments, ?SIZE) end).

%% Two programs Start starts, one given to a keeper and the other killed
%% with the process that started them, and the given one killed with the
%% keeper.
given(Start) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Keeper = erlang:spawn(fun() -> receive stop -> ok end end),
               %% the starter starts two, gives one, and ends: the other,
               %% killed of that end, shows the end has been told
               Forever = [<<"-f">>, <<"/dev/null">>],
               _ = erlang:spawn(fun() ->
                                    {'Right', Given} = Start(<<"tail">>, Forever),
                                    {'Right', Unkept} = Start(<<"tail">>, Forever),
                                    Given ! {'Give', Keeper},
                                    EntryProcess ! {programs, {Given, Unkept}}
                                end),
               {Program, Unkept} = ern_waits:wait(programs),
               UnkeptRef = erlang:monitor(process, Unkept),
               receive {'DOWN', UnkeptRef, process, _, _} -> ok end,
               ok = ern_waits:waiting(Program),
               Self ! {alive, erlang:is_process_alive(Program)},
               MonitorRef = erlang:monitor(process, Program),
               Keeper ! stop,
               Ended = fun() ->
                           receive {'DOWN', MonitorRef, _, _, ExitReason} -> ExitReason
                           after 5000 -> alive
                           end
                       end,
               Self ! {ended, Ended()}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(true, ern_waits:wait(alive)),
    ?assertEqual({ern, killed}, ern_waits:wait(ended)).

%% report Appendix E.23: a program under a terminal of the size given: a
%% line written to it is echoed and given to the program, its size is the
%% one given, a line feed it writes arrives after a carriage return, the
%% echo comes before what the program writes after taking the line, and
%% its exit status comes last. The program writes after the line it reads,
%% since the echo of a line a program exits on may not arrive; neither
%% that echo nor the echo of a line written while the program writes is
%% tested
terminal_test() ->
    Self = self(),
    Script = <<"stty size; read line; echo \"took $line\"; exit 3">>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, Script], ?SIZE),
               Sized = read_until(Sh, <<"24 80\r\n">>, <<>>),
               {'Right', 'Unit'} = write(Sh, <<"typed\n">>, 5000),
               Self ! {ran, {Sized, read_to_end(Sh, <<>>)}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({<<"24 80\r\n">>, {<<"typed\r\ntook typed\r\n">>, 3}}, ern_waits:wait(ran)).

%% report Appendix E.23: a program's standard output and standard error
%% come merged through its terminal, each piece read as `Stdout`
terminal_merges_streams_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, <<"echo out; echo err 1>&2">>],
                                              ?SIZE),
               Self ! {ran, read_to_end(Sh, <<>>)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({<<"out\r\nerr\r\n">>, 0}, ern_waits:wait(ran)).

%% report Appendix E.23: a resize sets the terminal's size and tells the
%% program's foreground, which reads the new size when told. The program
%% blocks the signal before it says it is ready, and takes it with
%% sigwait, so that a resize that comes before its wait is kept for it.
%%
%% A regression test, changed after the code: the program took the signal
%% in a handler and waited in signal.pause(), and a signal that came after
%% Python's last look for one and before pause(2) left the handler to the
%% next signal, which never came. In 24 hosts at once beside 15 busy loops
%% it hung so in about one run of 500 (the log's *A Signal Before the
%% Pause*). A program that takes the signal through a handler is not
%% covered
resize_test() ->
    Self = self(),
    Told = <<"import fcntl, os, signal, struct, termios\n"
             "signal.pthread_sigmask(signal.SIG_BLOCK, {signal.SIGWINCH})\n"
             "os.write(1, b'ready\\n')\n"
             "while True:\n"
             "    signal.sigwait({signal.SIGWINCH})\n"
             "    size = fcntl.ioctl(1, termios.TIOCGWINSZ, bytes(8))\n"
             "    os.write(1, b'%d %d\\n' % struct.unpack('HHHH', size)[:2])\n">>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Python} = start_terminal(<<"python3">>, [<<"-c">>, Told], ?SIZE),
               _ = read_until(Python, <<"ready\r\n">>, <<>>),
               Resized = resize(Python, {'Size', 30, 100}),
               Self ! {resized, {Resized, read_until(Python, <<"30 100\r\n">>, <<>>)}},
               ern_rt:kill(Python)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Right', 'Unit'}, <<"30 100\r\n">>}, ern_waits:wait(resized)).

%% report Appendix E.23: a program `start` started has no terminal, and a
%% resize of it answers `Left(NotATerminal)`, whatever the size
resize_without_a_terminal_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               Self ! {resized, [resize(Cat, ?SIZE), resize(Cat, {'Size', -1, 80})]},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{'Left', 'NotATerminal'}, {'Left', 'NotATerminal'}], ern_waits:wait(resized)).

%% report Appendix E.23: a count of rows or columns below 0 or above 65535
%% is one the host cannot take, which `startTerminal` and `resize` answer
%% `Left(Invalid(text))`, the text the count; 0 and 65535 are taken
terminal_size_out_of_range_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Started = [start_terminal(<<"true">>, [], Size)
                          || Size <- [{'Size', -1, 80}, {'Size', 24, 65536}]],
               {'Right', Cat} = start_terminal(<<"cat">>, [], ?SIZE),
               Resized = [resize(Cat, Size)
                          || Size <- [{'Size', 65536, 80}, {'Size', 24, -1}, {'Size', 0, 65535}]],
               Self ! {answers, {Started, Resized}},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    Invalid = fun(Count) ->
                  {'Left', {'Invalid', <<"the ", Count/binary, " are not from 0 to 65535">>}}
              end,
    ?assertEqual({[Invalid(<<"rows -1">>), Invalid(<<"columns 65536">>)],
                  [Invalid(<<"rows 65536">>), Invalid(<<"columns -1">>), {'Right', 'Unit'}]},
                 ern_waits:wait(answers)).

%% report Appendix E.23: a resize's answers in their order: a program
%% `start` started answers `Left(NotATerminal)` whatever the size and once
%% it has exited, then a size the host cannot take answers `Left(Invalid(_))`,
%% then a terminal hung up or a program exited answers `Left(Closed)`, as a
%% write does. The program hung up ignores the hangup, which its `sleep`
%% inherits, so that it runs on after it. A regression test: before the
%% rule, a resize after the hangup or the exit answered `Right(Unit)`
resize_answers_in_order_test() ->
    Self = self(),
    Wrong = {'Size', 65536, 80},
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               'Unit' = close_input(Cat),
               {<<>>, 0} = read_to_end(Cat, <<>>),
               {'Right', Held} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Held, <<"ready\r\n">>, <<>>),
               'Unit' = close_input(Held),
               HungUp = [resize(Held, Wrong), resize(Held, ?SIZE)],
               ern_rt:kill(Held),
               {'Right', True} = start_terminal(<<"true">>, [], ?SIZE),
               {<<>>, 0} = read_to_end(True, <<>>),
               Self ! {answers, {[resize(Cat, Wrong), resize(Cat, ?SIZE)], HungUp,
                                 [resize(True, Wrong), resize(True, ?SIZE)]}}
           end, <<"main">>, ern_helpers:quiet()),
    NotATerminal = {'Left', 'NotATerminal'},
    Invalid = {'Left', {'Invalid', <<"the rows 65536 are not from 0 to 65535">>}},
    Closed = {'Left', 'Closed'},
    ?assertEqual({[NotATerminal, NotATerminal], [Invalid, Closed], [Invalid, Closed]},
                 ern_waits:wait(answers)).

%% report Appendix E.23: `closeInput` hangs the terminal up: the program is
%% sent the hangup, which ends `sleep`, which reads nothing, with 128 and
%% the hangup's number, and nothing more it writes arrives
close_input_hangs_up_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sleep} = start_terminal(<<"sh">>,
                                                 [<<"-c">>, <<"echo ready; exec sleep 1000">>],
                                                 ?SIZE),
               _ = read_until(Sleep, <<"ready\r\n">>, <<>>),
               'Unit' = close_input(Sleep),
               Self ! {ended, read_to_end(Sleep, <<>>)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({<<>>, 129}, ern_waits:wait(ended)).

%% report Appendix E.23: a program that closes its terminal itself is hung up
%% where a read of it waits, by a signal it can handle: `sh`, whose trap
%% exits with 7, waits for a `sleep` that holds no terminal either. It does
%% not cover a program no read of which waits
closed_terminal_hangs_up_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>,
                                              [<<"-c">>, <<"trap 'exit 7' HUP; echo ready;"
                                                           " exec <&- >&- 2>&-; sleep 1000 &"
                                                           " wait">>],
                                              ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               Self ! {ended, read_to_end(Sh, <<>>)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({<<>>, 7}, ern_waits:wait(ended)).

%% report Appendix E.23: under a terminal `closeInput` answers once the
%% terminal is hung up, so that what its caller does next, by whatever way,
%% comes after the hangup: once it has returned, the helper holds no
%% descriptor of the terminal's master, whose last close is the hangup, as
%% the host shows it. The program ignores the hangup and runs on. Written
%% before the code, under which `closeInput` was a send: the helper still
%% held the master in 6 rounds of 101, and in 20 of 20 where a scratch
%% copy's helper waited 20 ms before each hangup, which the new code passed
close_input_answers_once_hung_up_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               Helper = helper_number(Sh),
               Before = masters(Helper),
               'Unit' = close_input(Sh),
               Self ! {masters, {Before > 0, masters(Helper)}},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({true, 0}, ern_waits:wait(masters)).

%% report Appendix E.23: `closeInput` answers at once where the input is
%% closed already or the program has exited. With its helper stopped by the
%% host, a second `closeInput` under a terminal answers, and so does a first
%% under pipes, whose end stands behind what was written before once the
%% program's process has given it to the helper, a write after it answering
%% `Left(Closed)` too; the end reaches `cat` after the byte written before,
%% once the helper goes on. Once the exit is read, `closeInput` answers with
%% no helper left. Written before the code, under which `closeInput` was a
%% send that answered at once always, and passed there
close_input_answers_at_once_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               'Unit' = close_input(Sh),
               Again = stopped(Sh, fun() -> close_input(Sh) end),
               ern_rt:kill(Sh),
               {'Right', Cat} = start(<<"cat">>, []),
               {'Right', 'Unit'} = write(Cat, <<"x">>, 5000),
               Piped = stopped(Cat, fun() -> {close_input(Cat), write(Cat, <<"y">>, 5000)} end),
               Ran = read_to_end(Cat, <<>>),
               Self ! {answers, {Again, Piped, Ran, close_input(Cat)}},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Unit', {'Unit', {'Left', 'Closed'}}, {<<"x">>, 0}, 'Unit'},
                 ern_waits:wait(answers)).

%% report Appendix E.23: a `closeInput` that comes while the terminal's
%% hangup is owed waits for that hangup too, the input closed only once it
%% is made, so that each close returns once the terminal is hung up. With
%% the helper stopped by the host, two closers wait in their calls once the
%% program's process has taken both requests, neither answered, and once
%% the helper goes on each answers with no descriptor of the master left.
%% Written after the code, a regression test; under the old code, whose
%% close was a send, the closers had returned, and it failed 50 rounds of 50
close_input_waits_while_the_hangup_is_owed_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               EntryProcess = self(),
               Helper = helper_number(Sh),
               Closing = fun(Tag) ->
                                 Close = fun() ->
                                                 Closed = close_input(Sh),
                                                 EntryProcess ! {Tag, Closed, masters(Helper)}
                                         end,
                                 ern_rt:process_of(ern_rt:spawn_monitored(
                                                     Close, fun(Down) -> {Tag, Down} end,
                                                     <<"closer">>))
                         end,
               Unanswered = stopped(Sh, fun() ->
                                            Closers = [Closing(first), Closing(second)],
                                            [ok = ern_waits:calling(Closer) || Closer <- Closers],
                                            ok = ern_waits:waiting(Sh),
                                            [process_info(Closer, message_queue_len)
                                             || Closer <- Closers]
                                        end),
               Answered = [receive {Tag, Answer, Masters} -> {Answer, Masters} end
                           || Tag <- [first, second]],
               Self ! {closes, {Unanswered, Answered}},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({[{message_queue_len, 0}, {message_queue_len, 0}], [{'Unit', 0}, {'Unit', 0}]},
                 ern_waits:wait(closes)).

%% report Appendix E.23: under a terminal the hangup drops the input the
%% program has not taken, each write of it answering `Left(Closed)`. With
%% the helper stopped by the host, a write of a MiB, whose first piece the
%% helper has been given and whose rest waits, a write of a byte behind it
%% and a close each wait in their calls, the program's process having taken
%% each in turn; once the helper goes on, both writes answer so and the
%% close answers once the terminal is hung up. `sh`, ignoring the hangup,
%% reads nothing. Written after the code, which gives a write a piece at a
%% time and drops at the hangup what it has not given; it passed under the
%% old code too, whose helper dropped what the terminal had not taken
close_input_drops_the_writes_that_wait_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               EntryProcess = self(),
               Calling = fun(Tag, Call) ->
                                 Answer = fun() -> EntryProcess ! {answered, Tag, Call()} end,
                                 Caller = ern_rt:spawn_monitored(Answer,
                                                                 fun(Down) -> {Tag, Down} end,
                                                                 <<"caller">>),
                                 ok = ern_waits:calling(ern_rt:process_of(Caller)),
                                 ok = ern_waits:until(Sh, fun(Status) ->
                                                                  Status =:= waiting
                                                                      andalso is_taken(Sh)
                                                          end)
                         end,
               Large = binary:copy(<<"x">>, 1 bsl 20),
               stopped(Sh, fun() ->
                               Calling(large, fun() -> write(Sh, Large, 600000) end),
                               Calling(small, fun() -> write(Sh, <<"y">>, 600000) end),
                               Calling(closed, fun() -> close_input(Sh) end)
                           end),
               Answers = [receive {answered, Tag, Answer} -> Answer end
                          || Tag <- [large, small, closed]],
               Self ! {answers, Answers},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{'Left', 'Closed'}, {'Left', 'Closed'}, 'Unit'], ern_waits:wait(answers)).

%% report Appendix E.23: `closeInput` on a program whose process has ended
%% does nothing, and returns: one that waits for the hangup as the program
%% is killed, and one after. The helper is stopped by the host, so that the
%% first waits, and the kill comes once the closer waits in its call and the
%% program's process has taken its request. A regression test of the rule,
%% before which each faulted, as `Address.callForever` does on an ended
%% process
close_input_on_an_ended_program_does_nothing_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               Waiting = stopped(Sh, fun() ->
                                         Closer = closer(Sh, waiting),
                                         ok = ern_waits:calling(ern_rt:process_of(Closer)),
                                         ok = ern_waits:waiting(Sh),
                                         ern_rt:kill(Sh),
                                         receive {waiting, Down} -> Down end
                                     end),
               _ = closer(Sh, later),
               Self ! {downs, {Waiting, receive {later, Later} -> Later end}}
           end, <<"main">>, ern_helpers:quiet()),
    {Waiting, Later} = ern_waits:wait(downs),
    ?assertMatch({{'Down', _, 'Returned', _}, {'Down', _, 'Returned', _}}, {Waiting, Later}).

%% report §8.6, Appendix E.23: a run whose one process waits in `closeInput`
%% for the terminal's hangup is no deadlock: the reaper's look answers that
%% something can still deliver, the program counting as a computation whose
%% completion would, and once the helper, stopped by the host until the
%% look, goes on, the close answers and the run ends. Written before the
%% code, under which the close was a send that waited for nothing, and the
%% observer found the run ended in 50 rounds of 50
close_input_waiting_is_no_deadlock_test_() ->
    {timeout, 30, fun close_input_waiting_is_no_deadlock/0}.

close_input_waiting_is_no_deadlock() ->
    Self = self(),
    Observer = spawn(fun() ->
                         receive {closing, EntryProcess, Number} ->
                             try
                                 ok = ern_waits:calling(EntryProcess),
                                 Self ! {looked, next_look()}
                             after
                                 os:cmd("kill -CONT " ++ Number)
                             end
                         end
                     end),
    Outcome = ern_rt:run_main(
                fun() ->
                    {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, ?IGNORING_HANGUP], ?SIZE),
                    _ = read_until(Sh, <<"ready\r\n">>, <<>>),
                    Number = integer_to_list(helper_number(Sh)),
                    ok = ern_waits:number_stopped(Number),
                    Observer ! {closing, self(), Number},
                    close_input(Sh)
                end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(delivering, ern_waits:wait(looked)),
    ?assertEqual(ok, Outcome).

%% A process that closes Program's input, whose `Down` comes to the caller
%% tagged Tag.
closer(Program, Tag) ->
    ern_rt:spawn_monitored(fun() -> close_input(Program) end, fun(Down) -> {Tag, Down} end,
                           <<"closer">>).

%% What Then answers while the helper of Program is stopped by the host, so
%% that what it answers comes without the helper.
stopped(Program, Then) ->
    Number = integer_to_list(helper_number(Program)),
    ok = ern_waits:number_stopped(Number),
    try Then() after os:cmd("kill -CONT " ++ Number) end.

%% How many descriptors of a terminal's master the process of Number holds,
%% each named by its link as the host's device of masters.
masters(Number) ->
    Descriptors = "/proc/" ++ integer_to_list(Number) ++ "/fd",
    {ok, Names} = file:list_dir(Descriptors),
    length([Name || Name <- Names,
                    {ok, Link} <- [file:read_link(filename:join(Descriptors, Name))],
                    lists:member(Link, ["/dev/ptmx", "/dev/pts/ptmx"])]).

%% report Appendix E.23: a read the program waits in ends before the hangup
%% is sent, so `sh` waiting on a line ends either way, by the hangup or
%% with 1 on its read's end, which under load it did 5 times in 300 (the
%% log's *The Hangup's Order*); nothing it writes after arrives either way
read_ends_before_the_hangup_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, <<"echo ready; read line">>],
                                              ?SIZE),
               _ = read_until(Sh, <<"ready\r\n">>, <<>>),
               'Unit' = close_input(Sh),
               Self ! {ended, read_to_end(Sh, <<>>)}
           end, <<"main">>, ern_helpers:quiet()),
    {Output, Status} = ern_waits:wait(ended),
    ?assertEqual(<<>>, Output),
    ?assert(lists:member(Status, [1, 129])).

%% Appendix E.23: after a run's last frame, 'x', the helper keeps its input
%% open until the runtime closes it, so that a frame the runtime sends
%% before it has read the last, a read's request or the hangup, is dropped
%% and ends nothing: the helper lives on after the frame, and the port ends
%% at the close alone. A regression test, written after the fix: the helper ended
%% with its last frame, and a frame written after that ended the port, and
%% the program's process with it, with the host's `epipe` (the log's *The
%% Hangup's Order*); it failed five runs of five on the old helper, which
%% had ended before the signal asked after it
helper_waits_to_be_let_go_test() ->
    process_flag(trap_exit, true),
    Helper = helper(["true"]),
    true = port_command(Helper, <<"i">>),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    true = port_command(Helper, <<"e">>),
    ok = exited(Helper),
    {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
    true = port_command(Helper, <<"n">>),
    ?assertEqual(sent, ern_os:signal(0, HelperNumber)),
    port_close(Helper),
    %% the close's own end of the port, and no other before it
    ?assertEqual(normal, receive {'EXIT', Helper, ExitReason} -> ExitReason end).

%% The helper asked for the program's output until it says the program has
%% exited.
exited(Helper) ->
    true = port_command(Helper, <<"n">>),
    receive
        {Helper, {data, <<"x", _/binary>>}} -> ok;
        {Helper, {data, _}} -> exited(Helper)
    end.

%% report Appendix E.23: a program under a terminal is killed with the
%% processes still in its process group. Its `sleep` ignores the hangup,
%% which the terminal's end would send it, so that the kill alone ends it;
%% it writes to a named pipe the test reads, whose end shows that `sleep`
%% has ended, and is then found by its number
terminal_kill_test() ->
    Fifo = filename:join(ern_helpers:run_dir(), "ern_os_kill_" ++ os:getpid()),
    "" = os:cmd("mkfifo " ++ Fifo),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, exit_status, binary]),
    {os_pid, ReaderNumber} = erlang:port_info(Reader, os_pid),
    Self = self(),
    %% The shell opens the pipe itself before it prints the number, so that
    %% a writer holds the pipe before the kill can come: a `sleep` that opens
    %% it in the background may not have by then, and the reader would wait
    %% on a pipe no writer ever opens.
    Script = <<"trap '' HUP; exec 3> ", (list_to_binary(Fifo))/binary,
               "; sleep 1000 >&3 & echo $!; wait">>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start_terminal(<<"sh">>, [<<"-c">>, Script], ?SIZE),
               Number = read_until(Sh, <<"\r\n">>, <<>>),
               ern_rt:kill(Sh),
               Self ! {sleep, binary_to_integer(string:trim(Number))}
           end, <<"main">>, ern_helpers:quiet()),
    Sleep = ern_waits:wait(sleep),
    Ended = receive
                {Reader, {exit_status, Status}} -> Status
            after 5000 ->
                _ = os:cmd("kill -KILL " ++ integer_to_list(ReaderNumber)),
                running
            end,
    ok = file:delete(Fifo),
    ?assertEqual(0, Ended),
    %% gone, or ended and not yet taken by the process that inherited it
    ?assertMatch("Z" ++ _, string:trim(os:cmd("ps -o stat= -p " ++ integer_to_list(Sleep)))
                           ++ "Z").

%% report Appendix E.23: a program that exits by itself is reaped with the
%% processes still in its process group killed, so that `run` leaves no
%% process behind: the shell leaves a `sleep` in the background, its output
%% on a named pipe the test reads and not on the program's, so that the
%% program's outputs end with the shell, and the pipe's end shows that
%% `sleep` has ended once the run has its exit status. A regression test,
%% written after the code (the log's *The Release Review Before 0.9.0*):
%% the helper reaped the program and left its group running; a member under
%% a terminal that ignores the hangup is terminal_kill_test's at a kill, and
%% group_killed_at_the_exit_test_'s at an exit. The run's own limit
%% stands past the wait's 5 seconds, which bound a failure, so that a
%% `sleep` left running is killed by its number
exited_program_leaves_no_group_test_() ->
    {timeout, 60, fun exited_program_leaves_no_group/0}.

exited_program_leaves_no_group() ->
    Fifo = filename:join(ern_helpers:run_dir(), "ern_os_group_" ++ os:getpid()),
    "" = os:cmd("mkfifo " ++ Fifo),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, exit_status, binary]),
    {os_pid, ReaderNumber} = erlang:port_info(Reader, os_pid),
    Self = self(),
    %% the shell opens the pipe itself before it starts `sleep`, as
    %% terminal_kill_test's does, so that a writer holds it from the start
    Script = <<"exec 3> ", (list_to_binary(Fifo))/binary, "; sleep 300 >&3 2>&3 & echo $!">>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = start(<<"sh">>, [<<"-c">>, Script]),
               {Number, Status} = read_to_end(Sh, <<>>),
               Self ! {sleep, {binary_to_integer(string:trim(Number)), Status}}
           end, <<"main">>, ern_helpers:quiet()),
    {Sleep, 0} = ern_waits:wait(sleep),
    Ended = receive
                {Reader, {exit_status, ReaderStatus}} -> ReaderStatus
            after 5000 ->
                _ = os:cmd("kill -KILL " ++ integer_to_list(Sleep) ++ " "
                           ++ integer_to_list(ReaderNumber)),
                running
            end,
    ok = file:delete(Fifo),
    ?assertEqual(0, Ended).

%% report Appendix E.23: the processes the program started that are still
%% in its process group are killed with it as it exits, whatever holds its
%% outputs. The shell leaves a `sleep` that holds its output, or its
%% terminal, ignoring the hangup the shell's exit sends it, and the shell
%% ends by the termination or by itself. The read answers the exit at once,
%% and the group then holds no process but one ended and not yet taken by
%% the process that inherited it. The helper killed the group once both
%% outputs had ended, so the read waited on `sleep` and answered
%% `Left(Timeout)`.
%%
%% The test's own limit stands past the three reads' 15 seconds, which
%% bound a failure, and the kill after each read ends a `sleep` left
%% running. A process that has left the group, which E.23 does not promise
%% to kill, is not covered
group_killed_at_the_exit_test_() ->
    {timeout, 60, fun group_killed_at_the_exit/0}.

group_killed_at_the_exit() ->
    %% `sleep` is started before the shell says its number, its group's, so
    %% that it holds the output before the shell can end
    Waiting = [<<"-c">>, <<"trap '' HUP; sleep 1000 & echo $$; wait">>],
    Leaving = [<<"-c">>, <<"sleep 1000 & echo $$">>],
    Terminated = {{'Right', {'Exited', 143}}, []},
    ?assertEqual(Terminated,
                 left_at_the_exit(fun() -> start(<<"sh">>, Waiting) end, 'Termination')),
    ?assertEqual(Terminated,
                 left_at_the_exit(fun() -> start_terminal(<<"sh">>, Waiting, ?SIZE) end,
                                  'Termination')),
    ?assertEqual({{'Right', {'Exited', 0}}, []},
                 left_at_the_exit(fun() -> start(<<"sh">>, Leaving) end, none)).

%% The answer of the read that follows the number the shell Start starts
%% says, Signal sent to the shell first where it is one, and the states of
%% the processes still running in its group then.
left_at_the_exit(Start, Signal) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = Start(),
               Group = string:trim(read_until(Sh, <<"\n">>, <<>>)),
               case Signal of
                   none -> ok;
                   _ -> {'Right', 'Unit'} = signal(Sh, Signal)
               end,
               Last = read(Sh, 5000),
               Self ! {left, {Last, running_in(binary_to_list(Group))}},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(left).

%% The states `ps` gives the processes of the process group Group, but
%% those ended and not yet taken by the process that inherited them.
running_in(Group) ->
    [State || Line <- string:split(os:cmd("ps -A -o pgid= -o stat="), "\n", all),
              [ProcessGroup, State] <- [string:lexemes(Line, " ")],
              ProcessGroup =:= Group, hd(State) =/= $Z].

%% report Appendix E.23: `Exited` comes at the program's own exit, whatever
%% a process outside its process group still holds: a job that writes
%% nothing holds the program's outputs, or its terminal, and lives as the
%% exit is read. What the program wrote before the exit comes first, and
%% each read after answers the exit again. The helper waited for both
%% outputs to end, which here they never do
exit_told_with_a_job_behind_test_() ->
    [{atom_to_list(Kind),
      {timeout, 30,
       fun() ->
           ?assertEqual({{<<"last">>, 3}, {'Right', {'Exited', 3}}, sent},
                        with_a_job(Kind, ?SILENT_JOB, <<"printf last; exit 3">>,
                                   fun(Sh, Job) ->
                                       go(Sh),
                                       Read = read_to_end(Sh, <<>>),
                                       {Read, read(Sh, 5000), ern_os:signal(0, Job)}
                                   end))
       end}}
     || Kind <- [pipes, terminal]].

%% report Appendix E.23: a process outside the program's group that writes
%% without end does not hold the exit back, and what the program wrote
%% before it comes among what that process writes. The seconds bound a
%% failure
exit_told_beside_an_endless_writer_test_() ->
    [{atom_to_list(Kind),
      {timeout, 30,
       fun() ->
           ?assertEqual({true, 3},
                        with_a_job(Kind, <<"echo $$; exec yes">>, <<"echo last; exit 3">>,
                                   fun(Sh, _) ->
                                       go(Sh),
                                       Deadline = erlang:monotonic_time(millisecond) + 10000,
                                       read_past(Sh, <<"last">>, <<>>, Deadline)
                                   end))
       end}}
     || Kind <- [pipes, terminal]].

%% Whether Text is among what the program writes, and its exit status, no
%% more kept of what it wrote than may hold a part of Text; `endless` where
%% no exit has come by Deadline.
read_past(Program, Text, Seen, Deadline) ->
    Size = byte_size(Seen),
    Kept = case binary:match(Seen, Text) of
               nomatch -> binary:part(Seen, Size, -min(Size, byte_size(Text)));
               _ -> Text
           end,
    case read(Program, 5000) of
        {'Right', {'Exited', Status}} ->
            {Kept =:= Text, Status};
        {'Right', {'Stdout', Bytes}} ->
            case erlang:monotonic_time(millisecond) < Deadline of
                true -> read_past(Program, Text, <<Kept/binary, Bytes/binary>>, Deadline);
                false -> endless
            end
    end.

%% report Appendix E.23: what the program wrote before its exit and no read
%% had taken comes whole before `Exited`, whether or not a process outside
%% its group holds the outputs: 60 KiB on each of the two under pipes, near
%% all that a pipe holds, and 8,000 bytes under a terminal, more than its
%% reader's buffer of 4 KiB holds. The first read comes once the program has
%% exited and its helper has seen it (go_to_the_exit/1)
unread_output_kept_at_the_exit_test_() ->
    Piped = {binary:copy(<<0>>, 61440), binary:copy(<<0>>, 61440), 3},
    Terminal = {binary:copy(<<0>>, 8000), <<>>, 3},
    [{lists:concat([Kind, ", a job behind: ", Job =/= none]),
      {timeout, 30,
       fun() ->
           ?assertEqual(Whole, with_a_job(Kind, Job, Last, fun(Sh, _) ->
                                                               ok = go_to_the_exit(Sh),
                                                               read_both(Sh, <<>>, <<>>)
                                                           end))
       end}}
     || {Kind, Last, Whole} <- [{pipes, <<(zeros(61440))/binary, "; { ", (zeros(61440))/binary,
                                          "; } >&2; exit 3">>, Piped},
                                {terminal, <<(zeros(8000))/binary, "; exit 3">>, Terminal}],
        Job <- [none, ?SILENT_JOB]].

%% report Appendix E.23: 60 KiB written to a terminal while it is read, more
%% than a terminal holds, come whole before `Exited` with a job behind
read_output_whole_under_a_terminal_test_() ->
    Last = <<(zeros(61440))/binary, "; exit 3">>,
    {timeout, 30,
     fun() ->
         ?assertEqual({binary:copy(<<0>>, 61440), 3},
                      with_a_job(terminal, ?SILENT_JOB, Last,
                                 fun(Sh, _) -> go(Sh), read_to_end(Sh, <<>>) end))
     end}.

%% report Appendix E.23: all that a pipe the program made larger holds at
%% the exit comes, past the 64 KiB of a new one, with a job behind. Where
%% both outputs hold bytes at the exit their pieces come in turn, the
%% standard error's first, since the job's number came of the standard
%% output: 200,000 bytes and 100,000, 65,536 to a piece
larger_pipe_kept_at_the_exit_test_() ->
    {timeout, 60, fun larger_pipe_kept_at_the_exit/0}.

larger_pipe_kept_at_the_exit() ->
    %% 1031 is Linux's F_SETPIPE_SZ, which Python names from 3.10 on
    Last = <<"exec python3 -c 'import fcntl, os\n"
             "for fd, bytes in (1, b\"o\" * 200000), (2, b\"e\" * 100000):\n"
             "    fcntl.fcntl(fd, 1031, 1 << 20)\n"
             "    os.write(fd, bytes)\n"
             "os._exit(3)'">>,
    Of = fun(Stream, Byte, Count) -> {'Right', {Stream, binary:copy(Byte, Count)}} end,
    ?assertEqual([Of('Stderr', <<"e">>, 65536), Of('Stdout', <<"o">>, 65536),
                  Of('Stderr', <<"e">>, 34464), Of('Stdout', <<"o">>, 65536),
                  Of('Stdout', <<"o">>, 65536), Of('Stdout', <<"o">>, 3392),
                  {'Right', {'Exited', 3}}],
                 with_a_job(pipes, ?SILENT_JOB, Last,
                            fun(Sh, _) ->
                                ok = go_to_the_exit(Sh),
                                [read(Sh, 5000) || _ <- lists:seq(1, 7)]
                            end)).

%% report Appendix E.23: a read that timed out before the exit leaves the
%% piece asked for it to the next read, which answers what the program
%% wrote as it ended, or the exit where it wrote nothing, with a job behind
read_timed_out_before_the_exit_test_() ->
    [{lists:concat([Kind, ", ", Status]),
      {timeout, 30,
       fun() ->
           ?assertEqual({{'Left', 'Timeout'}, {Output, Status}},
                        with_a_job(Kind, ?SILENT_JOB, Last,
                                   fun(Sh, _) ->
                                       TimedOut = read(Sh, 1),
                                       ok = go_to_the_exit(Sh),
                                       {TimedOut, read_to_end(Sh, <<>>)}
                                   end))
       end}}
     || Kind <- [pipes, terminal],
        {Last, Output, Status} <- [{<<"printf last; exit 3">>, <<"last">>, 3},
                                   {<<"exit 4">>, <<>>, 4}]].

%% report Appendix E.23: at the exit the runtime closes its end of the
%% output, whether or not a read waits, and hangs a terminal up: a write a
%% job makes after fails. The job ignores the broken pipe and the hangup,
%% and writes once it is told to through a named pipe, after the exit is
%% read, or after the helper has seen it with no read made; it says through
%% a second named pipe how its write went
job_write_after_the_exit_fails_test_() ->
    [{lists:concat([Kind, ", ", Exit]),
      {timeout, 30, fun() -> ?assertEqual("failed\n", job_write_after_the_exit(Kind, Exit)) end}}
     || Kind <- [pipes, terminal], Exit <- [read, unread]].

job_write_after_the_exit(Kind, Exit) ->
    Dir = ern_helpers:tmp("ern_os_job_"),
    [Told, Said] = [filename:join(Dir, Name) || Name <- ["told", "said"]],
    [] = os:cmd("mkfifo " ++ Told ++ " " ++ Said),
    Job = iolist_to_binary(["trap '' PIPE HUP; echo $$; read go < ", Told,
                            "; if echo late; then how=written; else how=failed; fi;"
                            " echo $how > ", Said]),
    with_a_job(Kind, Job, <<"exit 3">>,
               fun(Sh, _) ->
                   case Exit of
                       read -> go(Sh), {<<>>, 3} = read_to_end(Sh, <<>>);
                       unread -> ok = go_to_the_exit(Sh)
                   end,
                   [] = os:cmd("timeout 5 sh -c 'echo go > " ++ Told ++ "'"),
                   os:cmd("timeout 5 cat " ++ Said)
               end).

%% report Appendix E.23: with a job behind, `closeInput` before the exit
%% ends the input under pipes, and the shell goes on to write and exit; under
%% a terminal it is the hangup, and nothing of the shell's comes but its
%% exit, by the hangup or, its read of the line having ended first, with 3
close_input_before_the_exit_with_a_job_behind_test_() ->
    {timeout, 30, fun close_input_before_the_exit_with_a_job_behind/0}.

close_input_before_the_exit_with_a_job_behind() ->
    Closed = fun(Kind) ->
                 with_a_job(Kind, <<"trap '' HUP; echo $$; exec sleep 1000">>,
                            <<"printf last; exit 3">>,
                            fun(Sh, _) -> {close_input(Sh), read_to_end(Sh, <<>>)} end)
             end,
    ?assertEqual({'Unit', {<<"last">>, 3}}, Closed(pipes)),
    ?assert(lists:member(Closed(terminal), [{'Unit', {<<>>, Status}} || Status <- [3, 129]])).

%% report Appendix E.23: once a terminal is hung up the program's exit is
%% told with no read made, so that its helper ends and holds nothing for a
%% read that may not come. It was so before the outputs were closed at the
%% exit
hung_up_program_lets_its_helper_go_test_() ->
    {timeout, 30, fun hung_up_program_lets_its_helper_go/0}.

hung_up_program_lets_its_helper_go() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sleep} = start_terminal(<<"sleep">>, [<<"1000">>], ?SIZE),
               Helper = helper_of(Sleep),
               PortRef = erlang:monitor(port, Helper),
               'Unit' = close_input(Sleep),
               Self ! {closed, receive {'DOWN', PortRef, port, Helper, _} -> closed
                               after 5000 -> open
                               end},
               Self ! {last, read_to_end(Sleep, <<>>)},
               ern_rt:kill(Sleep)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({closed, {<<>>, 129}}, {ern_waits:wait(closed), ern_waits:wait(last)}).

%% report Appendix E.23: between the exit and the read that answers it a
%% write, a signal and a resize answer as to a program that has exited, with
%% a job behind, and what the program wrote before the exit comes after them.
%% A `closeInput` then answers too: under pipes it drops nothing, and under a
%% terminal it drops what no read had taken, as before the exit
requests_between_the_exit_and_its_read_test_() ->
    Closed = {'Left', 'Closed'},
    [{lists:concat([Kind, ", ", Close]),
      {timeout, 30,
       fun() ->
           ?assertEqual({[Closed, Closed, Resized], {Output, 3}},
                        with_a_job(Kind, ?SILENT_JOB, <<"printf last; exit 3">>,
                                   fun(Sh, _) ->
                                       ok = go_to_the_exit(Sh),
                                       Answers = [write(Sh, <<"x">>, 5000),
                                                  signal(Sh, 'Termination'), resize(Sh, ?SIZE)],
                                       [close_input(Sh) || Close =:= closed],
                                       {Answers, read_to_end(Sh, <<>>)}
                                   end))
       end}}
     || {Kind, Close, Resized, Output} <- [{pipes, open, {'Left', 'NotATerminal'}, <<"last">>},
                                           {pipes, closed, {'Left', 'NotATerminal'}, <<"last">>},
                                           {terminal, open, Closed, <<"last">>},
                                           {terminal, closed, Closed, <<>>}]].

%% report Appendix E.23: `run` answers at the program's exit, with the job
%% it leaves behind alive. The run ends the shell's input at once, so the
%% shell waits on a named pipe for the job to have left its group, and the
%% job's number is in a file, by which it is killed however the run went
run_answers_with_a_job_behind_test_() ->
    {timeout, 30, fun run_answers_with_a_job_behind/0}.

run_answers_with_a_job_behind() ->
    Dir = ern_helpers:tmp("ern_os_run_job_"),
    [Up, Number] = [filename:join(Dir, Name) || Name <- ["up", "number"]],
    [] = os:cmd("mkfifo " ++ Up),
    Job = iolist_to_binary(["echo $$ > ", Number, "; echo up > ", Up, "; exec sleep 1000"]),
    Script = iolist_to_binary(["setsid sh -c \"$0\" & read up < ", Up, "; printf last; exit 3"]),
    Self = self(),
    try
        ok = ern_rt:run_main(
               fun() ->
                   Ran = os_run(inheriting(<<"sh">>, [<<"-c">>, Script, Job]), 5000),
                   Self ! {ran, {Ran, ern_os:signal(0, number_in(Number))}}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual({{'Right', {'Finished', 3, <<"last">>, <<>>}}, sent}, ern_waits:wait(ran))
    after
        signaled(number_in(Number), "KILL")
    end.

number_in(File) ->
    {ok, Line} = file:read_file(File),
    binary_to_integer(string:trim(Line)).

%% report Appendix E.23: a program that closed both its outputs and runs on
%% has its exit read as it exits: a read made meanwhile times out
exit_read_after_the_outputs_closed_test() ->
    ?assertEqual({{'Left', 'Timeout'}, {<<>>, 3}},
                 with_a_job(pipes, none, <<"exec > /dev/null 2>&1; read again; exit 3">>,
                            fun(Sh, _) ->
                                go(Sh),
                                TimedOut = read(Sh, 50),
                                go(Sh),
                                {TimedOut, read_to_end(Sh, <<>>)}
                            end)).

%% What Then answers, given a shell under Kind and the number of the job
%% behind it, a process outside the shell's group that holds its outputs:
%% one of a session of its own under pipes, and one of the shell's own jobs
%% under a terminal. Job is the job's script, which first writes its number
%% on a line, so that it has left the group once the number is read, or
%% `none`. The shell reads a line (go/1) and then runs Last. The job and the
%% program are killed however Then goes.
with_a_job(Kind, Job, Last, Then) ->
    Self = self(),
    Behind = case {Kind, Job} of
                 {pipes, none} -> <<"echo $$;">>;
                 {pipes, _} -> <<"setsid sh -c \"$0\" &">>;
                 {terminal, none} -> <<"stty -echo; echo $$;">>;
                 {terminal, _} -> <<"stty -echo; set -m; sh -c \"$0\" &">>
             end,
    Arguments = [<<"-c">>, <<Behind/binary, " read go; ", Last/binary>>]
        ++ [Job || Job =/= none],
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Sh} = case Kind of
                                   pipes -> start(<<"sh">>, Arguments);
                                   terminal -> start_terminal(<<"sh">>, Arguments, ?SIZE)
                               end,
               [Number, _] = binary:split(read_until(Sh, <<"\n">>, <<>>), <<"\n">>),
               try
                   Self ! {with_a_job, Then(Sh, binary_to_integer(string:trim(Number)))}
               after
                   [os:cmd("kill -KILL " ++ binary_to_list(string:trim(Number)))
                    || Job =/= none],
                   ern_rt:kill(Sh)
               end
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(with_a_job).

%% The line a shell of with_a_job/4 waits for.
go(Sh) ->
    {'Right', 'Unit'} = write(Sh, <<"go\n">>, 5000),
    ok.

%% The line given the shell, once the shell has then exited, no read made of
%% its exit, and its helper has done all it does at an exit. The host wakes
%% the helper before the helper can answer that the program has exited, so
%% what it does as it is woken comes before its answer to the second signal.
go_to_the_exit(Sh) ->
    Watcher = ern_waits:number_watched(child_number(helper_number(Sh))),
    ok = go(Sh),
    ended = ern_waits:number_ended(Watcher),
    [{'Left', 'Closed'}, {'Left', 'Closed'}] =
        [signal(Sh, 'Interrupt') || _ <- [seen, woken]],
    ok.

%% A shell command that writes Count zeros at once.
zeros(Count) ->
    <<"dd if=/dev/zero bs=", (integer_to_binary(Count))/binary, " count=1 2> /dev/null">>.

%% What the program wrote to its standard output and to its standard error,
%% and its exit status, read to its end.
read_both(Program, Output, Error) ->
    case read(Program, 5000) of
        {'Right', {'Stdout', Bytes}} -> read_both(Program, <<Output/binary, Bytes/binary>>, Error);
        {'Right', {'Stderr', Bytes}} -> read_both(Program, Output, <<Error/binary, Bytes/binary>>);
        {'Right', {'Exited', Status}} -> {Output, Error, Status}
    end.

%% report Appendix E.23: `kill` stops a program that has left its process
%% group, here for its parent's, the helper's, which the group's kill
%% misses. A regression test, written after the code: without the kill of
%% the program by its own number it lived on, and the helper and the run
%% waited on it; a program under a terminal, which leads its session and
%% cannot leave its group, is terminal_kill_test's.
%%
%% The program holds a named pipe the test reads, whose end shows that it
%% has ended. The run is a process of its own, since a program the kill
%% missed holds it, and the program and the reader are killed by their
%% numbers once the 5 seconds that bound a failure have passed
kill_reaches_a_program_out_of_its_group_test_() ->
    {timeout, 60, fun kill_reaches_a_program_out_of_its_group/0}.

kill_reaches_a_program_out_of_its_group() ->
    Fifo = filename:join(ern_helpers:run_dir(), "ern_os_moved_" ++ os:getpid()),
    "" = os:cmd("mkfifo " ++ Fifo),
    Reader = open_port({spawn_executable, os:find_executable("cat")},
                       [{args, [Fifo]}, exit_status, binary]),
    {os_pid, ReaderNumber} = erlang:port_info(Reader, os_pid),
    Self = self(),
    %% the program opens the pipe before it says its number, so that a
    %% writer holds the pipe before the kill can come
    Script = <<"import os, sys, time\n"
               "os.setpgid(0, os.getpgid(os.getppid()))\n"
               "held = open(sys.argv[1], 'w')\n"
               "print(os.getpid(), flush=True)\n"
               "time.sleep(1000)\n">>,
    {_, RunRef} = spawn_monitor(
                    fun() ->
                        ok = ern_rt:run_main(
                               fun() ->
                                   {'Right', Python} =
                                       start(<<"python3">>,
                                             [<<"-c">>, Script, list_to_binary(Fifo)]),
                                   Number = read_until(Python, <<"\n">>, <<>>),
                                   Self ! {python, binary_to_integer(string:trim(Number))},
                                   ern_rt:kill(Python)
                               end, <<"main">>, ern_helpers:quiet())
                    end),
    Python = ern_waits:wait(python),
    Ended = receive
                {Reader, {exit_status, Status}} -> Status
            after 5000 ->
                _ = os:cmd("kill -KILL " ++ integer_to_list(Python) ++ " "
                           ++ integer_to_list(ReaderNumber)),
                running
            end,
    RunEnded = receive {'DOWN', RunRef, process, _, ExitReason} -> ExitReason end,
    ok = file:delete(Fifo),
    ?assertEqual({0, normal}, {Ended, RunEnded}).

%% report Appendix E.23: a helper killed from outside the run fails, and its
%% program is killed with it, by the kernel's signal at a parent's death:
%% under pipes and under a terminal, the helper killed with the termination
%% signal and with the kill, a read faults with E.23's cause and the program
%% has ended. Written before the code, under which the program ran on,
%% another process's child.
%%
%% The program ignores the hangup, which the end of its terminal sends it,
%% so that the kernel's signal alone ends it. Its end is the kernel's word
%% for it: a pidfd taken before the helper is killed, which turns readable
%% once the program is a zombie or gone (ern_waits:number_watched/1). The
%% test read the end of a named pipe the program held, and then the
%% program's state, which failed under load: the kernel closes a dying
%% process's files before it makes it a zombie, and the state read between
%% the two showed the program in its exit, the kill it had been sent
%% pending
program_ends_with_its_helper_test_() ->
    [{lists:concat([Kind, ", ", Signal]),
      {timeout, 30,
       fun() ->
           ?assertEqual({{fault, <<"the runtime's helper ern_exec failed">>}, ended},
                        ended_with_its_helper(Kind, Signal))
       end}}
     || Kind <- [pipes, terminal], Signal <- ["TERM", "KILL"]].

%% What a read of a program started under Kind answers once its helper has
%% ended by the signal Signal, and whether the program has then ended
%% (watched/1).
ended_with_its_helper(Kind, Signal) ->
    Self = self(),
    Script = [<<"-c">>, ?IGNORING_HANGUP],
    ok = ern_rt:run_main(
           fun() ->
               {{'Right', Sh}, Ready} =
                   case Kind of
                       pipes -> {start(<<"sh">>, Script), <<"ready\n">>};
                       terminal -> {start_terminal(<<"sh">>, Script, ?SIZE), <<"ready\r\n">>}
                   end,
               Ready = read_until(Sh, Ready, <<>>),
               Helper = helper_of(Sh),
               {os_pid, HelperNumber} = erlang:port_info(Helper, os_pid),
               Watcher = ern_waits:number_watched(child_number(HelperNumber)),
               PortRef = erlang:monitor(port, Helper),
               signaled(HelperNumber, Signal),
               receive {'DOWN', PortRef, port, Helper, _} -> ok end,
               ReadReply = alias(),
               Sh ! {'Read', 5000, {ReadReply, self()}},
               Read = answer(ReadReply),
               Self ! {ended, {Read, ern_waits:number_ended(Watcher)}},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(ended).

%% report Appendix E.23, E.17: a `workingDirectory` that is empty answers
%% `Left(NotFound)`, as an empty path does, before the helper is opened,
%% under pipes, under a terminal and to `run`; one that holds U+0000 answers
%% `Left(Invalid(_))`. A regression test: the empty directory reached the
%% helper, whose `chdir` failed, and the start answered
%% `Left(Other(": NotFound"))`, a line that named no directory; a directory
%% the helper cannot enter, whose answer names it, is not covered
empty_working_directory_test() ->
    Self = self(),
    In = fun(Directory) ->
                 {'Command', <<"true">>, [], <<>>, {'Inherited', []}, {'Path', Directory}}
         end,
    Size = {'Size', 24, 80},
    ok = ern_rt:run_main(
           fun() ->
               Self ! {started, [started(In(<<>>)),
                                 ern_rt:call_forever(ern_rt:system_process(os),
                                                     fun(Reply) ->
                                                         {'StartTerminal', In(<<>>), Size, Self,
                                                          Reply}
                                                     end),
                                 (ern_named:function('ern@os', run))(In(<<>>), 5000),
                                 started(In(<<"a", 0>>))]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual([{'Left', 'NotFound'}, {'Left', 'NotFound'}, {'Left', 'NotFound'},
                  {'Left', {'Invalid', <<"the path \"a\\u{0}\" holds U+0000">>}}],
                 ern_waits:wait(started)).

%% report Appendix E.23: a signal sent once the program has exited answers
%% `Left(Closed)`, and one the program handles is the program's to act on,
%% here a shell's trap that says so and exits with its own status. A
%% regression test, written after the code
signal_after_the_exit_and_handled_test() ->
    Self = self(),
    Trap = <<"trap 'echo got; exit 7' TERM; echo ready; sleep 1000 > /dev/null 2>&1 & wait">>,
    ok = ern_rt:run_main(
           fun() ->
               {'Right', True} = start(<<"true">>, []),
               {<<>>, 0} = read_to_end(True, <<>>),
               Self ! {exited, signal(True, 'Termination')},
               ern_rt:kill(True),
               {'Right', Sh} = start(<<"sh">>, [<<"-c">>, Trap]),
               <<"ready\n">> = read_until(Sh, <<"\n">>, <<>>),
               Sent = signal(Sh, 'Termination'),
               Self ! {handled, {Sent, read_to_end(Sh, <<>>)}},
               ern_rt:kill(Sh)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Left', 'Closed'}, ern_waits:wait(exited)),
    ?assertEqual({{'Right', 'Unit'}, {<<"got\n">>, 7}}, ern_waits:wait(handled)).

%% report Appendix E.23: a program's process lives on after the program
%% has exited: each read after the one that answered `Exited` answers it
%% again, a write `Left(Closed)`, a resize `Left(Closed)` too, and
%% `closeInput` `Unit`; a monitor sees its end only at its kill, after
%% which a read, a write, a resize and a signal answer `Left(Closed)`,
%% `closeInput` does nothing, and a read and a write given no time answer
%% `Left(Timeout)`, as they do before the end (E.0 shape rule 8). A
%% regression test: before the rules, the
%% process ended once a read had answered `Exited`, and the resize answered
%% `Right(Unit)`; after the kill each but `closeInput` faulted as
%% `Address.callForever` does on an ended process (§6.6); a give after the
%% exit, and the owner's death then, are not covered
exited_program_lives_on_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', True} = start_terminal(<<"true">>, [], ?SIZE),
               MonitorRef = erlang:monitor(process, ern_rt:process_of(True)),
               {<<>>, 0} = read_to_end(True, <<>>),
               Answers = [read(True, 5000), write(True, <<"x">>, 5000), resize(True, ?SIZE),
                          close_input(True)],
               Self ! {after_the_exit, {Answers, read(True, 5000)}},
               ern_rt:kill(True),
               receive {'DOWN', MonitorRef, process, _, ExitReason} -> Self ! {ended, ExitReason}
               end,
               Self ! {later, [read(True, 5000), write(True, <<"x">>, 5000), resize(True, ?SIZE),
                               signal(True, 'Termination'), close_input(True), read(True, 0),
                               write(True, <<"x">>, 0)]}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({[{'Right', {'Exited', 0}}, {'Left', 'Closed'}, {'Left', 'Closed'}, 'Unit'],
                  {'Right', {'Exited', 0}}},
                 ern_waits:wait(after_the_exit)),
    ?assertEqual({ern, killed}, ern_waits:wait(ended)),
    Closed = {'Left', 'Closed'},
    Timeout = {'Left', 'Timeout'},
    ?assertEqual([Closed, Closed, Closed, Closed, 'Unit', Timeout, Timeout], ern_waits:wait(later)).

%% report Appendix E.23: a read whose caller has ended before it is answered
%% is dropped, and what it would have taken is the next read's: the piece
%% `cat` writes after a reader was killed in its read, and the exit status
%% after a second was. A regression test: before the rule, the read took the
%% piece for its ended caller, and an `Exited` so taken ended the process
read_of_an_ended_caller_dropped_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               killed_in_a_read(Cat),
               {'Right', 'Unit'} = write(Cat, <<"x\n">>, 5000),
               Piece = read(Cat, 5000),
               killed_in_a_read(Cat),
               'Unit' = close_input(Cat),
               Self ! {reads, {Piece, read(Cat, 5000)}},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Right', {'Stdout', <<"x\n">>}}, {'Right', {'Exited', 0}}},
                 ern_waits:wait(reads)).

%% report Appendix E.23: `readForever` is `read` without a time: a read that
%% waits answers the piece the program writes after it began, `cat`'s echo
%% of a write made once the program's process watches the reader, and last
%% the exit status, which each read after it, with a time or without,
%% answers again. Written with the request
read_forever_answers_what_comes_later_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               EntryProcess = self(),
               Reader = ern_rt:spawn(fun() -> EntryProcess ! {piece, read_forever(Cat)} end,
                                     <<"reader">>),
               ok = ern_waits:watching(Cat, ern_rt:process_of(Reader)),
               {'Right', 'Unit'} = write(Cat, <<"x\n">>, 5000),
               Piece = receive {piece, Read} -> Read end,
               'Unit' = close_input(Cat),
               Exited = read_forever(Cat),
               Self ! {reads, [Piece, Exited, read_forever(Cat), read(Cat, 5000)]},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    Exited = {'Right', {'Exited', 0}},
    ?assertEqual([{'Right', {'Stdout', <<"x\n">>}}, Exited, Exited, Exited], ern_waits:wait(reads)).

%% report Appendix E.23: a `readForever` on a program whose process has
%% ended answers `Left(Closed)`, as a `read` does, one that waits as the
%% program is killed and one after, and each reader returns. The kill comes
%% once the program's process watches the reader. A regression test of the
%% rule, before which the first faulted with `callee was killed` and the
%% second with `callee had ended`, as a callForever does (§6.6)
read_forever_on_an_ended_program_closed_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               EntryProcess = self(),
               Reader = ern_rt:spawn_monitored(
                          fun() -> EntryProcess ! {read, read_forever(Cat)} end,
                          fun(Down) -> {reader, Down} end, <<"reader">>),
               ok = ern_waits:watching(Cat, ern_rt:process_of(Reader)),
               ern_rt:kill(Cat),
               Self ! {waiting, answered_before(reader)},
               _ = ern_rt:spawn_monitored(fun() -> EntryProcess ! {read, read_forever(Cat)} end,
                                         fun(Later) -> {later, Later} end, <<"reader">>),
               Self ! {later, answered_before(later)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Left', 'Closed'}, 'Returned'}, ern_waits:wait(waiting)),
    ?assertEqual({{'Left', 'Closed'}, 'Returned'}, ern_waits:wait(later)).

%% What the reader whose end is told by Tag answered as `read`, which it
%% sends before it ends, or `none`, and how it ended.
answered_before(Tag) ->
    receive
        {Tag, {'Down', _, Reason, _}} ->
            {receive {read, Answer} -> Answer after 0 -> none end, Reason}
    end.

%% report Appendix E.23, §6.9: a `readForever` that waits on a program whose
%% owner dies, which kills it, answers `Left(Closed)`, and its reader
%% returns. The owner, a process of its own, starts the program and waits,
%% and ends once the program's process watches the reader. A regression
%% test of the rule, before which it faulted with `callee was killed`, as
%% a callForever does (§6.6)
orphaned_program_closes_a_waiting_read_forever_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Owner = erlang:spawn(fun() ->
                                        EntryProcess ! {started, start(<<"cat">>, [])},
                                        receive done -> ok end
                                    end),
               {'Right', Cat} = receive {started, Started} -> Started end,
               Reader = ern_rt:spawn_monitored(
                          fun() -> EntryProcess ! {read, read_forever(Cat)} end,
                          fun(Down) -> {reader, Down} end, <<"reader">>),
               ok = ern_waits:watching(Cat, ern_rt:process_of(Reader)),
               Owner ! done,
               Self ! {waiting, answered_before(reader)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Left', 'Closed'}, 'Returned'}, ern_waits:wait(waiting)).

%% report §6.5, §7.3, Appendix E.23: a fault in an adapted address's
%% function over a running program ends the program's process, which has no
%% wait of Ernest's, as a kill ends it, with the reason `Fault(cause)`: its
%% monitor is told so with its site, the fault is reported with the trace of
%% where it was met, and a later read answers `Left(Closed)`. Written before
%% the fix, on which it failed (the log's *A Resource Ends at a Fault*): the
%% process's loop did not read the fault, and the program ran on
fault_ends_a_program_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down)\n"
        "fn boom(n : Int) : Os.ProgramMsg = fault(\"boom \" <> Int.toString(n))\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match Os.start(Os.command(\"cat\", [])) {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(program) -> {\n"
        "            monitor(Process.fromAddress(program), Ended);\n"
        "            send(adapted(program, boom), 1);\n"
        "            receive {\n"
        "                Ended(Down(=reason, =site)) ->\n"
        "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
        "            };\n"
        "            Io.println(said(Os.read(program, 1000)))\n"
        "        }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"boom 1\") Os.start\nLeft(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Os.start">>, <<"boom 1">>, false,
                   <<"M.boom:2\nM.main:13\n", _/binary>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report §6.5, Appendix E.23: the process of a program that has exited,
%% which lives on after the exit, ends at a fault in an adapted address's
%% function as at a kill, with the reason `Fault(cause)`: its monitor is
%% told so with its site, the fault is reported, and a later read answers
%% `Left(Closed)` where it answered the exit status. Written after the
%% code, before which the process's loop past its last answer dropped the
%% fault and lived on
fault_ends_an_exited_program_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down)\n"
        "fn boom(n : Int) : Os.ProgramMsg = fault(\"boom \" <> Int.toString(n))\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "fn drained(program : Address(Os.ProgramMsg)) : Unit =\n"
        "    match Os.read(program, 5000) {\n"
        "        Right(Os.Exited(status)) -> Io.println(\"exited \" <> Int.toString(status))\n"
        "      | Right(_) -> drained(program)\n"
        "      | Left(error) -> Io.println(\"Left(\" <> Io.show(error) <> \")\")\n"
        "    }\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match Os.start(Os.command(\"true\", [])) {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(program) -> {\n"
        "            drained(program);\n"
        "            monitor(Process.fromAddress(program), Ended);\n"
        "            send(adapted(program, boom), 1);\n"
        "            receive {\n"
        "                Ended(Down(=reason, =site)) ->\n"
        "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
        "            };\n"
        "            Io.println(said(Os.read(program, 1000)))\n"
        "        }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"exited 0\nFault(\"boom 1\") Os.start\nLeft(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Os.start">>, <<"boom 1">>, false,
                   <<"M.boom:2\nM.main:20\n", _/binary>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report §8.4, §6.5, Appendix E.23: a bad message foreign code sends
%% through the check in front of a running program ends the program's
%% process as a fault in an adapted address's function does, with the
%% reason `Fault("message does not match Os.ProgramMsg: is 1")`: its monitor is
%% told so with its site, the fault is reported with an empty trace, since
%% it was met in no code of the program's, and a later read answers
%% `Left(Closed)`. Written after the code
bad_message_ends_a_program_test() ->
    {ok, Output} = ern_program:run(['M'],
        "foreign fn sent(program : Address(Os.ProgramMsg), message : Foreign.Term) :"
        " Foreign.Term = \"erlang:send/2\"\n"
        "type Msg = Ended(Down)\n"
        "fn said(answer : Either(Io.Error, a)) : String =\n"
        "    match answer {\n"
        "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
        "      | Right(_) -> \"Right\"\n"
        "    }\n"
        "export fn main() : Unit receiving Msg =\n"
        "    match Os.start(Os.command(\"cat\", [])) {\n"
        "        Left(error) -> Io.println(Io.show(error))\n"
        "      | Right(program) -> {\n"
        "            monitor(Process.fromAddress(program), Ended);\n"
        "            let _ = sent(program, Foreign.term(1));\n"
        "            receive {\n"
        "                Ended(Down(=reason, =site)) ->\n"
        "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
        "            };\n"
        "            Io.println(said(Os.read(program, 1000)))\n"
        "        }\n"
        "    }\n", #{faults => ern_helpers:reporter()}),
    ?assertEqual(<<"Fault(\"message does not match Os.ProgramMsg: is 1\") Os.start\n"
                   "Left(Io.Closed)\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"Os.start">>,
                   <<"message does not match Os.ProgramMsg: is 1">>,
                   false, <<>>, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report Appendix E.23, §6.5: a `readForever` that waits on a program a
%% fault ends answers `Left(Closed)`, its reader returns, and only the
%% program's fault is reported. The fault comes once the program's process
%% watches the reader. A regression test of the rule, before which the
%% read faulted with the fault's cause, as a callForever does on a callee
%% a fault ends (§6.6), its report naming the callee's fault
fault_closes_a_waiting_read_forever_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               EntryProcess = self(),
               Reader = ern_rt:spawn_monitored(
                          fun() -> EntryProcess ! {read, read_forever(Cat)} end,
                          fun(Down) -> {reader, Down} end, <<"reader">>),
               ok = ern_waits:watching(Cat, ern_rt:process_of(Reader)),
               ern_rt:send(ern_rt:adapted(Cat, fun(_) -> ern_rt:fault(<<"boom">>) end), 1),
               Self ! {waiting, answered_before(reader)}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual({{'Left', 'Closed'}, 'Returned'}, ern_waits:wait(waiting)),
    ?assertMatch([{'FaultReport', _, <<"Os.start">>, <<"boom">>, false, _, _, 'None', 'None', _}],
                 ern_helpers:reported()).

%% report Appendix E.23: a `readForever` whose caller has ended before it is
%% answered is dropped as a `read` is, and what it would have taken is the
%% next read's: the piece `cat` writes after a reader was killed in its
%% read, and the exit status after a second was. Written with the request,
%% as read_of_an_ended_caller_dropped_test is
read_forever_of_an_ended_caller_dropped_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               killed_in_a_read(Cat, fun read_forever/1),
               {'Right', 'Unit'} = write(Cat, <<"x\n">>, 5000),
               Piece = read_forever(Cat),
               killed_in_a_read(Cat, fun read_forever/1),
               'Unit' = close_input(Cat),
               Self ! {reads, {Piece, read_forever(Cat)}},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Right', {'Stdout', <<"x\n">>}}, {'Right', {'Exited', 0}}},
                 ern_waits:wait(reads)).

%% Report §6.9, Appendix E.23, E.22: a reader of a program that a
%% supervisor's group restarts with a sibling, under `OneForAll`, while it
%% waits in `readForever`, reads every piece the program writes after its
%% restart: the old run's read is dropped before the new run begins, and
%% what it would have taken is the next read's. Each line is written to
%% `cat` once the reader has read the one before. A regression test: before
%% the rule, the old run's read took the first piece for no one
restarted_reader_reads_every_piece_test_() ->
    {timeout, 30, fun restarted_reader_reads_every_piece/0}.

restarted_reader_reads_every_piece() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               EntryProcess = self(),
               Reader = fun() ->
                            EntryProcess ! {run, erlang:self()},
                            reading_on(Cat, EntryProcess)
                        end,
               {_, Fault} = ern_helpers:supervised(Reader),
               Pid = receive {run, First} -> First end,
               ok = ern_waits:watching(Cat, Pid),
               Fault(),
               Pid = receive {run, Again} -> Again end,
               %% the program's process has taken the old run's drop and the
               %% new run's read
               ok = ern_waits:calling(Pid),
               ok = ern_waits:waiting(Cat),
               Self ! {pieces, [written_and_read(Cat, Line)
                                || Line <- [<<"one\n">>, <<"two\n">>, <<"three\n">>]]},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual([<<"one\n">>, <<"two\n">>, <<"three\n">>], ern_waits:wait(pieces)).

%% What the reader read once Line was written to Program.
written_and_read(Program, Line) ->
    {'Right', 'Unit'} = write(Program, Line, 5000),
    ern_waits:wait(read).

%% Report Appendix E.23, §6.9, E.22: a program `Os.run` starts for a child
%% that its group restarts while the run waits in its start, Os's system
%% process held until the child's new run has begun, starts in the new run,
%% as a start's does: it runs on, owned by the child, which holds no address
%% of it, and the child's next restart kills it, its process and the host's
%% program. The child's first restart has ended before the program's
%% process is made, so the program, seen running once it has started, ran
%% on through it.
%%
%% The child's new run sleeps, a wait at which its next restart is taken.
restarted_start_gives_its_program_to_the_new_run_test_() ->
    {timeout, 30, fun restarted_start_gives_its_program_to_the_new_run/0}.

restarted_start_gives_its_program_to_the_new_run() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Os = ern_rt:system_process(os),
               {_, Fault} = ern_helpers:supervised(told_runs(EntryProcess)),
               Pid = receive {run, First} -> First end,
               1 = erlang:trace(Os, true, [procs]),
               true = erlang:suspend_process(Os),
               try
                   Pid ! {go, fun() -> os_run(sleeping(), 600000) end},
                   ok = ern_waits:until(Pid, fun() -> is_calling(Pid, Os) end),
                   Fault(),
                   Pid = receive {run, Again} -> Again end,
                   Pid ! {go, fun() -> ern_rt:sleep(600000) end}
               after
                   erlang:resume_process(Os)
               end,
               Program = receive {trace, Os, spawn, Spawned, _} -> Spawned end,
               erlang:trace(Os, false, [procs]),
               ern_waits:flushed(Os),
               MonitorRef = erlang:monitor(process, Program),
               ok = ern_waits:until(Program, fun(Status) ->
                                                 Status =:= waiting andalso is_started(Program)
                                             end),
               Watcher = ern_waits:number_watched(child_number(helper_number(Program))),
               Fault(),
               Pid = receive {run, Last} -> Last end,
               Pid ! {go, fun ern_waits:forever/0},
               Self ! {ended, {program_ended(MonitorRef), ern_waits:number_ended(Watcher)}}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    ?assertEqual({ended, ended}, ern_waits:wait(ended)).

%% Whether the helper of Program has started its program: the helper's port
%% stands and the helper has started a process of the operating system's.
%% Until then a match in helper_number/1 or child_number/1 fails.
is_started(Program) ->
    try child_number(helper_number(Program)) of
        _ -> true
    catch
        error:{badmatch, _} -> false
    end.

%% Report Appendix E.23: a run that answers leaves no process behind: each
%% process `Process.live` lists once `Os.run` has answered that it did not
%% list before, the program's alone, since the run keeps none of its own
%% (E.21), ends.
run_leaves_no_process_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Before = ern_rt:processes(),
               Ran = os_run(inheriting(<<"true">>, []), 5000),
               Left = ern_rt:processes() -- Before,
               Self ! {left, {Ran, living_on(Left)}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({{'Right', {'Finished', 0, <<>>, <<>>}}, 0}, ern_waits:wait(left)).

%% Report §12.5, Appendix E.23, E.1: a run that the host's full table of
%% processes leaves no room to serve answers
%% `Left(AtLimit("error:system_limit"))`, as a start does, and its caller
%% lives on. It runs in a host of its own, whose table of 1024 processes
%% the program fills before it runs `true`, which Os's system process cannot
%% make the program's process for. A regression test: a process the run once
%% spawned in its caller faulted it at the full table
run_at_a_full_table_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual({'Left', {'AtLimit', <<"error:system_limit">>}},
                      ern_helpers:in_a_small_host(?MODULE, run_at_a_full_table, []))
     end}.

%% The program of run_at_a_full_table_test_, run in its host: what
%% `Os.run` answered at the full table, which its caller tells once it has
%% emptied the table again.
-spec run_at_a_full_table() -> term().
run_at_a_full_table() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Filled = ern_helpers:filled_table(),
               Ran = os_run(inheriting(<<"true">>, []), 5000),
               [exit(Pid, kill) || Pid <- Filled],
               ok = ern_waits:ended(Filled),
               Self ! {ran, Ran}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(ran).

%% Report Appendix E.23, E.1: a program that the host's limit of processes
%% leaves no room for is not started, and the start answers
%% `Left(AtLimit(text))` with the host's words, under pipes and under a
%% terminal. The host's limit is the test's, a library the helper loads
%% before the system's, whose `fork` finds no room. A regression test: the
%% answer was `Left(Other(text))` in the same words. It does not cover the
%% helper's own start at the limit, which the host refuses in the same word
start_at_the_limit_of_processes_test_() ->
    unsanitized(fun start_at_the_limit_of_processes/0).

start_at_the_limit_of_processes() ->
    Source = "#include <errno.h>\n#include <unistd.h>\n"
             "pid_t fork(void)\n{\n    errno = EAGAIN;\n    return -1;\n}\n",
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Starts = over_the_hosts(node_dir("ern_os_no_fork_"), Source,
                                       fun() ->
                                           [start(<<"true">>, []),
                                            start_terminal(<<"true">>, [], {'Size', 24, 80})]
                                       end),
               Self ! {starts, Starts}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(lists:duplicate(2, {'Left', {'AtLimit',
                                              <<"resource temporarily unavailable">>}}),
                 ern_waits:wait(starts)).

%% Report Appendix E.23, §6.9: a program `Os.run` runs is killed when its
%% caller is killed while the run waits in its read: the program's process
%% ends, and so does the host's program. Not a regression test: the caller
%% owned the program before the rule, and its death killed the program as
%% the death of the process that owns it now does
killed_caller_kills_its_run_test_() ->
    {timeout, 30, fun killed_caller_kills_its_run/0}.

killed_caller_kills_its_run() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Running = fun() -> os_run(sleeping(), 600000) end,
               Caller = ern_rt:process_of(ern_rt:spawn(Running, <<"caller">>)),
               Program = read_by(Caller),
               Watcher = ern_waits:number_watched(child_number(helper_number(Program))),
               MonitorRef = erlang:monitor(process, Program),
               ern_rt:kill(Caller),
               Self ! {ended, {program_ended(MonitorRef), ern_waits:number_ended(Watcher)}}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({ended, ended}, ern_waits:wait(ended)).

%% Report Appendix E.23, E.21: while its caller waits in `Os.run`'s read,
%% the one process `Process.live` lists that it did not list before the
%% caller was spawned, beside the caller, is the program's, and the caller
%% owns it: `owned` of the caller lists the program's process. A
%% regression test: the run kept a process of the library's own, which
%% `live` listed and which owned the program
run_keeps_no_process_of_its_own_test_() ->
    {timeout, 30, fun run_keeps_no_process_of_its_own/0}.

run_keeps_no_process_of_its_own() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Before = ern_rt:processes(),
               Running = fun() -> os_run(sleeping(), 600000) end,
               Caller = ern_rt:process_of(ern_rt:spawn(Running, <<"caller">>)),
               Program = read_by(Caller),
               Listed = ern_rt:processes() -- [Caller | Before],
               Self ! {listed, {{Listed, process_owned(Caller)}, {[Program], [Program]}}},
               ern_rt:kill(Caller)
           end, <<"main">>, ern_helpers:quiet()),
    {Answered, Expected} = ern_waits:wait(listed),
    ?assertEqual(Expected, Answered).

%% Report Appendix E.23, §6.9, E.21, E.22: a child that its group restarts
%% with a sibling, under `OneForAll`, while it waits in `Os.run`'s read
%% leaves no program running, and while the run waits the one process
%% `Process.live` lists that it did not list before the run is the
%% program's: the run keeps no process of its own, the child owns the
%% program, and the restart kills the program's process and the host's
%% program, a long `sleep` run through `sh`. A regression test: before the
%% rule, the program ran on, owned by the restarted child, whose new run
%% held no address of it
restarted_run_keeps_no_process_of_its_own_test_() ->
    {timeout, 30, fun restarted_run_keeps_no_process_of_its_own/0}.

restarted_run_keeps_no_process_of_its_own() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               {_, Fault} = ern_helpers:supervised(told_runs(EntryProcess)),
               Pid = receive {run, First} -> First end,
               Before = ern_rt:processes(),
               Pid ! {go, fun() -> os_run(sleeping(), 600000) end},
               Program = read_by(Pid),
               Listed = ern_rt:processes() -- Before,
               Watcher = ern_waits:number_watched(child_number(helper_number(Program))),
               MonitorRef = erlang:monitor(process, Program),
               Fault(),
               Pid = receive {run, Again} -> Again end,
               Pid ! {go, fun ern_waits:forever/0},
               Self ! {ended, {{Listed, program_ended(MonitorRef), ern_waits:number_ended(Watcher)},
                               {[Program], ended, ended}}}
           end, <<"main">>, ern_helpers:quiet(#{faults => ern_helpers:reporter()})),
    {Answered, Expected} = ern_waits:wait(ended),
    ?assertEqual(Expected, Answered).

%% Report Appendix E.23: `Os.run` itself, as a program calls it, found in
%% the library the run has loaded, so that its caller seen waiting waits in
%% its call (ern_named:loaded/2).
os_run(Command, Ms) ->
    (ern_named:loaded('ern@os', run))(Command, Ms).

%% A program that runs until it is killed: `sleep` run through `sh`.
sleeping() ->
    inheriting(<<"sh">>, [<<"-c">>, <<"sleep 1000">>]).

%% A child's function that tells EntryProcess of each run it begins and runs
%% what EntryProcess gives that run.
told_runs(EntryProcess) ->
    fun() ->
        EntryProcess ! {run, erlang:self()},
        receive {go, Go} -> Go() end
    end.

%% Report Appendix E.21, E.23: the process of the program Pid reads, once
%% Pid waits in a read of it, a call with a time whose callee is a running
%% program's process, `Os.start` its site.
read_by(Pid) ->
    ok = ern_waits:until(Pid, fun(Status) -> Status =:= waiting andalso reads_a_program(Pid) end),
    read_callee(Pid).

%% Report §6.6: whether Pid's mark is of a call with a time whose callee is
%% a running program's process, as read_callee/1 reads it but for the
%% status, which the wait reads.
reads_a_program(Pid) ->
    case erlang:process_info(Pid, {dictionary, '$ern_call'}) of
        {_, {call, Callee, _, _, true}} ->
            case ern_rt:status(Callee) of
                {'Some', {'Status', <<"Os.start">>, _, _, _}} -> true;
                _ -> false
            end;
        _ ->
            false
    end.

read_callee(Pid) ->
    case ern_rt:status(Pid) of
        {'Some', {'Status', _, _, {'Calling', {'Some', Callee}, true, _}, _}} ->
            case ern_rt:status(Callee) of
                {'Some', {'Status', <<"Os.start">>, _, _, _}} -> Callee;
                _ -> none
            end;
        _ ->
            none
    end.

%% Report §6.6: whether Pid waits in a call of Callee, as its mark names the
%% callee.
is_calling(Pid, Callee) ->
    case erlang:process_info(Pid, {dictionary, '$ern_call'}) of
        {_, {call, Callee, _, _, _}} -> true;
        _ -> false
    end.

%% `ended` once the process MonitorRef watches has ended, or `running`
%% where it has not within the 5 seconds that bound a failure.
program_ended(MonitorRef) ->
    receive {'DOWN', MonitorRef, process, _, _} -> ended
    after 5000 -> running
    end.

%% How many of Pids live on, each watched until it ends; 5 seconds from the
%% first wait bound a failure.
living_on(Pids) ->
    Deadline = erlang:monotonic_time(millisecond) + 5000,
    length([Pid || Pid <- Pids, not is_ended(Pid, Deadline)]).

is_ended(Pid, Deadline) ->
    MonitorRef = erlang:monitor(process, Pid),
    receive
        {'DOWN', MonitorRef, process, Pid, _} -> true
    after max(0, Deadline - erlang:monotonic_time(millisecond)) ->
        erlang:demonitor(MonitorRef, [flush]),
        false
    end.

%% Appendix E.21: `Process.owned` lists a running program where the process
%% owns it, once, and not where the process only waits in a read of it,
%% which the program's process watches it for too; after a give, while the
%% program runs and once it has exited, the new owner has it listed and the
%% old one, waiting in a read of it where it runs, does not. A regression
%% test: before each resource's row named its owner, every program that
%% watched a process was listed as its, once for each monitor; the give
%% after the exit, where no read waits, was listed so before too
owned_lists_what_a_process_owns_test_() ->
    [{timeout, 30, fun() -> {Owned, Expected} = owned_while_reading(Case),
                            ?assertEqual(Expected, Owned)
                   end}
     || Case <- [read_of_another, read_of_its_own, given, given_once_exited]].

%% What `Process.owned` answered, and what it is to answer, of the process
%% Case has read a program: one the entry process owns, its own, or one it
%% gave to a keeper, of which the keeper's answer too.
owned_while_reading(Case) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Started = case Case of
                             read_of_another -> {'Right', Cat} = start(<<"cat">>, []), Cat;
                             _ -> none
                         end,
               Reader = ern_rt:spawn(fun() -> reading_in(Case, Started, EntryProcess) end,
                                     <<"reader">>),
               {Program, Keeper} = receive {reads, P, K} -> {P, K} end,
               Case =:= given_once_exited orelse read_taken(Reader, Program),
               Self ! {owned, owned_answers(Case, ern_rt:process_of(Reader), Program, Keeper)},
               ern_rt:kill(Reader),
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(owned).

%% True once the program's process has taken the reader's read, the reader
%% in its call and the program's process waiting.
read_taken(Reader, Program) ->
    ok = ern_waits:calling(ern_rt:process_of(Reader)),
    ok = ern_waits:waiting(Program),
    true.

%% The reader's read, of Started or of what it starts itself, the program
%% it reads and its keeper, `none` but for a program given, told the entry
%% process first. The program given once it has exited is read to its exit,
%% given, and read once more, which its process answers after the give,
%% and the entry process told after it.
reading_in(read_of_another, Cat, EntryProcess) ->
    EntryProcess ! {reads, Cat, none},
    read_forever(Cat);
reading_in(read_of_its_own, none, EntryProcess) ->
    {'Right', Cat} = start(<<"cat">>, []),
    EntryProcess ! {reads, Cat, none},
    read_forever(Cat);
reading_in(given, none, EntryProcess) ->
    {'Right', Cat} = start(<<"cat">>, []),
    Keeper = keeper(),
    'Unit' = give(Cat, Keeper),
    EntryProcess ! {reads, Cat, Keeper},
    read_forever(Cat);
reading_in(given_once_exited, none, EntryProcess) ->
    {'Right', True} = start(<<"true">>, []),
    {'Right', {'Exited', 0}} = read_forever(True),
    Keeper = keeper(),
    'Unit' = give(True, Keeper),
    {'Right', {'Exited', 0}} = read_forever(True),
    EntryProcess ! {reads, True, Keeper},
    receive _ -> 'Unit' end.

%% A process of the run's that waits until it is sent anything.
keeper() ->
    ern_rt:process_of(ern_rt:spawn(fun() -> receive _ -> 'Unit' end end, <<"keeper">>)).

%% Report Appendix E.23: `Os.give` itself.
give(Program, Owner) ->
    (ern_named:function('ern@os', give))(Program, Owner).

%% What `Process.owned` answered of the reader, and of the keeper for a
%% program given, beside what it is to answer.
owned_answers(Given, Reader, Program, Keeper) when Given =:= given;
                                                   Given =:= given_once_exited ->
    {{process_owned(Reader), process_owned(Keeper)}, {[], [Program]}};
owned_answers(read_of_its_own, Reader, Program, none) ->
    {process_owned(Reader), [Program]};
owned_answers(read_of_another, Reader, _, none) ->
    {process_owned(Reader), []}.

%% Appendix E.21: `Process.owned` itself.
process_owned(Pid) ->
    (ern_named:function('ern@process', owned))(Pid).

%% Each piece of standard output `readForever` reads of Program told to
%% Tell, until another answer.
reading_on(Program, Tell) ->
    case read_forever(Program) of
        {'Right', {'Stdout', Bytes}} -> Tell ! {read, Bytes}, reading_on(Program, Tell);
        _ -> 'Unit'
    end.

%% report Appendix E.23: a piece that comes for a read whose caller has
%% ended, before the program's process has the caller's `DOWN`, is kept for
%% the next read, the host asked whether the caller lives before the piece
%% is answered. The window is made here: the program's process is held still
%% while the test gives it the frame the helper would send, `o` and the
%% bytes, and the reader is killed once the frame stands in the process's
%% mailbox, so that the `DOWN`, which the kill causes, comes behind it
%% whatever the senders. A regression test: before the rule, the piece went
%% to the ended reader and the next read timed out; a caller that ends with
%% its answer in its mailbox is every call's, and not covered
piece_ahead_of_the_down_kept_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Cat} = start(<<"cat">>, []),
               Helper = helper_of(Cat),
               Reader = ern_rt:spawn_monitored(fun() -> read(Cat, 60000) end,
                                               fun(Down) -> {reader, Down} end, <<"reader">>),
               ok = ern_waits:watching(Cat, ern_rt:process_of(Reader)),
               erlang:suspend_process(Cat),
               Frame = {Helper, {data, <<"ox\n">>}},
               Cat ! Frame,
               {messages, Messages} = erlang:process_info(Cat, messages),
               true = lists:member(Frame, Messages),
               ern_rt:kill(Reader),
               receive {reader, _} -> ok end,
               erlang:resume_process(Cat),
               Self ! {read, read(Cat, 1000)},
               ern_rt:kill(Cat)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({'Right', {'Stdout', <<"x\n">>}}, ern_waits:wait(read)).

%% report Appendix E.21, E.23: a running program's process is not held at
%% its helper's port when the port takes no more: while the program's
%% writer, which gives the helper every frame, waits for the port, the
%% process reads `Receiving`, and once the port takes again it waits as it
%% did before. A regression test, written after the code: the process wrote
%% to the port itself, and read `Suspended`, the host holding it there.
%%
%% The helper is stopped by its signal once it has answered the start's
%% input and before anything else is written, so that it reads nothing of
%% its port, which a write and reads then fill past its limit
%% (port_filled/2). The process is read once it has taken them.
%% Continued, the helper gives the program the write, which it takes to its
%% end. It does not cover a port of the node's own other than a program's
%% helper's.
held_at_its_port_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, <<"exec cat >/dev/null">>]),
               ok = start_input_answered(Program),
               Number = integer_to_list(helper_number(Program)),
               Bytes = binary:copy(<<"x">>, 1 bsl 20),
               %% the program's process and the writers wait, which this
               %% one counts as timed so that it is no deadlock (§8.6)
               ern_rt:timed(),
               ok = ern_waits:waiting(Program),
               Before = activity_of(Program),
               ok = ern_waits:number_stopped(Number),
               Held = try
                          port_filled(Program, Bytes),
                          activity_of(Program)
                      after
                          os:cmd("kill -CONT " ++ Number)
                      end,
               receive {written, _} -> ok end,
               ok = ern_waits:waiting(Program),
               After = activity_of(Program),
               ern_rt:untimed(),
               Self ! {activities, [Before, Held, After]},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(['Receiving', 'Receiving', 'Receiving'], ern_waits:wait(activities)).

%% The port of Program's helper filled past the host's limit while the
%% helper, stopped once it had answered the start's input
%% (start_input_answered/1), reads nothing, so that the program's writer
%% waits at it: a write of Bytes gives the port its first piece, which
%% fills the pipe to the helper (write_waiting/2), and reads without a
%% time, of this process's, give it a request for output each, five bytes,
%% 2,000 of them past the 8 KiB the host's port queues before it takes no
%% more. Returned once the host holds the writer and the program's process
%% has taken every request, its mailbox empty and the process waiting.
port_filled(Program, Bytes) ->
    write_waiting(Program, Bytes),
    lists:foreach(fun(_) -> Program ! {'ReadForever', {alias(), self()}} end,
                  lists:seq(1, 2000)),
    ok = ern_waits:until(writer_of(Program), fun(Status) -> Status =:= suspended end),
    ok = ern_waits:until(Program, fun(Status) -> Status =:= waiting andalso is_taken(Program) end).

%% A write of Bytes to Program, given a time it does not run out, from a
%% writer of its own, whose end comes to this process as `{written, Down}`;
%% returned once the writer waits for the answer and the program's process
%% has taken the write.
write_waiting(Program, Bytes) ->
    Caller = ern_rt:spawn_monitored(fun() -> write(Program, Bytes, 600000) end,
                                    fun(Down) -> {written, Down} end, <<"M.writer:1">>),
    ok = ern_waits:calling(ern_rt:process_of(Caller)),
    ok = ern_waits:until(Program, fun(Status) -> Status =:= waiting andalso is_taken(Program) end).

%% Whether Pid has taken every message in its mailbox.
is_taken(Pid) ->
    erlang:process_info(Pid, message_queue_len) =:= {message_queue_len, 0}.

%% report §6.9, §8.6, Appendix E.23: a program's process ends at once while
%% its helper takes nothing and its writer waits for it, by a kill, by its
%% owner's end and by the program's end, its `DOWN` coming while the helper
%% is still stopped, as held_at_its_port_test holds it; continued, the
%% helper and its program are gone. A regression test, written after the
%% code. The process wrote to the port itself before, and the host held it
%% there: its owner's end, which comes to it as a message, waited on the
%% helper, while a kill and the program's end, signals it did not trap,
%% ended it; a process that traps exits and writes to the port itself
%% takes those as messages too. It does not cover the end of a process
%% linked to the program's
killed_held_at_its_port_test_() ->
    [{atom_to_list(End), fun() -> ?assertEqual({ended, ended, ended}, held_and_ended(End)) end}
     || End <- [kill, owner, program_end]].

%% A program held as held_at_its_port_test holds it, ended the way End
%% names; then whether its process ended while the helper was stopped, and
%% whether the helper and its program are gone once it is continued.
held_and_ended(End) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               {Program, Owner} = owned(End, EntryProcess, <<"sh">>,
                                        [<<"-c">>, <<"exec cat >/dev/null">>]),
               ok = start_input_answered(Program),
               Helper = helper_number(Program),
               Cat = child_number(Helper),
               ern_rt:timed(),
               ok = ern_waits:waiting(Program),
               signaled(Helper, "STOP"),
               port_filled(Program, binary:copy(<<"x">>, 1 bsl 20)),
               MonitorRef = erlang:monitor(process, Program),
               case End of
                   kill -> ern_rt:kill(Program);
                   owner -> Owner ! go;
                   program_end -> ok
               end,
               Self ! {held, {Program, Helper, Cat}},
               case End of
                   program_end -> ok;
                   _ -> receive {'DOWN', MonitorRef, process, Program, _} -> ok end
               end
           end, <<"main">>, ern_helpers:quiet()),
    {Program, Helper, Cat} = ern_waits:wait(held),
    MonitorRef = erlang:monitor(process, Program),
    receive {'DOWN', MonitorRef, process, Program, _} -> ok end,
    signaled(Helper, "CONT"),
    {ended, ern_waits:number_ended(integer_to_list(Helper)), ern_waits:number_ended(Cat)}.

%% A program of Name and Arguments started, with its owner: EntryProcess,
%% or for End `owner` a process of its own, which ends when sent `go`.
owned(owner, EntryProcess, Name, Arguments) ->
    Owner = erlang:spawn(fun() ->
                             {'Right', Program} = start(Name, Arguments),
                             EntryProcess ! {started, Program},
                             receive go -> ok end
                         end),
    receive {started, Program} -> {Program, Owner} end;
owned(_, EntryProcess, Name, Arguments) ->
    {'Right', Program} = start(Name, Arguments),
    {Program, EntryProcess}.

%% report Appendix E.23: a read's and a write's milliseconds hold while the
%% helper takes nothing and the program's writer waits for it: a read given
%% a time, and a write given one that waits behind another, each answer
%% `Left(Timeout)` once the time has passed. The bound is derived from the
%% time given: an answer cannot come before it, and what comes after it is
%% the host's timer reaching the program's process and the answer's
%% message, which wait on nothing, so each comes before the time has passed
%% again; an answer the write held back would wait for the helper, which is
%% stopped until both have come. A regression test, written after the code:
%% the process wrote to the port itself, the host held it there, and it
%% took neither time. It does not cover a signal or a resize, which wait
%% for the helper's answer however long
times_held_while_a_write_waits_test() ->
    Ms = 300,
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, <<"exec cat >/dev/null">>]),
               ok = start_input_answered(Program),
               Helper = helper_number(Program),
               Bytes = binary:copy(<<"x">>, 1 bsl 20),
               ern_rt:timed(),
               ok = ern_waits:waiting(Program),
               signaled(Helper, "STOP"),
               %% the port filled, which takes no more
               port_filled(Program, Bytes),
               EntryProcess = self(),
               Asked = [erlang:spawn(fun() ->
                                         Began = erlang:monotonic_time(millisecond),
                                         Answer = Ask(),
                                         EntryProcess ! {timed, Answer,
                                                         erlang:monotonic_time(millisecond) - Began}
                                     end)
                        || Ask <- [fun() -> write(Program, Bytes, Ms) end,
                                   fun() -> read(Program, Ms) end]],
               Answers = [receive {timed, Answer, Took} -> {Answer, Took} end || _ <- Asked],
               signaled(Helper, "CONT"),
               ern_rt:untimed(),
               Self ! {answers, Answers},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    Answers = ern_waits:wait(answers),
    ?assertEqual([{'Left', 'Timeout'}, {'Left', 'Timeout'}], [Answer || {Answer, _} <- Answers]),
    ?assertEqual([], [Took || {_, Took} <- Answers, Took < Ms orelse Took >= 2 * Ms]).

%% report Appendix E.21, E.23: a running program's memory counts its
%% writer's, which holds what it gave the helper until it is next
%% collected, where the program's own process has let the bytes go. The
%% helper is stopped by its signal once it has answered the start's input
%% and before anything else is written, so that a write of one piece,
%% which the writer gives it, waits. The program's process is collected
%% before it is read, so that it holds nothing it has dropped, and the
%% writer is read once it has given the piece.
program_memory_counts_its_writer_test() ->
    Size = 1 bsl 16,
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Program} = start(<<"sh">>, [<<"-c">>, <<"exec cat >/dev/null">>]),
               ok = start_input_answered(Program),
               Number = integer_to_list(helper_number(Program)),
               %% the program's process and the writers wait, which this
               %% one counts as timed so that it is no deadlock (§8.6)
               ern_rt:timed(),
               ok = ern_waits:waiting(Program),
               ok = ern_waits:number_stopped(Number),
               Counted = try
                             write_waiting(Program, binary:copy(<<0>>, Size)),
                             Writer = writer_of(Program),
                             ok = ern_waits:until(Writer, fun(Status) ->
                                                              Status =:= waiting
                                                                  andalso is_taken(Writer)
                                                          end),
                             erlang:garbage_collect(Program),
                             {binary, Own} = erlang:process_info(Program, binary),
                             {'Some', {'Status', _, _, _, Memory}} = ern_rt:status(Program),
                             {Own, Memory >= Size}
                         after
                             os:cmd("kill -CONT " ++ Number)
                         end,
               receive {written, _} -> ok end,
               ern_rt:untimed(),
               Self ! {counted, Counted},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual({[], true}, ern_waits:wait(counted)).

%% report Appendix E.23: a running program's writer ends with the program's
%% process, and as the program ends where the process lives on, so that no
%% process of the program's is left past its end but the process that lives
%% on: by its kill, its owner's end, its exit read, the end of its input
%% under a terminal, after which its exit is read, and its helper's
%% failure. The processes made since the program started are counted once
%% the writer has ended. A regression test, written with the code: the
%% code before had no writer, and the test fails there for want of one
writer_ends_with_the_program_test_() ->
    [{atom_to_list(End), fun() -> ?assertEqual([], left_after(End)) end}
     || End <- [kill, owner, exit_read, close_input, helper_failed]].

%% The processes made since the program started that are alive once the
%% program has ended the way End names and its writer has ended, but the
%% program's process.
left_after(End) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               EntryProcess = self(),
               Before = erlang:processes(),
               {Program, Owner} = case End of
                                      exit_read -> owned(End, EntryProcess, <<"true">>, []);
                                      close_input ->
                                          {'Right', Cat} = start_terminal(<<"cat">>, [], ?SIZE),
                                          {Cat, EntryProcess};
                                      _ -> owned(End, EntryProcess, <<"sleep">>, [<<"1000">>])
                                  end,
               Writer = writer_of(Program),
               WriterRef = erlang:monitor(process, Writer),
               ended_so(End, Program, Owner),
               receive {'DOWN', WriterRef, process, Writer, _} -> ok end,
               Self ! {left, [Pid || Pid <- erlang:processes() -- Before, Pid =/= Program,
                                     erlang:is_process_alive(Pid)]},
               ern_rt:kill(Program)
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(left).

%% Program ended the way End names, its owner Owner: its process's end
%% waited for where it ends, and where it lives on, the answer that comes
%% after the end.
ended_so(End, Program, Owner) when End =:= kill; End =:= owner ->
    MonitorRef = erlang:monitor(process, Program),
    case End of
        kill -> ern_rt:kill(Program);
        owner -> Owner ! go
    end,
    receive {'DOWN', MonitorRef, process, Program, _} -> ok end;
ended_so(exit_read, Program, _) ->
    {<<>>, 0} = read_to_end(Program, <<>>);
ended_so(close_input, Program, _) ->
    'Unit' = close_input(Program),
    {_, _} = read_to_end(Program, <<>>);
ended_so(helper_failed, Program, _) ->
    signaled(helper_number(Program), "KILL"),
    ReadReply = alias(),
    Program ! {'Read', 5000, {ReadReply, self()}},
    {fault, _} = answer(ReadReply).

%% The writer of a running program, the one process linked to the
%% program's process that is not Os's.
writer_of(Program) ->
    {links, Links} = erlang:process_info(Program, links),
    Os = ern_rt:system_process(os),
    [Writer] = [Pid || Pid <- Links, is_pid(Pid), Pid =/= Os],
    Writer.

%% What Process.status says Pid, a live process the runtime started, does.
activity_of(Pid) ->
    {'Some', {'Status', _, _, Activity, _}} = ern_rt:status(Pid),
    Activity.

%% A reader of Program killed while its read waits, once the program's
%% process watches it, and returned from once that process no longer
%% does, so that its `DOWN` comes before what the caller sends after.
killed_in_a_read(Program) ->
    killed_in_a_read(Program, fun(Read) -> read(Read, 60000) end).

%% The same, the reader's read made by Read.
killed_in_a_read(Program, Read) ->
    Reader = ern_rt:spawn_monitored(fun() -> Read(Program) end,
                                    fun(Down) -> {reader, Down} end, <<"reader">>),
    Pid = ern_rt:process_of(Reader),
    ok = ern_waits:watching(Program, Pid),
    ern_rt:kill(Reader),
    receive {reader, _} -> ok end,
    ok = ern_waits:unwatched(Program, Pid).

%% report Appendix E.23: a terminal the host cannot open is the helper's
%% to say, with a 't' frame and the host's reason, where 'f' would say the
%% program did not start: here for want of a file descriptor for the
%% terminal itself; the run's last frame, after which the helper waits to
%% be let go. Under `make sanitize` the leak checker is off for this run
%% alone, as helper_gives_the_hosts_reason_test says
helper_says_the_terminal_could_not_be_opened_test() ->
    Helper = under_file_limit(5, ["terminal", "24", "80"]),
    true = port_command(Helper, command(["true"])),
    ?assertEqual(<<"temfile">>,
                 receive {Helper, {data, Frame}} -> Frame after 5000 -> none end),
    port_close(Helper).

%% Appendix E.23: a program's exit is reported as it happens. A regression
%% test: the helper asked for the exit as the program's outputs ended and,
%% the program not yet gone, slept 50 ms before asking again, so `cat`,
%% which ends a moment after its outputs close, was reported 50 ms late
%% (the log's *MVP 2.99d's First Measurements*). The fastest of five is held
%% under 25 ms, which a timer of 50 cannot give; what a loaded host adds to
%% one wake is not covered
exit_reported_as_it_happens_test() ->
    ?assert(lists:min([exit_reported_after_input_ends() || _ <- lists:seq(1, 5)]) < 25).

%% The milliseconds from the end of `cat`'s input to its exit's frame.
exit_reported_after_input_ends() ->
    Helper = helper(["cat"]),
    receive {Helper, {data, <<"s">>}} -> ok after 5000 -> erlang:error(no_start) end,
    %% a request for output, so that the helper sees the outputs end
    true = port_command(Helper, <<"n">>),
    Start = erlang:monotonic_time(millisecond),
    true = port_command(Helper, <<"e">>),
    receive {Helper, {data, <<"x", _:32>>}} -> ok after 5000 -> erlang:error(no_exit) end,
    Elapsed = erlang:monotonic_time(millisecond) - Start,
    port_close(Helper),
    Elapsed.

%% The helper run on a command, as ern_os runs it: the command comes as the
%% first frame.
helper(Command) ->
    Helper = open_port({spawn_executable, helper_path()},
                       [{args, ["run"]}, {packet, 4}, binary, exit_status]),
    true = port_command(Helper, command(Command)),
    Helper.

%% The helper run with Arguments under a limit of Files file descriptors,
%% the leak checker off, which needs some of its own.
under_file_limit(Files, Arguments) ->
    open_port({spawn_executable, "/bin/sh"},
              [{args, ["-c", "ulimit -n " ++ integer_to_list(Files) ++ ";"
                       " ASAN_OPTIONS=$ASAN_OPTIONS:detect_leaks=0 exec \"$0\" \"$@\"",
                       helper_path() | Arguments]},
               {packet, 4}, binary, exit_status]).

helper_path() ->
    filename:join([filename:dirname(code:which(ern_os)), "..", "priv", "ern_exec"]).

command(Parts) ->
    iolist_to_binary(["c" | [[Part, 0] || Part <- Parts]]).

start(Program, Arguments) ->
    started(inheriting(Program, Arguments)).

%% Command started under pipes, or why it could not start.
started(Command) ->
    Self = self(),
    ern_rt:call_forever(ern_rt:system_process(os), fun(Reply) ->
                                                       {'Start', Command, Self, Reply}
                                                   end).

%% Size is `Terminal.Size(rows, columns)`.
start_terminal(Program, Arguments, Size) ->
    Self = self(),
    Command = inheriting(Program, Arguments),
    ern_rt:call_forever(ern_rt:system_process(os), fun(Reply) ->
                                                       {'StartTerminal', Command, Size, Self,
                                                        Reply}
                                                   end).

%% `Os.Command(program, arguments, <<>>, Os.Inherited([]),
%% Os.workingDirectory)`, which sets no variable over the environment it
%% inherits and runs where the test runs.
inheriting(Program, Arguments) ->
    {'Command', Program, Arguments, <<>>, {'Inherited', []}, {'Path', ern_os:working_directory()}}.

%% Report Appendix E.23: Os's functions over a running program, as a
%% program calls them, each answering `Left(Closed)` where the program's
%% process has ended; each is found in the library the run has loaded, so
%% that a caller seen waiting waits in its call (ern_named:loaded/2).
read(Program, Ms) ->
    (ern_named:loaded('ern@os', read))(Program, Ms).

%% Report Appendix E.23: a read without a time, `Os.readForever` itself.
read_forever(Program) ->
    (ern_named:loaded('ern@os', readForever))(Program).

write(Program, Bytes, Ms) ->
    (ern_named:loaded('ern@os', write))(Program, Bytes, Ms).

signal(Program, Signal) ->
    (ern_named:loaded('ern@os', signal))(Program, Signal).

resize(Program, Size) ->
    (ern_named:loaded('ern@os', resize))(Program, Size).

%% Report Appendix E.23: `Os.closeInput`, as a program calls it.
close_input(Program) ->
    (ern_named:function('ern@os', closeInput))(Program).

%% What the program wrote, read until it holds Text, each piece `Stdout`.
read_until(Program, Text, Output) ->
    case binary:match(Output, Text) of
        nomatch ->
            {'Right', {'Stdout', Bytes}} = read(Program, 5000),
            read_until(Program, Text, <<Output/binary, Bytes/binary>>);
        _ ->
            Output
    end.

%% What the program wrote, each piece `Stdout`, and its exit status, read
%% to its end.
read_to_end(Program, Output) ->
    case read(Program, 5000) of
        {'Right', {'Stdout', Bytes}} -> read_to_end(Program, <<Output/binary, Bytes/binary>>);
        {'Right', {'Exited', Status}} -> {Output, Status}
    end.

%% Returned once the helper of a running program has answered the input
%% given at its start, which it answers before an empty write given after
%% it (Appendix E.23): a write after this is given the helper at once, and
%% waits behind no input the helper has yet to answer.
start_input_answered(Program) ->
    {'Right', 'Unit'} = write(Program, <<>>, 5000),
    ok.

%% The answer the runtime's process gives, in Ernest's form (report §12.2).
answer(Reply) ->
    ern_rt:timed(),
    receive
        {Reply, answered, Value} -> ern_rt:untimed(), Value;
        {Reply, fault, Cause} -> ern_rt:untimed(), {fault, Cause}
    after 5000 -> ern_rt:untimed(), timeout
    end.

%% A program that takes no input until it is sent the user's first signal,
%% and then runs Then; its number is the first line it writes, and it
%% ignores the interrupt, which a test sends as a barrier: its answer comes
%% once the helper has read every frame before it. Its `sleep` waits in the
%% background, where the signal ends the shell's wait.
behind(Then) ->
    <<"trap '", Then/binary, "' USR1; trap '' INT; echo $$; sleep 1000 > /dev/null 2>&1 & wait">>.

%% The number of the program a program `behind/1` gives started, the first
%% line it wrote.
first_line(Program) ->
    binary_to_integer(string:trim(read_until(Program, <<"\n">>, <<>>))).

%% The port of the helper of a running program, the one whose output comes
%% to the program's process.
helper_of(Program) ->
    [Helper] = [Port || Port <- erlang:ports(),
                        erlang:port_info(Port, connected) =:= {connected, Program}],
    Helper.

%% The operating system's number for the helper of a running program.
helper_number(Program) ->
    {os_pid, Number} = erlang:port_info(helper_of(Program), os_pid),
    Number.

%% A field of what the host shows of the process of Number, in kilobytes:
%% VmRSS, what it holds resident, or VmHWM, the most it has held.
status_kb(Number, Field) ->
    {ok, Status} = file:read_file("/proc/" ++ integer_to_list(Number) ++ "/status"),
    [Line] = [Line || Line <- string:split(binary_to_list(Status), "\n", all),
                      lists:prefix(Field ++ ":", Line)],
    [_, Kilobytes | _] = string:lexemes(Line, " \t"),
    list_to_integer(Kilobytes).

%% The signal Name sent to the process of Number.
signaled(Number, Name) ->
    [] = os:cmd("kill -" ++ Name ++ " " ++ integer_to_list(Number)),
    ok.

%% report §12.5, §11.2: a node's ernest.pid is made writable by its owner
%% alone, whatever the mask, and never through a link; and a signal to the
%% node that holds it is sent where the file is its user's own, whatever
%% its mode, its group or every user able to write it, and whoever may
%% write its directory: neither is tested. The number is a living
%% process's, which the signal 0 asks after, and whose end lets the lock
%% go.
%%
%% A regression test, written after the code: the file was made 0666
%% under the mask, group-writable under Ubuntu's 002, and a link was
%% followed; then a file its group may write was refused as every user's,
%% and then one every user may write. A file another user owns, the
%% superuser's to another user or another user's to the superuser, which a
%% test run as one user cannot make, is not covered
node_file_test() ->
    Dir = node_dir("ern_os_node_"),
    PidFile = filename:join(Dir, "ernest.pid"),
    {Living, Number} = living(),
    Holder = held(PidFile, Number),
    {ok, #file_info{mode = Mode}} = file:read_file_info(PidFile),
    ?assertEqual(8#644 band bnot ern_helpers:umask(), Mode band 8#777),
    ?assertEqual(sent, ern_os:node_signaled(PidFile, 0, false)),
    Signaled = fun(Path, Given) ->
                   ok = file:change_mode(Path, Given),
                   ern_os:node_signaled(PidFile, 0, false)
               end,
    ?assertEqual([sent, sent, sent],
                 [Signaled(Path, Given)
                  || {Path, Given} <- [{PidFile, 8#664}, {PidFile, 8#666}, {Dir, 8#777}]]),
    ok = file:change_mode(Dir, 8#700),
    Link = filename:join(Dir, "linked.pid"),
    ok = file:make_symlink(PidFile, Link),
    Followed = {failed, "too many levels of symbolic links"},
    ?assertEqual({Followed, Followed},
                 {ern_os:locked(Link, Number), ern_os:node_signaled(Link, 0, false)}),
    ended_by_termination(PidFile, Living),
    ?assertNot(filelib:is_file(PidFile)),
    released(Holder).

%% report §12.5, §11.2: the helper holds a node's lock until the process
%% it watches has ended, and not until its port closes, which the node's
%% end closes before the process has ended: the holder of the port gone,
%% the lock is still held and the process still signaled as the node; once
%% the process has ended, the file is removed and then the lock let go, so
%% that a wait on the lock returns with the file gone. A regression test,
%% written after the code: the lock went as the port closed. It does not
%% cover a node's own end, which test/ern_nodes_tests.erl's
%% node_ends_over_an_unread_socket_test_ holds
lock_outlives_its_port_test() ->
    PidFile = filename:join(node_dir("ern_os_outlives_"), "ernest.pid"),
    {Living, Number} = living(),
    released(held(PidFile, Number)),
    ?assertEqual(sent, ern_os:node_signaled(PidFile, 0, false)),
    ?assertEqual({ok, list_to_binary(integer_to_list(Number) ++ "\n")}, file:read_file(PidFile)),
    ended_by_termination(PidFile, Living),
    ?assertNot(filelib:is_file(PidFile)).

%% report §12.5: the helper removes only the file it holds: one put at the
%% path in place of it while the node runs stays at the node's end, and so
%% does the one it held, renamed away. A regression test, written after the
%% code; it does not cover a file put in place in the instant between the
%% helper's check of the path and its removal of the file
replaced_file_kept_test() ->
    Dir = node_dir("ern_os_replaced_"),
    PidFile = filename:join(Dir, "ernest.pid"),
    Renamed = filename:join(Dir, "renamed.pid"),
    {Living, Number} = living(),
    Holder = held(PidFile, Number),
    ok = file:rename(PidFile, Renamed),
    ok = file:write_file(PidFile, <<"999999\n">>),
    ended_by_termination(Renamed, Living),
    released(Holder),
    ?assertEqual({{ok, <<"999999\n">>}, {ok, list_to_binary(integer_to_list(Number) ++ "\n")}},
                 {file:read_file(PidFile), file:read_file(Renamed)}).

%% A directory of the test's own for a node's file, named for the test.
node_dir(Prefix) ->
    ern_helpers:tmp(Prefix).

%% A living process that is no node, which reads its input and echoes it,
%% and its number, once it has echoed: until it first runs, the process the
%% host forks ignores the termination, and one sent it then would not show
%% (docs/otp_bugs.md, 22).
living() ->
    Living = open_port({spawn_executable, os:find_executable("cat")}, [binary, exit_status]),
    true = port_command(Living, <<"running">>),
    receive {Living, {data, <<"running">>}} -> ok end,
    {os_pid, Number} = erlang:port_info(Living, os_pid),
    {Living, Number}.

%% A process that holds the helper's port of a lock on PidFile for the
%% process Number, until it is told to stop, once the lock is taken.
held(PidFile, Number) ->
    Self = self(),
    Holder = spawn(fun() ->
                       Self ! {locked, ern_os:locked(PidFile, Number)},
                       receive stop -> ok end
                   end),
    ?assertEqual(locked, ern_waits:wait(locked)),
    Holder.

%% Until the holder of a lock's port has ended, the port closed with it.
released(Holder) ->
    MonitorRef = erlang:monitor(process, Holder),
    Holder ! stop,
    receive {'DOWN', MonitorRef, process, Holder, _} -> ok end.

%% report §12.5, §11.2: the process the lock on PidFile watches ended by
%% termination, as `ern stop` ends a node, and the lock waited for, which
%% the wait returns once it has gone.
ended_by_termination(PidFile, Living) ->
    ?assertEqual(sent, ern_os:node_signaled(PidFile, 15, true)),
    ?assertEqual(128 + 15, receive {Living, {exit_status, Status}} -> Status end).

%% report §11, §12.5: a node's ernest.pid whose name reaches no regular
%% file, a named pipe, a socket or a directory, is not opened, neither to
%% lock it nor to signal the node it names, and the helper says so; a job
%% that opened the pipe would not end, which is how the test shows that
%% none does. A device is not covered
unopened_node_file_test() ->
    Dir = filename:join(ern_helpers:run_dir(), "ern_os_unopened_" ++ os:getpid()),
    ok = filelib:ensure_path(Dir),
    PidFile = filename:join(Dir, "ernest.pid"),
    Number = list_to_integer(os:getpid()),
    Answers = fun() ->
                  {ern_os:locked(PidFile, Number), ern_os:node_signaled(PidFile, 0, false),
                   ern_os:node_signaled(PidFile, 15, true)}
              end,
    "" = os:cmd("mkfifo " ++ PidFile),
    Pipe = Answers(),
    ok = file:delete(PidFile),
    Socket = ern_helpers:bound(PidFile),
    Bound = Answers(),
    ok = gen_udp:close(Socket),
    ok = file:delete(PidFile),
    ok = file:make_dir(PidFile),
    Directory = Answers(),
    ok = file:del_dir(PidFile),
    ok = file:del_dir(Dir),
    ?assertEqual(lists:duplicate(3, {unopened, unopened, unopened}), [Pipe, Bound, Directory]).

%% report §11, §11.9, §12.5: a named pipe that comes to stand at the path of
%% a node's file or of a job's lock once the helper has looked at the path is
%% not waited for, and the helper says that it opens none. The host's look
%% is the test's, a library loaded before the system's, whose `lstat` finds
%% nothing at any path
pipe_after_the_look_test_() ->
    unsanitized(fun pipe_after_the_look/0).

pipe_after_the_look() ->
    Dir = node_dir("ern_os_after_the_look_"),
    Path = filename:join(Dir, "ernest.pid"),
    Source = "#include <errno.h>\n#include <sys/stat.h>\n"
             "int lstat(const char *path, struct stat *status)\n{\n"
             "    (void)path;\n    (void)status;\n    errno = ENOENT;\n    return -1;\n}\n",
    "" = os:cmd("mkfifo '" ++ Path ++ "'"),
    Number = list_to_integer(os:getpid()),
    Answers = over_the_hosts(Dir, Source,
                             fun() ->
                                 [ern_os:locked(Path, Number),
                                  ern_os:node_signaled(Path, 0, false), ern_os:job_locked(Path)]
                             end),
    ?assertEqual([unopened, unopened, unopened], Answers).

%% A test whose helper loads a library of the test's (over_the_hosts/3),
%% left out under `make sanitize`, since the address sanitizer must be the
%% first library a program loads.
unsanitized(Test) ->
    case os:getenv("ASAN_OPTIONS") of
        false -> Test;
        _ -> []
    end.

%% What Asked answers, every program it starts loading before the system's
%% libraries one of Dir's made of the C in Source, whose functions stand in
%% place of the host's of their names.
over_the_hosts(Dir, Source, Asked) ->
    File = filename:join(Dir, "over.c"),
    Library = filename:join(Dir, "over.so"),
    ok = file:write_file(File, Source),
    "" = os:cmd("cc -shared -fPIC -o '" ++ Library ++ "' '" ++ File ++ "'"),
    os:putenv("LD_PRELOAD", Library),
    try Asked() after os:unsetenv("LD_PRELOAD") end.

%% report §12.5: a node's ernest.pid that an earlier node left, which others
%% may write, as one an older release's node made under the mask 002 is, is
%% made its owner's alone to write once the node holds its lock, its other
%% bits as they were, and is then signaled as the node's. A regression test:
%% before the rule, the node took the file as it found it and `ern stop`
%% refused it
found_node_file_test() ->
    PidFile = filename:join(node_dir("ern_os_found_"), "ernest.pid"),
    ok = file:write_file(PidFile, <<"999999\n">>),
    ok = file:change_mode(PidFile, 8#664),
    {Living, Number} = living(),
    Holder = held(PidFile, Number),
    {ok, #file_info{mode = Mode}} = file:read_file_info(PidFile),
    Signaled = ern_os:node_signaled(PidFile, 0, false),
    ended_by_termination(PidFile, Living),
    released(Holder),
    ?assertEqual({8#644, sent, false}, {Mode band 8#777, Signaled, filelib:is_file(PidFile)}).

%% report §12.5: a node's start that the host refuses to write the number of
%% leaves no ernest.pid it made, and leaves one it found. The host is made
%% to refuse every write to a file, by a limit of no bytes, as a full disk
%% does. Appendix E.1: the helper gives the error Erlang's name, so that
%% its text is the one every other primitive gives it. A regression test:
%% the file it made was left, empty, and the helper gave the error in the
%% host's own words
unwritten_node_file_test() ->
    PidFile = filename:join(node_dir("ern_os_unwritten_"), "ernest.pid"),
    Lock = fun() ->
               Helper = open_port({spawn_executable, "/bin/sh"},
                                  [{args, ["-c", "trap '' XFSZ; ulimit -f 0;"
                                           " exec \"$0\" lock \"$1\" \"$2\"",
                                           helper_path(), PidFile, os:getpid()]},
                                   {packet, 4}, binary, exit_status]),
               Said = receive {Helper, {data, Data}} -> Data end,
               receive {Helper, {exit_status, Status}} -> {Said, Status} end
           end,
    Made = {Lock(), filelib:is_file(PidFile)},
    ok = file:write_file(PidFile, <<"999999\n">>),
    Found = {Lock(), filelib:is_file(PidFile)},
    ?assertEqual({{<<"fefbig">>, 1}, false}, Made),
    ?assertEqual({{<<"fefbig">>, 1}, true}, Found).

%% report §12.5: a node's start that cannot take its lock on ernest.pid, or
%% whose number the host writes a part of, leaves no file it made and leaves
%% one it found, and says the host's reason, a full disk's for the part. The
%% host's locks and its write are the test's, a library loaded before the
%% system's. A regression test: a file made where the host takes no locks
%% was left, empty, and a write in part gave the reason of an error before
%% it. It does not cover a host whose locks fail once the file is made,
%% which leaves the file, since another start may have taken it
unheld_node_file_test_() ->
    unsanitized(fun unheld_node_file/0).

unheld_node_file() ->
    Dir = node_dir("ern_os_unheld_"),
    PidFile = filename:join(Dir, "ernest.pid"),
    Number = list_to_integer(os:getpid()),
    Tried = fun(Source) ->
                over_the_hosts(Dir, Source, fun() -> ern_os:locked(PidFile, Number) end)
            end,
    Files = fun() -> lists:sort(filelib:wildcard("ernest*", Dir)) end,
    NoLocks = "#include <errno.h>\n"
              "int fcntl(int fd, int operation, ...)\n{\n"
              "    (void)fd;\n    (void)operation;\n    errno = ENOLCK;\n    return -1;\n}\n"
              "int fcntl64(int fd, int operation, ...)\n{\n"
              "    (void)fd;\n    (void)operation;\n    errno = ENOLCK;\n    return -1;\n}\n",
    OneByte = "#include <errno.h>\n#include <unistd.h>\n"
              "ssize_t pwrite(int fd, const void *bytes, size_t count, off_t offset)\n{\n"
              "    (void)count;\n    if (offset == 0)\n        return write(fd, bytes, 1);\n"
              "    errno = ENOSPC;\n    return -1;\n}\n",
    Made = [{Tried(Source), Files()} || Source <- [NoLocks, OneByte]],
    ok = file:write_file(PidFile, <<"999999\n">>),
    Found = {Tried(NoLocks), file:read_file(PidFile)},
    ?assertEqual([{{failed, "no locks available"}, []},
                  {{failed, "no space left on device"}, []}], Made),
    ?assertEqual({{failed, "no locks available"}, {ok, <<"999999\n">>}}, Found).

%% report §11.9: a second run waits for a job's lock: the second's answer
%% comes only once the first has let it go, its port closed with the
%% process that owns it, and the path then names the file the first held.
%% The first lets go once the host shows the second waiting, which only
%% Linux shows (ern_waits:lock_awaited/2): elsewhere the test cannot say
%% that the second waited, only that it had not answered. The first's
%% helper lets the lock go only as it exits, so a removal of the file at
%% its end would show.
job_lock_waits_test() ->
    Path = filename:join(node_dir("ern_os_job_lock_"), ".unpack"),
    First = job_held(Path),
    {ok, #file_info{inode = Held}} = file:read_file_info(Path),
    Self = self(),
    Second = spawn(fun() ->
                       Self ! {second, ern_os:job_locked(Path)},
                       receive stop -> ok end
                   end),
    Early = ern_waits:lock_awaited(Path, second),
    released(First),
    ?assertEqual({waiting, locked}, {Early, ern_waits:wait(second)}),
    ?assertMatch({ok, #file_info{inode = Held}}, file:read_file_info(Path)),
    released(Second).

%% report §11.9, Appendix E.17: a job's lock makes its file where it is
%% absent, a regular file with the permission bits the mask leaves of 0666.
job_lock_makes_its_file_test() ->
    Path = filename:join(node_dir("ern_os_job_made_"), ".unpack"),
    ?assertNot(filelib:is_file(Path)),
    Holder = job_held(Path),
    {ok, #file_info{type = Type, mode = Mode}} = file:read_file_info(Path),
    released(Holder),
    ?assertEqual({regular, 8#666 band bnot ern_helpers:umask()}, {Type, Mode band 8#777}).

%% report §11, §11.9: a job's lock is taken only where its name names a
%% regular file: a link there, to a regular file or to a directory, is
%% refused with the host's reason, as one at a node's ernest.pid is, and a
%% directory and a named pipe are not opened, and are `unopened`; a job
%% that opened the pipe would not end, which is how the test shows that
%% none does. A regression test of the link's refusal, before which the
%% link was followed; a device and a socket are not covered
job_lock_on_a_regular_file_alone_test() ->
    Dir = node_dir("ern_os_job_unopened_"),
    Path = filename:join(Dir, ".unpack"),
    Target = filename:join(Dir, "target"),
    ok = file:write_file(Target, <<>>),
    ok = file:make_symlink(Target, Path),
    ToFile = ern_os:job_locked(Path),
    ok = file:delete(Path),
    ok = file:make_dir(Target ++ "_dir"),
    ok = file:make_symlink(Target ++ "_dir", Path),
    ToDirectory = ern_os:job_locked(Path),
    ok = file:delete(Path),
    ok = file:make_dir(Path),
    Directory = ern_os:job_locked(Path),
    ok = file:del_dir(Path),
    "" = os:cmd("mkfifo " ++ Path),
    Pipe = ern_os:job_locked(Path),
    Refused = {failed, "too many levels of symbolic links"},
    ?assertEqual({Refused, Refused, unopened, unopened}, {ToFile, ToDirectory, Directory, Pipe}).

%% A process that holds the helper's port of a job's lock on Path, until it
%% is told to stop, once the lock is taken.
job_held(Path) ->
    Self = self(),
    Holder = spawn(fun() ->
                       Self ! {job_locked, ern_os:job_locked(Path)},
                       receive stop -> ok end
                   end),
    ?assertEqual(locked, ern_waits:wait(job_locked)),
    Holder.

%% report §12.5: the helper sends a process a signal and says how it went,
%% the signal 0 asking whether the process lives: this host's process
%% lives, a process number nothing holds names none, and the first process
%% lives and is the superuser's, which a test run as another user is not
%% allowed to signal; a helper that ends without saying, here at a signal
%% number it refuses, answers failed. The last is a regression test,
%% written after the code: the wait took no such end, and waited for ever
signal_test() ->
    ?assertEqual(sent, ern_os:signal(0, list_to_integer(os:getpid()))),
    ?assertEqual(failed, ern_os:signal(1000, list_to_integer(os:getpid()))),
    True = open_port({spawn_executable, os:find_executable("true")}, [exit_status]),
    {os_pid, Gone} = erlang:port_info(True, os_pid),
    receive {True, {exit_status, 0}} -> ok end,
    ?assertEqual(none, ern_os:signal(0, Gone)),
    case os:getenv("USER") of
        "root" -> ok;
        _ -> ?assertEqual(others, ern_os:signal(0, 1))
    end.
