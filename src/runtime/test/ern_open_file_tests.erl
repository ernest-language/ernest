%% Report Appendix E.17: an open file, the process `Fs.open` answers the
%% address of, which `readAt` and `statOpen` read and `close` ends; and how
%% each function that opens a file by its path opens it.
-module(ern_open_file_tests).

%% run in a host of its own, by its name (changed_behind_the_look_test_/0)
-export([changed_behind_the_look/2, takes_no_seek/1]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%% Report Appendix E.17: the largest offset a file of the host's may have,
%% past which the host refuses a read, and the most bytes one read of an
%% open file asks the host for (ern_fs).
-define(LAST_OFFSET, ((1 bsl 63) - 1)).
-define(PIECE, (1 bsl 20)).

%% report Appendix E.17: `open` opens a regular file, a link to one
%% followed, and answers `Left(NotAFile)` for a directory, a named pipe, a
%% device and a socket; `Left(NotFound)` for a path that names nothing, an
%% empty one and one through a regular file; and `Left(Invalid)` for a path
%% that holds U+0000. Written with the code
open_test() ->
    Self = self(),
    ern_helpers:tmp("ern_open_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "plain"), <<"hi">>),
        ok = file:make_symlink("plain", filename:join(Dir, "link")),
        [] = os:cmd("mkfifo " ++ filename:join(Dir, "pipe")),
        Socket = ern_helpers:bound(filename:join(Dir, "socket")),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   Opened = [Fs(open)(in(Dir, Name), 1000) || Name <- ["plain", "link"]],
                   Read = [Fs(readAt)(File, 0, 9, 1000) || {'Right', File} <- Opened],
                   _ = [Fs(close)(File) || {'Right', File} <- Opened],
                   Refused = [Fs(open)(Path, 1000)
                              || Path <- [in(Dir, "."), in(Dir, "pipe"),
                                          {'Path', <<"/dev/null">>}, in(Dir, "socket"),
                                          in(Dir, "free"), {'Path', <<>>}, in(Dir, "plain/x"),
                                          {'Path', <<"a", 0>>}]],
                   Self ! {opened, {Read, Refused}}
               end, <<"main">>, ern_helpers:quiet()),
        ok = gen_udp:close(Socket),
        ?assertEqual({lists:duplicate(2, {'Right', <<"hi">>}),
                      lists:duplicate(4, {'Left', 'NotAFile'})
                      ++ lists:duplicate(3, {'Left', 'NotFound'}) ++ [{'Left', 'Invalid'}]},
                     ern_waits:wait(opened))
    end).

%% report Appendix E.17: `readAt` answers up to count bytes from the
%% offset, fewer at the end of the file and none past it, however large
%% either is, an offset or a count below 0 being 0 (§7.4): an offset at the
%% largest a file may have and past it, a count past what the host can make
%% room for, and a read of more bytes than the host is asked for at once,
%% across the pieces it is read in. The counts and the offset the host
%% cannot take are a regression test, carried from the read of a range by
%% a path, which this read replaced: the host made room for the count first
%% and answered `Other("not enough memory")` or `Other("invalid argument")`
read_at_test() ->
    Self = self(),
    Large = rand:bytes(3 * ?PIECE + 5),
    ern_helpers:tmp("ern_read_at_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "abc"), <<"abcdef">>),
        ok = file:write_file(filename:join(Dir, "large"), Large),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', Small} = Fs(open)(in(Dir, "abc"), 1000),
                   {'Right', Big} = Fs(open)(in(Dir, "large"), 1000),
                   Parts = [Fs(readAt)(Small, Offset, Count, 1000)
                            || {Offset, Count} <- [{0, 2}, {4, 9}, {6, 1}, {9, 1}, {1, 0},
                                                   {-1, 2}, {1, -1}, {2, 1 bsl 62},
                                                   {3, 1 bsl 80}, {1 bsl 80, 1},
                                                   {?LAST_OFFSET - 1, 1}, {?LAST_OFFSET, 1},
                                                   {?LAST_OFFSET - 10, 20}]],
                   Pieces = [Fs(readAt)(Big, Offset, Count, 5000)
                             || {Offset, Count} <- [{0, 1 bsl 62}, {?PIECE - 2, 4},
                                                    {1, 2 * ?PIECE}, {3 * ?PIECE, ?PIECE}]],
                   Self ! {read, {Parts, Pieces}}
               end, <<"main">>, ern_helpers:quiet()),
        {Parts, Pieces} = ern_waits:wait(read),
        ?assertEqual([{'Right', <<"ab">>}, {'Right', <<"ef">>}, {'Right', <<>>}, {'Right', <<>>},
                      {'Right', <<>>}, {'Right', <<"ab">>}, {'Right', <<>>},
                      {'Right', <<"cdef">>}, {'Right', <<"def">>}, {'Right', <<>>},
                      {'Right', <<>>}, {'Right', <<>>}, {'Right', <<>>}],
                     Parts),
        ?assert(Pieces =:= [{'Right', Large}, {'Right', binary:part(Large, ?PIECE - 2, 4)},
                            {'Right', binary:part(Large, 1, 2 * ?PIECE)},
                            {'Right', binary:part(Large, 3 * ?PIECE, 5)}])
    end).

%% report Appendix E.17: `readAt` and `statOpen` read the file `open`
%% opened, whatever its path names later: a file written in place while it
%% is open, by `write`, by `append` and by a `copy` onto it, is read as it
%% is at each read, its entry's size with it; a file renamed over the path,
%% which `read` of the path then reads, and the path removed leave the open
%% file reading the file it opened, its entry's path still the one `open`
%% was given. Written with the code
read_as_opened_test() ->
    Self = self(),
    ern_helpers:tmp("ern_as_opened_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"first">>),
        Path = in(Dir, "f"),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', File} = Fs(open)(Path, 1000),
                   Now = fun() ->
                             {'Right', Bytes} = Fs(readAt)(File, 0, 99, 1000),
                             {'Right', {'Entry', Named, _, Size, 'File', _, _}} =
                                 Fs(statOpen)(File, 1000),
                             {Bytes, Named, Size}
                         end,
                   First = Now(),
                   {'Right', 'Unit'} = Fs(write)(Path, <<"written">>, 1000),
                   Written = Now(),
                   {'Right', 'Unit'} = Fs(append)(Path, <<"!">>, 1000),
                   Appended = Now(),
                   {'Right', 'Unit'} = Fs(write)(in(Dir, "source"), <<"copy">>, 1000),
                   {'Right', 'Unit'} = Fs(copy)(in(Dir, "source"), Path, 1000),
                   Copied = Now(),
                   {'Right', 'Unit'} = Fs(write)(in(Dir, "new"), <<"new file">>, 1000),
                   {'Right', 'Unit'} = Fs(rename)(in(Dir, "new"), Path, 1000),
                   Renamed = {Now(), Fs(read)(Path, 1000)},
                   {'Right', 'Unit'} = Fs(remove)(Path, 1000),
                   Removed = Now(),
                   Fs(close)(File),
                   Self ! {read, [First, Written, Appended, Copied, Renamed, Removed]}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual([{<<"first">>, Path, 5}, {<<"written">>, Path, 7},
                      {<<"written!">>, Path, 8}, {<<"copy">>, Path, 4},
                      {{<<"copy">>, Path, 4}, {'Right', <<"new file">>}}, {<<"copy">>, Path, 4}],
                     ern_waits:wait(read))
    end).

%% report Appendix E.17: `statOpen` answers the open file's entry as `stat`
%% describes the file the path names while the two are one, its path the
%% one `open` was given; `/proc/cpuinfo`, a file of the host's that states
%% no size, is a regular file of size 0 with bytes to read, whole by a read
%% of more than a piece. Written with the code
stat_open_test() ->
    Self = self(),
    ern_helpers:tmp("ern_stat_open_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        ok = file:change_mode(filename:join(Dir, "f"), 8#640),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', File} = Fs(open)(in(Dir, "f"), 1000),
                   Entries = {Fs(statOpen)(File, 1000), Fs(stat)(in(Dir, "f"), 1000)},
                   {'Right', Cpu} = Fs(open)({'Path', <<"/proc/cpuinfo">>}, 1000),
                   Host = {Fs(statOpen)(Cpu, 1000), Fs(readAt)(Cpu, 0, 9, 1000),
                           Fs(readAt)(Cpu, 0, 1 bsl 30, 1000)},
                   Self ! {entries, {Entries, Host}}
               end, <<"main">>, ern_helpers:quiet()),
        {{{'Right', Opened}, {'Right', Stated}}, {{'Right', CpuEntry}, Read, Whole}} =
            ern_waits:wait(entries),
        ?assertMatch({'Entry', {'Path', _}, _, 3, 'File', 8#640, _}, Opened),
        ?assertEqual(Stated, Opened),
        ?assertMatch({'Entry', {'Path', <<"/proc/cpuinfo">>}, _, 0, 'File', _, _}, CpuEntry),
        ?assertMatch({'Right', <<_:9/binary>>}, Read),
        ?assertMatch({'Right', <<"processor", _/binary>>}, Whole)
    end).

%% report Appendix E.17, E.21, §6.9, §12.3: an open file is a process of the
%% program's, its site `Fs.open`: `Process.live` lists it, `Process.status`
%% knows it, receiving, and `Process.owned` of the process that opened it
%% answers it. `close` ends it with the reason `Returned`, its host term
%% `{ern, closed}`, and returns once it has ended; after it `readAt` and
%% `statOpen` answer `Left(Closed)`, but given 0, which answers
%% `Left(Timeout)`, and a second `close` returns at once. Written with the
%% code
closed_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ern_helpers:tmp("ern_closed_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', File} = Fs(open)(in(Dir, "f"), 1000),
                   Pid = ern_rt:process_of(File),
                   Owner = ern_rt:current(),
                   Held = {lists:member(Pid, (Process(live))()), (Process(status))(Pid),
                           (Process(owned))(Owner)},
                   ern_rt:monitor(Pid, fun(Down) -> {file, Down} end),
                   HostRef = erlang:monitor(process, Pid),
                   'Unit' = Fs(close)(File),
                   Ended = erlang:is_process_alive(Pid),
                   Down = receive {file, D} -> D end,
                   Exit = receive {'DOWN', HostRef, process, _, ExitReason} -> ExitReason end,
                   After = [Fs(readAt)(File, 0, 1, 1000), Fs(statOpen)(File, 1000),
                            Fs(readAt)(File, 0, 1, 0), Fs(statOpen)(File, 0)],
                   'Unit' = Fs(close)(File),
                   Gone = {lists:member(Pid, (Process(live))()), (Process(status))(Pid),
                           (Process(owned))(Owner)},
                   Self ! {closed, {Held, Ended, Down, Exit, After, Gone}}
               end, <<"main">>, ern_helpers:quiet()),
        {Held, Ended, Down, Exit, After, Gone} = ern_waits:wait(closed),
        ?assertMatch({true, {'Some', {'Status', <<"Fs.open">>, 0, 'Receiving', _}}, [_]}, Held),
        ?assertEqual(false, Ended),
        ?assertMatch({'Down', _, 'Returned', <<"Fs.open">>}, Down),
        ?assertEqual({ern, closed}, Exit),
        ?assertEqual([{'Left', 'Closed'}, {'Left', 'Closed'}, {'Left', 'Timeout'},
                      {'Left', 'Timeout'}], After),
        ?assertEqual({false, 'None', []}, Gone)
    end).

%% report Appendix E.17, E.21: `close` answers once the open file has
%% ended, behind no read: with the open file held, a read waits on it, a
%% call whose wait `Process.status` reads as limited, on the open file, and
%% the close ends the open file and returns, the read answering
%% `Left(Closed)`. A kill ends it so too, a read waiting answering
%% `Left(Closed)`, its monitor told `Killed`. The open file is held by the
%% host's suspension, which an exit ends as it ends a process that runs.
%% Written with the code
behind_no_read_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ern_helpers:tmp("ern_no_read_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        Fs = fs(),
        Ends = [fun(File) -> Fs(close)(File) end, fun(File) -> ern_rt:kill(File) end],
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Ended = [begin
                                {'Right', File} = Fs(open)(in(Dir, "f"), 1000),
                                Pid = ern_rt:process_of(File),
                                ern_rt:monitor(Pid, fun(Down) -> {file, Down} end),
                                true = erlang:suspend_process(Pid),
                                Reader = ern_rt:spawn(
                                           fun() ->
                                               EntryProcess ! {read, Fs(readAt)(File, 0, 1, 60000)}
                                           end, <<"reader">>),
                                ok = ern_waits:calling(ern_rt:process_of(Reader)),
                                Status = (Process(status))(ern_rt:process_of(Reader)),
                                _ = End(File),
                                {'Down', _, Reason, _} = receive {file, Down} -> Down end,
                                Read = receive {read, R} -> R end,
                                {Status, Reason, Read}
                            end || End <- Ends],
                   Self ! {ended, Ended}
               end, <<"main">>, ern_helpers:quiet()),
        [{CloseStatus, Returned, ClosedRead}, {KillStatus, Killed, KilledRead}] =
            ern_waits:wait(ended),
        ?assertMatch({'Some', {'Status', <<"reader">>, 0, {'Calling', {'Some', _}, true, _}, _}},
                     CloseStatus),
        ?assertMatch({'Some', {'Status', <<"reader">>, 0, {'Calling', {'Some', _}, true, _}, _}},
                     KillStatus),
        ?assertEqual({'Returned', {'Left', 'Closed'}}, {Returned, ClosedRead}),
        ?assertEqual({'Killed', {'Left', 'Closed'}}, {Killed, KilledRead})
    end).

%% report Appendix E.17, §6.9: an open file is owned by the process that
%% called `open`, whose death kills it, its monitor told `Killed`, and whose
%% restart kills one its old run opened: an open file a restarting process
%% opened in its first run, restarted as it asked, has ended, its monitor
%% told `Killed`, by the second run's first line, where a read of it
%% answers `Left(Closed)`. Written with the code; rewritten with the rule
%% that a restart ends what its run opened
owner_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ern_helpers:tmp("ern_owner_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   EntryProcess = self(),
                   Owner = ern_rt:spawn(fun() ->
                                            EntryProcess ! {opened, Fs(open)(in(Dir, "f"), 1000)},
                                            receive stop -> ok end
                                        end, <<"owner">>),
                   {'Right', File} = receive {opened, Opened} -> Opened end,
                   Owned = (Process(owned))(ern_rt:process_of(Owner)),
                   ern_rt:monitor(ern_rt:process_of(File), fun(Down) -> {file, Down} end),
                   ern_rt:process_of(Owner) ! stop,
                   {'Down', _, Died, _} = receive {file, Down} -> Down end,
                   Restarting = ern_rt:restarting(
                                  'Unlimited',
                                  fun() ->
                                      case ern_rt:start_cause() of
                                          'First' ->
                                              EntryProcess ! {kept, Fs(open)(in(Dir, "f"), 1000)},
                                              ern_rt:sleep(60000);
                                          _ ->
                                              EntryProcess ! {restarted, erlang:self()},
                                              receive
                                                  {read, Kept} ->
                                                      EntryProcess ! {read, Fs(readAt)(Kept, 0, 9,
                                                                                       1000)}
                                              end
                                      end
                                  end),
                   Restarted = ern_rt:process_of(ern_rt:spawn(Restarting, <<"restarted">>)),
                   {'Right', Kept} = receive {kept, K} -> K end,
                   ern_rt:monitor(ern_rt:process_of(Kept), fun(Ending) -> {kept_ended, Ending} end),
                   true = ern_rt:ask_restart(Restarted),
                   receive {restarted, Restarted} -> Restarted ! {read, Kept} end,
                   {'Down', _, Ended, _} = receive {kept_ended, KeptDown} -> KeptDown end,
                   Read = receive {read, R} -> R end,
                   Self ! {owner, {Owned =:= [ern_rt:process_of(File)], Died, Ended, Read}}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual({true, 'Killed', 'Killed', {'Left', 'Closed'}}, ern_waits:wait(owner))
    end).

%% report Appendix E.17, §6.9: an owner's death kills its open file ahead
%% of the requests already in its mailbox: with the open file held and two
%% reads waiting on it, its owner dies, and once the open file runs again
%% its monitor is told `Killed` and both reads answer `Left(Closed)`, the
%% host's read made for neither, as the host's trace of its reads shows. No
%% regular file holds a read of the host's on this host, so the open file
%% is held by the host's suspension, and a read the host is making as the
%% owner dies, which returns first, is not covered. Written first, a
%% regression test: under an ordinary monitor the open file made both
%% reads and answered them before it took its owner's death
owner_death_ahead_of_requests_test() ->
    Self = self(),
    ern_helpers:tmp("ern_owner_first_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        Fs = fs(),
        1 = erlang:trace_pattern({file, pread, 3}, true, [local]),
        try
            ok = ern_rt:run_main(
                   fun() ->
                       EntryProcess = self(),
                       Owner = ern_rt:spawn(
                                 fun() ->
                                     EntryProcess ! {opened, Fs(open)(in(Dir, "f"), 1000)},
                                     receive stop -> ok end
                                 end, <<"owner">>),
                       {'Right', File} = receive {opened, Opened} -> Opened end,
                       Pid = ern_rt:process_of(File),
                       ok = ern_waits:until(Pid,
                                            fun(Status) -> waits_for_requests(Pid, Status) end),
                       1 = erlang:trace(Pid, true, [call]),
                       ern_rt:monitor(Pid, fun(Down) -> {file, Down} end),
                       true = erlang:suspend_process(Pid),
                       Readers = [ern_rt:spawn(
                                    fun() ->
                                        EntryProcess ! {read, Fs(readAt)(File, Offset, 1, 60000)}
                                    end, <<"reader">>)
                                  || Offset <- [0, 1]],
                       ok = ern_waits:queued(Pid, 2),
                       OwnerRef = erlang:monitor(process, ern_rt:process_of(Owner)),
                       ern_rt:process_of(Owner) ! stop,
                       receive {'DOWN', OwnerRef, process, _, _} -> ok end,
                       true = erlang:resume_process(Pid),
                       {'Down', _, Died, _} = receive {file, Down} -> Down end,
                       Read = [receive {read, R} -> R end || _ <- Readers],
                       TraceRef = erlang:trace_delivered(Pid),
                       receive {trace_delivered, Pid, TraceRef} -> ok end,
                       Made = receive {trace, Pid, call, {file, pread, _}} -> made
                              after 0 -> none
                              end,
                       Self ! {owner, {Died, Read, Made}}
                   end, <<"main">>, ern_helpers:quiet())
        after
            erlang:trace_pattern({file, pread, 3}, false, [local])
        end,
        ?assertEqual({'Killed', [{'Left', 'Closed'}, {'Left', 'Closed'}], none},
                     ern_waits:wait(owner))
    end).

%% report Appendix E.17: an open file that waits holds none of the bytes it
%% has answered: once a read of a piece's size, and one past it, are each
%% answered to a caller that then ends, and the open file waits for
%% requests with none in its mailbox, it references no binary of a piece's
%% size. Written first, a regression test: the open file referenced the
%% bytes of its last read until it was next collected, which one that
%% waits is not, and the test failed so before the collection
lets_go_of_answered_reads_test() ->
    Self = self(),
    Large = rand:bytes(4 * ?PIECE),
    ern_helpers:tmp("ern_let_go_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "large"), Large),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   {'Right', File} = Fs(open)(in(Dir, "large"), 1000),
                   Pid = ern_rt:process_of(File),
                   Held = [begin
                               Reader = ern_rt:spawn(
                                          fun() ->
                                              {'Right', <<_/binary>>} =
                                                  Fs(readAt)(File, 0, Count, 5000)
                                          end, <<"reader">>),
                               ok = ern_waits:ended([ern_rt:process_of(Reader)]),
                               ok = ern_waits:until(Pid, fun(Status) ->
                                                                 waits_for_requests(Pid, Status)
                                                         end),
                               ern_waits:references(Pid, ?PIECE)
                           end || Count <- [?PIECE, 3 * ?PIECE]],
                   Self ! {held, Held}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual([false, false], ern_waits:wait(held))
    end).

%% Whether the open file Pid waits for its next request with none in its
%% mailbox. A test that holds an open file and counts its mailbox waits for
%% it first: `open` answers once the open file is told to go on, a word the
%% open file may not have taken yet, which its mailbox counts until it has
%% (ern_fs's opening/4).
waits_for_requests(Pid, Status) ->
    Status =:= waiting
        andalso erlang:process_info(Pid, [message_queue_len, current_function])
                    =:= [{message_queue_len, 0}, {current_function, {ern_fs, file_loop, 4}}].

%% report Appendix E.17, §6.5, E.21: a fault in an adapted address's
%% function ends the open file, which has no wait of Ernest's, as a kill
%% ends it, with the reason `Fault(cause)`: a read waiting behind the fault
%% answers `Left(Closed)`, its monitor is told the fault with the site
%% `Fs.open`, the fault is reported under that site, and a later call
%% answers `Left(Closed)`. Written with the code
fault_ends_an_open_file_test() ->
    ern_helpers:tmp("ern_faulted_", fun(Dir) ->
        Path = filename:join(Dir, "f"),
        ok = file:write_file(Path, <<"abc">>),
        {ok, Output} = ern_program:run(['M'],
            "type Msg = Ended(Down)\n"
            "fn boom(n : Int) : Fs.FileMsg = fault(\"boom \" <> Int.toString(n))\n"
            "fn faultFirst(file : Address(Fs.FileMsg)) : (Fs.FileMsg) -> Fs.FileMsg =\n"
            "    fn(request) = {\n"
            "        send(adapted(file, boom), 1);\n"
            "        request\n"
            "    }\n"
            "fn said(answer : Either(Io.Error, a)) : String =\n"
            "    match answer {\n"
            "        Left(error) -> \"Left(\" <> Io.show(error) <> \")\"\n"
            "      | Right(_) -> \"Right\"\n"
            "    }\n"
            "export fn main() : Unit receiving Msg =\n"
            "    match Fs.open(Path(\"" ++ Path ++ "\"), 1000) {\n"
            "        Left(error) -> Io.println(Io.show(error))\n"
            "      | Right(file) -> {\n"
            "            monitor(Process.fromAddress(file), Ended);\n"
            "            let faulting = adapted(file, faultFirst(file));\n"
            "            Io.println(said(Fs.readAt(faulting, 0, 1, 1000)));\n"
            "            receive {\n"
            "                Ended(Down(=reason, =site)) ->\n"
            "                    Io.println(Io.show(reason) <> \" \" <> site)\n"
            "            };\n"
            "            Io.println(said(Fs.statOpen(file, 1000)))\n"
            "        }\n"
            "    }\n", #{faults => ern_helpers:reporter()}),
        ?assertEqual(<<"Left(Io.Closed)\nFault(\"boom 1\") Fs.open\nLeft(Io.Closed)\n">>, Output),
        ?assertMatch([{'FaultReport', _, <<"Fs.open">>, <<"boom 1">>, false, _, _, 'None', 'None',
                       _}],
                     [Report || {'FaultReport', _, <<"Fs.open">>, _, _, _, _, _, _, _} = Report
                                    <- ern_helpers:reported()])
    end).

%% report Appendix E.17, §12.2: `Fs.close` through an address adapted onto a
%% process of the program's, which is no open file, ends that process as
%% it ends an open file, its monitor told `Returned`, and answers `Unit`
%% once the process has ended, its status then none
close_ends_a_process_behind_an_adapted_address_test() ->
    ?assertEqual({ok, <<"ended\nReturned\n">>},
                 ern_program:run(
                   "type Msg = Ended(Down)\n"
                   "type Held = Wrapped(Fs.FileMsg)\n"
                   "fn held() : Unit receiving Held = receive { Wrapped(_) -> held() }\n"
                   "export fn main() : Unit receiving Msg = {\n"
                   "    let waiting = spawn(fn() : Unit receiving Held = held());\n"
                   "    let process = Process.fromAddress(waiting);\n"
                   "    monitor(process, Ended);\n"
                   "    Fs.close(adapted(waiting, Wrapped));\n"
                   "    Io.println(match Process.status(process) {\n"
                   "        None -> \"ended\"\n"
                   "      | Some(_) -> \"running\"\n"
                   "    });\n"
                   "    receive {\n"
                   "        Ended(Down(=reason)) -> Io.println(Io.show(reason))\n"
                   "    }\n"
                   "}\n")).

%% report Appendix E.17: an open file makes its requests one at a time, in
%% the order they came, and a request's milliseconds run while it waits
%% behind another: with the open file held and a read waiting on it, a
%% second read given 50 ms answers `Left(Timeout)` behind it, and a third
%% read's caller is killed as it waits; each is still made by the host, in
%% its turn, before a later read, the host's reads made at the offsets in
%% the order the reads were asked. A read and a `statOpen` given 0, or
%% less, answer `Left(Timeout)` at once and reach no open file (E.0 shape
%% rule 8). Written with the code
%%
%% The open file is held once it waits for its requests
%% (waits_for_requests/2). A regression test: held as soon as `open`
%% answered, it had at times not yet taken its word to go on, which its
%% mailbox counted beside the three reads
order_test() ->
    Self = self(),
    ern_helpers:tmp("ern_order_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abcd">>),
        Fs = fs(),
        1 = erlang:trace_pattern({file, pread, 3}, true, [local]),
        try
            ok = ern_rt:run_main(
                   fun() ->
                       EntryProcess = self(),
                       {'Right', File} = Fs(open)(in(Dir, "f"), 1000),
                       Pid = ern_rt:process_of(File),
                       ok = ern_waits:until(Pid,
                                            fun(Status) -> waits_for_requests(Pid, Status) end),
                       1 = erlang:trace(Pid, true, [call]),
                       true = erlang:suspend_process(Pid),
                       Waiting = ern_rt:spawn(
                                   fun() ->
                                       EntryProcess ! {first, Fs(readAt)(File, 0, 1, 60000)}
                                   end, <<"first">>),
                       ok = ern_waits:calling(ern_rt:process_of(Waiting)),
                       TimedOut = Fs(readAt)(File, 1, 1, 50),
                       Ended = ern_rt:spawn(fun() -> Fs(readAt)(File, 2, 1, 60000) end,
                                            <<"ended">>),
                       ok = ern_waits:calling(ern_rt:process_of(Ended)),
                       EndedRef = erlang:monitor(process, ern_rt:process_of(Ended)),
                       ern_rt:kill(Ended),
                       receive {'DOWN', EndedRef, process, _, _} -> ok end,
                       NoTime = [Fs(readAt)(File, 0, 1, 0), Fs(statOpen)(File, -1)],
                       {message_queue_len, Queued} = erlang:process_info(Pid, message_queue_len),
                       true = erlang:resume_process(Pid),
                       Later = Fs(readAt)(File, 3, 1, 5000),
                       First = receive {first, Read} -> Read end,
                       Offsets = [receive {trace, Pid, call, {file, pread, [_, Offset, _]}} ->
                                      Offset
                                  end || _ <- lists:seq(1, 4)],
                       Self ! {order, {First, TimedOut, NoTime, Queued, Later, Offsets}}
                   end, <<"main">>, ern_helpers:quiet())
        after
            erlang:trace_pattern({file, pread, 3}, false, [local])
        end,
        ?assertEqual({{'Right', <<"a">>}, {'Left', 'Timeout'},
                      [{'Left', 'Timeout'}, {'Left', 'Timeout'}], 3, {'Right', <<"d">>},
                      [0, 1, 2, 3]},
                     ern_waits:wait(order))
    end).

%% report Appendix E.17, E.0 shape rule 8: a wait given 0, or below, has
%% run out as it begins: `open` given no time answers `Left(Timeout)` before
%% any other answer, a path that holds U+0000 among them, the file system's
%% process asked nothing, which is held meanwhile, and nothing opened.
%% Written with the code
open_given_no_time_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ern_helpers:tmp("ern_no_time_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   System = ern_rt:system_process(fs),
                   true = erlang:suspend_process(System),
                   Opened = [Fs(open)(in(Dir, "f"), 0), Fs(open)({'Path', <<"a", 0>>}, -5)],
                   {message_queue_len, Queued} = erlang:process_info(System, message_queue_len),
                   true = erlang:resume_process(System),
                   Self ! {opened, {Opened, Queued, (Process(owned))(ern_rt:current())}}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual({[{'Left', 'Timeout'}, {'Left', 'Timeout'}], 0, []}, ern_waits:wait(opened))
    end).

%% report Appendix E.17, E.28: a path changed between a function's look at
%% it and its open, to name what the function does not work on, answers
%% `Left(NotAFile)` at once, and of `Code.hashes` and `Code.docBlocks` too:
%% a named pipe whose other end no process opens, put in the place of a
%% regular file or of nothing, a device, a socket and a directory. A copy whose destination is
%% changed so to a link to the program's own file writes that file over,
%% as the path then says, and leaves it its permission bits. Each change is
%% seen to have come in the call, by the entry the path names after it. A
%% regression test, written after the code: each function waited on the
%% pipe, holding one of the host's threads for file work, and the copy gave
%% the program's file the source's bits.
%%
%% A device whose driver refuses the open with the error an open of a pipe
%% no one reads has answers the driver's error, and a pipe that stands at
%% the path at the look is not opened. No call leaves a descriptor open, and
%% a terminal put in a file's place is not made the host's own, which leads
%% its session and has none: a regression test, since the terminal's hangup
%% then ended the program.
%%
%% The look is the test's, a library loaded before the system's in a host of
%% its own, whose `stat` answers of the entry at a path and then moves the
%% entry at the path with `.next` after it into its place, and whose `open`
%% moves the one with `.watched` after it to `.opened`. The address
%% sanitizer takes the look as its own, so the test is left out under `make
%% sanitize`
changed_behind_the_look_test_() ->
    case os:getenv("ASAN_OPTIONS") of
        false -> {timeout, 60, fun changed_behind_the_look/0};
        _ -> []
    end.

changed_behind_the_look() ->
    ern_helpers:tmp("ern_behind_", fun(Dir) ->
        %% the host asks by stat, and a library built for large files by
        %% stat64, which are one function of two names on a host of 64 bits;
        %% and so of open
        Look = ern_helpers:write(
                 Dir, "look.c",
                 "#define _GNU_SOURCE\n#include <errno.h>\n#include <fcntl.h>\n"
                 "#include <stdarg.h>\n#include <stdio.h>\n#include <sys/stat.h>\n"
                 "#include <sys/syscall.h>\n#include <unistd.h>\n"
                 "static void moved(const char *path, const char *from, const char *to)\n{\n"
                 "    char old[4096], new[4096];\n    int error = errno;\n"
                 "    snprintf(old, sizeof old, \"%s%s\", path, from);\n"
                 "    snprintf(new, sizeof new, \"%s%s\", path, to);\n"
                 "    rename(old, new);\n    errno = error;\n}\n"
                 "int stat(const char *path, struct stat *status)\n{\n"
                 "    int answer = fstatat(AT_FDCWD, path, status, 0);\n"
                 "    moved(path, \".next\", \"\");\n    return answer;\n}\n"
                 "int stat64(const char *path, struct stat64 *status)\n{\n"
                 "    int answer = fstatat64(AT_FDCWD, path, status, 0);\n"
                 "    moved(path, \".next\", \"\");\n    return answer;\n}\n"
                 "int open64(const char *path, int flags, ...)\n{\n"
                 "    va_list rest;\n    int mode;\n"
                 "    va_start(rest, flags);\n    mode = va_arg(rest, int);\n    va_end(rest);\n"
                 "    moved(path, \".watched\", \".opened\");\n"
                 "    return syscall(SYS_openat, AT_FDCWD, path, flags, mode);\n}\n"
                 "int open(const char *path, int flags, ...)\n"
                 "    __attribute__((alias(\"open64\")));\n"),
        Library = filename:join(Dir, "look.so"),
        [] = os:cmd("cc -shared -fPIC -o " ++ Library ++ " " ++ Look),
        {Terminal, Holder} = terminal(Dir),
        os:putenv("LD_PRELOAD", Library),
        {Answers, Written, Bits, Unopened, Seen, Refused, Held, Session} =
            try ern_helpers:in_a_small_host(?MODULE, changed_behind_the_look, [Dir, Terminal])
            after os:unsetenv("LD_PRELOAD")
            end,
        ok = hung_up(Holder),
        NotAFile = {'Left', 'NotAFile'},
        ?assertEqual([], [Case || {_, Answered} = Case <- Answers,
                                  Answered =/= {changed, NotAFile}]),
        ?assertEqual(25, length(Answers)),
        ?assertEqual({{changed, {'Right', 'Unit'}}, 8#600}, {Written, Bits}),
        ?assertEqual(lists:duplicate(9, {watched, NotAFile}), Unopened),
        ?assertEqual({opened, {'Right', <<"abc">>}}, Seen),
        ?assertEqual({'Left', {'Other', <<"no such device or address">>}}, Refused),
        ?assertEqual([], Held),
        ?assertEqual({leads, no_terminal}, Session)
    end).

%% Each function's answer for a path changed behind its look, by its name,
%% what the path named before and what it names after, and whether it was
%% changed; the answer of a copy onto a path changed to a link, and the
%% bits of the file it leads to; each function's answer for a named pipe,
%% and whether it opened it, and a read's of a file; the answer of an append
%% to the terminal of a host that has none; the paths under Dir and the
%% terminals the host's descriptors name; and what the host is to its
%% session, and whether it has a terminal.
-spec changed_behind_the_look(file:filename(), file:filename()) -> tuple().
changed_behind_the_look(Dir, Terminal) ->
    Self = self(),
    Fs = fs(),
    Source = in(Dir, "source"),
    ok = file:write_file(filename:join(Dir, "source"), <<"abc">>),
    ok = file:change_mode(filename:join(Dir, "source"), 8#644),
    Key = filename:join(Dir, "key"),
    ok = file:write_file(Key, <<"secret">>),
    ok = file:change_mode(Key, 8#600),
    Readers = [{open, fun(Path) -> Fs(open)(Path, 5000) end},
               {read, fun(Path) -> Fs(read)(Path, 5000) end},
               {copy_from, fun(Path) -> Fs(copy)(Path, in(Dir, "copied"), 5000) end},
               {sync, fun(Path) -> Fs(sync)(Path, 5000) end},
               {hashes, fun ern_code:hashes/1},
               {doc_blocks, fun ern_code:doc_blocks/1}],
    Calls = [{write, fun(Path) -> Fs(write)(Path, <<"x">>, 5000) end},
             {append, fun(Path) -> Fs(append)(Path, <<"x">>, 5000) end},
             {copy_to, fun(Path) -> Fs(copy)(Source, Path, 5000) end} | Readers],
    Call = fun(Name) -> element(2, lists:keyfind(Name, 1, Calls)) end,
    Cases = [{Name, file, pipe} || {Name, _} <- Calls]
            ++ [{Name, nothing, pipe} || Name <- [write, append, copy_to]]
            ++ [{Name, nothing, directory} || Name <- [write, append, copy_to]]
            ++ [{Name, file, Kind} || Name <- [read, write], Kind <- [device, socket]]
            ++ [{Name, file, {link, Terminal}} || {Name, _} <- Readers],
    ok = ern_rt:run_main(
           fun() ->
               Self ! {answers,
                       {[{Case, changed(Dir, Case, Call(element(1, Case)))} || Case <- Cases],
                        changed(Dir, {copy_to, nothing, {link, Key}}, Call(copy_to)),
                        [watched(Dir, Name, pipe, Function) || {Name, Function} <- Calls],
                        watched(Dir, read, file, Call(read)),
                        Fs(append)({'Path', <<"/dev/tty">>}, <<"x">>, 5000)}}
           end, <<"main">>, ern_helpers:quiet()),
    {Answers, Written, Unopened, Seen, Refused} = ern_waits:wait(answers),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Key),
    Held = [Path || Path <- named_by_descriptors(),
                    lists:prefix(Dir, Path) orelse Path =:= Terminal],
    {Answers, Written, Mode band 8#7777, Unopened, Seen, Refused, Held, session()}.

%% What Call answers for a path that names Before when it looks and After
%% when it opens, and whether the entry was changed in the call.
changed(Dir, {Function, Before, After}, Call) ->
    Named = case After of
                {link, Target} -> filename:basename(Target);
                _ -> After
            end,
    Name = lists:concat([Function, "_", Before, "_", Named]),
    Path = filename:join(Dir, Name),
    Next = Path ++ ".next",
    made(Path, Before),
    made(Next, After),
    Answer = Call(in(Dir, Name)),
    {case file:read_link_info(Next) of
         {error, enoent} -> changed;
         _ -> unchanged
     end, Answer}.

%% What Call answers for a path that names Kind, and whether it opened it.
watched(Dir, Function, Kind, Call) ->
    Name = lists:concat([Function, "_", Kind]),
    Path = filename:join(Dir, Name),
    made(Path, Kind),
    made(Path ++ ".watched", file),
    Answer = Call(in(Dir, Name)),
    {case file:read_link_info(Path ++ ".watched") of
         {error, enoent} -> opened;
         _ -> watched
     end, Answer}.

%% An entry of the kind at the path.
made(_Path, nothing) -> ok;
made(Path, file) -> ok = file:write_file(Path, <<"abc">>);
made(Path, pipe) -> [] = os:cmd("mkfifo " ++ Path), ok;
made(Path, directory) -> ok = file:make_dir(Path);
made(Path, socket) ->
    {ok, Socket} = socket:open(local, stream),
    ok = socket:bind(Socket, #{family => local, path => Path}),
    ok = socket:close(Socket);
made(Path, device) -> made(Path, {link, "/dev/zero"});
made(Path, {link, Target}) -> ok = file:make_symlink(Target, Path).

%% Whether the host leads its session, and whether it has a terminal: the
%% fourth and the fifth field after the name in the kernel's line of it.
session() ->
    {ok, Line} = file:read_file("/proc/self/stat"),
    [_, After] = binary:split(Line, <<") ">>),
    [_, _, _, Session, Terminal | _] = binary:split(After, <<" ">>, [global]),
    {case binary_to_list(Session) =:= os:getpid() of
         true -> leads;
         false -> follows
     end,
     case Terminal of
         <<"0">> -> no_terminal;
         _ -> Terminal
     end}.

%% A terminal whose other end no one reads, by its path, and the program
%% that holds that end until hung_up/1.
terminal(Dir) ->
    Holder = ern_helpers:write(
               Dir, "terminal.c",
               "#define _XOPEN_SOURCE 700\n#include <fcntl.h>\n#include <stdio.h>\n"
               "#include <stdlib.h>\n#include <unistd.h>\n"
               "int main(void)\n{\n"
               "    int fd = posix_openpt(O_RDWR | O_NOCTTY);\n    char byte;\n"
               "    if (fd < 0 || grantpt(fd) < 0 || unlockpt(fd) < 0)\n        return 1;\n"
               "    printf(\"%s\\n\", ptsname(fd));\n    fflush(stdout);\n"
               "    return read(0, &byte, 1) == 1 ? 0 : 1;\n}\n"),
    Program = filename:join(Dir, "terminal"),
    [] = os:cmd("cc -o " ++ Program ++ " " ++ Holder),
    Port = erlang:open_port({spawn_executable, Program}, [{line, 4096}, exit_status]),
    receive {Port, {data, {eol, Path}}} -> {Path, Port} end.

hung_up(Holder) ->
    true = erlang:port_command(Holder, <<"x">>),
    receive {Holder, {exit_status, 0}} -> ok end.

%% report Appendix E.17: an append to a terminal that has no room for all
%% the bytes takes those it has room for and answers `Left(Other("resource
%% temporarily unavailable"))`, and a read of a file of the kernel's that
%% has nothing to give yet answers the same, `read`, `readAt` and
%% `Code.hashes`. The file is Linux's AppArmor's, which any user may read
%% and which gives its number once and then waits for the next, and it is
%% left out where the kernel has none. A regression test: each waited,
%% holding one of the host's threads for file work, so that ten stopped
%% every other function of `Fs`
nothing_waited_for_test_() ->
    case os:type() of
        {unix, linux} -> {timeout, 60, fun nothing_waited_for/0};
        _ -> []
    end.

nothing_waited_for() ->
    Self = self(),
    News = "/sys/kernel/security/apparmor/revision",
    HasNews = filelib:is_regular(News),
    ern_helpers:tmp("ern_waited_", fun(Dir) ->
        {Terminal, Holder} = terminal(Dir),
        ok = file:make_symlink(Terminal, filename:join(Dir, "log")),
        ok = file:make_symlink(News, filename:join(Dir, "news")),
        Fs = fs(),
        ok = ern_rt:run_main(
               fun() ->
                   Appended = [Fs(append)(in(Dir, "log"), Bytes, 5000)
                               || Bytes <- [<<"x">>, binary:copy(<<"x">>, 1000000)]],
                   Read = [begin
                               {'Right', File} = Fs(open)(in(Dir, "news"), 5000),
                               [Fs(read)(in(Dir, "news"), 5000), Fs(readAt)(File, 0, 9, 5000),
                                ern_code:hashes(in(Dir, "news"))]
                           end || HasNews],
                   Self ! {answered, {Appended, Read}}
               end, <<"main">>, ern_helpers:quiet()),
        ok = hung_up(Holder),
        Unavailable = {'Left', {'Other', <<"resource temporarily unavailable">>}},
        {Appended, Read} = ern_waits:wait(answered),
        ?assertEqual([{'Right', 'Unit'}, Unavailable], Appended),
        ?assertEqual([lists:duplicate(3, Unavailable) || HasNews], Read)
    end).

%% report Appendix E.17: `write` over a regular file that takes no seek, as
%% one of some file systems of FUSE's and of the kernel's takes none, leaves
%% the new bytes alone, and `append` and `read` work on it as on any other.
%% The file takes none by a library loaded before the system's in a host of
%% its own, and the test is left out under `make sanitize`, as
%% changed_behind_the_look_test_/0 is. A regression test: a write emptied
%% the file by the host's cut, which seeks first, and answered
%% `Left(Other("invalid seek"))`
takes_no_seek_test_() ->
    case os:getenv("ASAN_OPTIONS") of
        false -> {timeout, 60, fun takes_no_seek/0};
        _ -> []
    end.

takes_no_seek() ->
    ern_helpers:tmp("ern_no_seek_", fun(Dir) ->
        Seek = ern_helpers:write(
                 Dir, "seek.c",
                 "#define _GNU_SOURCE\n#include <errno.h>\n#include <stdio.h>\n"
                 "#include <string.h>\n#include <sys/syscall.h>\n#include <unistd.h>\n"
                 "off64_t lseek64(int fd, off64_t offset, int whence)\n{\n"
                 "    char name[64], path[4096];\n    ssize_t size;\n"
                 "    snprintf(name, sizeof name, \"/proc/self/fd/%d\", fd);\n"
                 "    size = readlink(name, path, sizeof path);\n"
                 "    if (size > 8 && memcmp(path + size - 8, \"seekless\", 8) == 0) {\n"
                 "        errno = ESPIPE;\n        return -1;\n    }\n"
                 "    return syscall(SYS_lseek, fd, offset, whence);\n}\n"
                 "off_t lseek(int fd, off_t offset, int whence)\n"
                 "    __attribute__((alias(\"lseek64\")));\n"),
        Library = filename:join(Dir, "seek.so"),
        [] = os:cmd("cc -shared -fPIC -o " ++ Library ++ " " ++ Seek),
        os:putenv("LD_PRELOAD", Library),
        Answered = try ern_helpers:in_a_small_host(?MODULE, takes_no_seek, [Dir])
                   after os:unsetenv("LD_PRELOAD")
                   end,
        ?assertEqual({{error, espipe}, {'Right', 'Unit'}, {'Right', 'Unit'},
                      {'Right', <<"newer">>}}, Answered)
    end).

%% What the host answers a seek in the file, and what a write over it, an
%% append to it and a read of it answer.
-spec takes_no_seek(file:filename()) -> tuple().
takes_no_seek(Dir) ->
    Self = self(),
    Fs = fs(),
    Path = in(Dir, "seekless"),
    Name = filename:join(Dir, "seekless"),
    ok = file:write_file(Name, <<"the old bytes">>),
    {ok, File} = file:open(Name, [read, raw]),
    Sought = file:position(File, 1),
    ok = file:close(File),
    ok = ern_rt:run_main(
           fun() ->
               Self ! {answered, {Sought, Fs(write)(Path, <<"new">>, 5000),
                                  Fs(append)(Path, <<"er">>, 5000), Fs(read)(Path, 5000)}}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(answered).

%% report Appendix E.17: a file that states no size is read whole, though it
%% is longer than the first piece the runtime asks the host for. The file is
%% Linux's list of its kernel's symbols, some 15 MB, and is left out where
%% the kernel has none. Written after the code
no_size_stated_test_() ->
    Symbols = "/proc/kallsyms",
    case file:read_file_info(Symbols) of
        {ok, #file_info{size = 0}} -> {timeout, 60, fun() -> no_size_stated(Symbols) end};
        _ -> []
    end.

no_size_stated(Symbols) ->
    Self = self(),
    Fs = fs(),
    Size = list_to_integer(string:trim(os:cmd("cat " ++ Symbols ++ " | wc -c"))),
    ?assert(Size > 1 bsl 20),
    ok = ern_rt:run_main(
           fun() ->
               {'Right', Bytes} = Fs(read)({'Path', list_to_binary(Symbols)}, 30000),
               Self ! {read, byte_size(Bytes)}
           end, <<"main">>, ern_helpers:quiet()),
    ?assertEqual(Size, ern_waits:wait(read)).

%% report Appendix E.28: `Code.hashes` and `Code.docBlocks` open their file
%% in a process that is not the caller's, so that a kill of the caller, which
%% any process may make, leaves no file open. A regression test: a kill
%% between the open and the host's file left the descriptor until the host
%% ended. Written after the code
compiled_read_apart_test() ->
    Self = self(),
    ern_helpers:tmp("ern_apart_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "f"), <<"abc">>),
        {module, _} = code:ensure_loaded(ern_fs_open),
        1 = erlang:trace_pattern({ern_fs_open, opened, 3}, true, [local]),
        ok = ern_rt:run_main(
               fun() ->
                   Caller = ern_rt:current(),
                   Tracer = erlang:spawn(fun() -> opened_by(Caller, Self, []) end),
                   1 = erlang:trace(Caller, true, [call, set_on_spawn, {tracer, Tracer}]),
                   Answers = [ern_code:hashes(in(Dir, "f")), ern_code:doc_blocks(in(Dir, "f"))],
                   _ = erlang:trace(Caller, false, [all]),
                   Delivered = erlang:trace_delivered(all),
                   receive {trace_delivered, all, Delivered} -> ok end,
                   Tracer ! told,
                   Self ! {answered, Answers}
               end, <<"main">>, ern_helpers:quiet()),
        1 = erlang:trace_pattern({ern_fs_open, opened, 3}, false, [local]),
        ?assertEqual(lists:duplicate(2, {'Left', 'Invalid'}), ern_waits:wait(answered)),
        ?assertEqual([apart, apart], ern_waits:wait(opened_by))
    end).

%% Tells Self, once told to, who made each call the trace shows: the caller,
%% or a process apart from it.
opened_by(Caller, Self, Seen) ->
    receive
        {trace, Caller, call, _} -> opened_by(Caller, Self, [caller | Seen]);
        {trace, _, call, _} -> opened_by(Caller, Self, [apart | Seen]);
        told -> Self ! {opened_by, Seen}
    end.

%% report Appendix E.17: a file that another process holds a lease on,
%% which the open breaks, answers `Left(Other("resource temporarily
%% unavailable"))` and is not waited for, by each function that opens a
%% file; and once the lease is let go it is read. So do `Code.hashes` and
%% `Code.docBlocks` (Appendix E.28), and `Tcp.connectTls` of its file of
%% certificates, `Left(BadFile(text))` (Appendix E.18). Linux's alone. A
%% regression test: each open waited until the lease was given up, holding
%% one of the host's threads for file work, and `connectTls` past its
%% milliseconds
leased_file_test_() ->
    case os:type() of
        {unix, linux} -> {timeout, 60, fun leased_file/0};
        _ -> []
    end.

leased_file() ->
    Self = self(),
    ern_helpers:tmp("ern_leased_", fun(Dir) ->
        ok = file:write_file(filename:join(Dir, "leased"), <<"abc">>),
        ok = file:write_file(filename:join(Dir, "free"), <<"abc">>),
        Holder = ern_helpers:write(
                   Dir, "hold.c",
                   "#define _GNU_SOURCE\n#include <fcntl.h>\n#include <signal.h>\n"
                   "#include <unistd.h>\n"
                   "int main(int argc, char **argv)\n{\n"
                   "    int fd = argc == 2 ? open(argv[1], O_RDWR) : -1;\n    char byte;\n"
                   "    signal(SIGIO, SIG_IGN);\n"
                   "    if (fd < 0 || fcntl(fd, F_SETLEASE, F_WRLCK) < 0)\n        return 1;\n"
                   "    if (write(1, \"h\", 1) != 1)\n        return 1;\n"
                   "    return read(0, &byte, 1) == 1 ? 0 : 1;\n}\n"),
        Program = filename:join(Dir, "hold"),
        [] = os:cmd("cc -o " ++ Program ++ " " ++ Holder),
        Port = erlang:open_port({spawn_executable, Program},
                                [{args, [filename:join(Dir, "leased")]}, binary, exit_status]),
        receive {Port, {data, <<"h">>}} -> ok end,
        Fs = fs(),
        Leased = in(Dir, "leased"),
        Free = in(Dir, "free"),
        ok = ern_rt:run_main(
               fun() ->
                   Self ! {answered, [Fs(open)(Leased, 5000), Fs(read)(Leased, 5000),
                                      Fs(write)(Leased, <<"x">>, 5000),
                                      Fs(append)(Leased, <<"x">>, 5000),
                                      Fs(copy)(Leased, Free, 5000), Fs(copy)(Free, Leased, 5000),
                                      Fs(sync)(Leased, 5000), ern_code:hashes(Leased),
                                      ern_code:doc_blocks(Leased)]},
                   Self ! {connected, connect_tls(Leased)}
               end, <<"main">>, ern_helpers:quiet()),
        true = erlang:port_command(Port, <<"x">>),
        receive {Port, {exit_status, Status}} -> ?assertEqual(0, Status) end,
        ok = ern_rt:run_main(fun() -> Self ! {let_go, Fs(read)(Leased, 5000)} end,
                             <<"main">>, ern_helpers:quiet()),
        Unavailable = {'Left', {'Other', <<"resource temporarily unavailable">>}},
        ?assertEqual(lists:duplicate(9, Unavailable), ern_waits:wait(answered)),
        {'Left', {'BadFile', Text}} = ern_waits:wait(connected),
        ?assertMatch([_, <<"resource temporarily unavailable">>],
                     binary:split(Text, <<"leased: ">>)),
        ?assertEqual({'Right', <<"abc">>}, ern_waits:wait(let_go))
    end).

%% What a connect over TLS answers that checks the far end against the file
%% at Path.
connect_tls(Path) ->
    Owner = self(),
    ern_rt:call_forever(ern_rt:system_process(tcp),
                        fun(Reply) ->
                            {'ConnectTls', <<"127.0.0.1">>, 1, {'Verified', Path}, 5000, Owner,
                             Reply}
                        end).

%% report Appendix E.17: an `open` that answered `Left(Timeout)` holds
%% nothing. Every one of the host's schedulers of file work is held in a
%% read of a named pipe, so that the open file's process cannot open the
%% file before the open's 50 ms pass, and the open answers `Left(Timeout)`.
%% Once the pipes are written that process opens the file, closes it and
%% ends, owned by no one, and the host holds no descriptor of the file. The
%% functions the wait calls are found and loaded before, since the host
%% lists a directory and loads a module through the same schedulers.
%% Written with the code
open_timed_out_holds_nothing_test() ->
    Self = self(),
    Owned = ern_named:function('ern@process', owned),
    Open = ern_named:function('ern@fs', open),
    ern_helpers:tmp("ern_timed_out_", fun(Dir) ->
        Plain = filename:join(Dir, "f"),
        ok = file:write_file(Plain, <<"abc">>),
        Pipes = [filename:join(Dir, "pipe" ++ integer_to_list(N))
                 || N <- lists:seq(1, erlang:system_info(dirty_io_schedulers))],
        [] = os:cmd("mkfifo " ++ lists:join(" ", Pipes)),
        ok = ern_rt:run_main(
               fun() ->
                   {'Left', 'NotFound'} = Open(in(Dir, "free"), 1000),
                   _ = Owned(ern_rt:current()),
                   _ = ern_waits:ended([]),
                   Readers = [held_in_a_read(Pipe) || Pipe <- Pipes],
                   Opened = Open(in(Dir, "f"), 50),
                   {links, Linked} =
                       erlang:process_info(ern_rt:system_process(fs), links),
                   Held = [Pid || Pid <- Linked, erlang:is_process_alive(Pid)],
                   Kept = Owned(ern_rt:current()),
                   _ = os:cmd(lists:append(["printf x > " ++ Pipe ++ ";" || Pipe <- Pipes])),
                   ok = ern_waits:ended(Readers),
                   ok = ern_waits:ended(Held),
                   Self ! {opened, {Opened, length(Held), Kept, descriptors(Plain)}}
               end, <<"main">>, ern_helpers:quiet()),
        ?assertEqual({{'Left', 'Timeout'}, 1, [], 0}, ern_waits:wait(opened))
    end).

%% A process that reads the named pipe at Path, once it holds one of the
%% host's schedulers of file work in the read, which the host traces as
%% the read runs there.
held_in_a_read(Path) ->
    Reader = erlang:spawn(fun() ->
                              receive go -> ok end,
                              {ok, Pipe} = file:open(Path, [read, write, raw, binary]),
                              {ok, _} = file:read(Pipe, 1)
                          end),
    1 = erlang:trace(Reader, true, [running]),
    Reader ! go,
    receive {trace, Reader, in, {prim_file, read_nif, 2}} -> ok end,
    _ = erlang:trace(Reader, false, [running]),
    ern_waits:flushed(Reader),
    Reader.

%% How many of the host's descriptors name the file at Path.
descriptors(Path) ->
    length([Path || Named <- named_by_descriptors(), Named =:= Path]).

%% What each of the host's descriptors names, by its path.
named_by_descriptors() ->
    {ok, Names} = file:list_dir("/proc/self/fd"),
    [Path || Name <- Names, {ok, Path} <- [file:read_link("/proc/self/fd/" ++ Name)]].

fs() ->
    ern_named:functions('ern@fs').

%% The Path of Name under Dir.
in(Dir, Name) ->
    {'Path', unicode:characters_to_binary(filename:join(Dir, Name))}.
