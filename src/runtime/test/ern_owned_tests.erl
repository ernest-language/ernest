%% Report Appendix E.21, §6.9: a process started with `Process.spawnOwned`
%% is killed once the process that called it has ended and where that
%% process restarts, and nothing is kept of one that has ended. The site
%% in a shell's input and what the session says of one are
%% ern_shell_tests', the mailbox type ern_typecheck_tests', and an owner
%% kept for an address of another node's process ern_nodes_tests'.
-module(ern_owned_tests).

-export([at_a_full_table/0]).

-include_lib("eunit/include/eunit.hrl").

%% The rounds of a test whose steps the host may interleave otherwise at
%% each, and the owned processes of one owner that ends.
-define(ROUNDS, 50).
-define(MANY, 100000).

%% report Appendix E.21, §6.9: an owner that returns, one that faults and
%% one that is killed each end the process it started with
%% `Process.spawnOwned`, whose monitors are told `Killed`, and with it what
%% that process owns, a listener and a process of its own. The owner's own
%% fault is the only one reported
owner_ends_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Began(List(Process)) | Ended(Down)\n"
        "fn idle() : Unit receiving Int = receive { _ -> Unit }\n"
        "fn helper(main : Address(Msg)) : Unit receiving Int = {\n"
        "    let child = Process.spawnOwned(idle);\n"
        "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
        "        Right(listener) -> send(main, Began([Process.current(),"
        " Process.fromAddress(child),\n"
        "                                             Process.fromAddress(listener)]))\n"
        "      | Left(failure) -> fault(Io.show(failure))\n"
        "    };\n"
        "    idle()\n"
        "}\n"
        "fn owner(main : Address(Msg), ends : () -> Unit) : Unit receiving Int = {\n"
        "    let _ = Process.spawnOwned(fn() = helper(main));\n"
        "    receive { _ -> ends() }\n"
        "}\n"
        "fn reason() : Option(Reason) receiving Msg =\n"
        "    receive { Ended(down) -> Some(down.reason) | Began(_) -> None }\n"
        "fn told(ends : () -> Unit) : Unit receiving Msg = {\n"
        "    let main = self();\n"
        "    let started = spawn(fn() = owner(main, ends));\n"
        "    receive {\n"
        "        Began(processes) -> {\n"
        "            List.forEach(processes, fn(process) = monitor(process, Ended));\n"
        "            send(started, 1);\n"
        "            Io.println(Io.show(List.map(processes, fn(_) = reason())))\n"
        "        }\n"
        "      | Ended(_) -> Unit\n"
        "    }\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    told(fn() = Unit);\n"
        "    told(fn() = fault(\"boom\"));\n"
        "    told(fn() = kill(Process.current()))\n"
        "}\n",
        #{faults => ern_helpers:reporter(), stderr => fun(_) -> ok end}),
    ?assertEqual(binary:copy(<<"[Some(Killed), Some(Killed), Some(Killed)]\n">>, 3), Output),
    ?assertEqual([<<"boom">>], reported_causes()).

%% report Appendix E.21, §6.6, §6.9: the processes of one owner are killed
%% together at its end, so that one waiting in a call of another is killed
%% too, and faults with `callee was killed` at none of many rounds, many
%% others started between the two
owned_processes_end_together_test() ->
    run(fun() ->
            [begin
                 {Owner, Caller} = owning_callee_and_caller(),
                 Helpers = ern_rt:owned(Owner),
                 ok = ern_waits:calling(Caller),
                 ern_rt:kill(Owner),
                 ok = ern_waits:ended(Helpers)
             end || _ <- lists:seq(1, ?ROUNDS)]
        end),
    ?assertEqual([], reported_causes()).

%% A process, and the last of those it owns, which waits in a call of the
%% first, which never answers.
owning_callee_and_caller() ->
    EntryProcess = self(),
    Owner = ern_rt:spawn(fun() ->
                             Callee = helper(fun idle/0),
                             [helper(fun idle/0) || _ <- lists:seq(1, 300)],
                             EntryProcess ! {caller, helper(fun() -> calling(Callee) end)},
                             idle()
                         end, <<"owner">>),
    {Owner, ern_waits:wait(caller)}.

%% report Appendix E.21, §8.5, §8.6: what the entry process owns ends as
%% the program ends, and no fault is reported
program_ends_test() ->
    Self = self(),
    run(fun() -> Self ! {helper, helper(fun idle/0)} end),
    ?assertEqual({false, []}, {erlang:is_process_alive(ern_waits:wait(helper)),
                               reported_causes()}).

%% report Appendix E.21, §6.9: an owned process that ends first, by a
%% return and by a fault, does nothing to its owner, which lives, gets no
%% message and owns it no more. The fault is reported at the site where
%% `spawnOwned` is written, which the `Down` and `Process.status` name too,
%% where `spawnOwned` is called and where it is named as a value.
%% `Process.owned` lists the process from its start to its end, and
%% `Process.live` with it. A `monitor` made once it has ended answers
%% `Unknown` (report §6.8)
helper_ends_first_test() ->
    {ok, Output} = ern_program:run(['M'],
        "type Msg = Ended(Down)\n"
        "fn helper(ends : () -> Unit) : Unit receiving Int = receive { _ -> ends() }\n"
        "fn sites() : List(String) =\n"
        "    List.sort(List.filterMap(Process.owned(Process.current()), fn(process) =\n"
        "        Option.map(Process.status(process), fn(status) = status.site)))\n"
        "fn ended(started : Address(Int)) : Unit receiving Msg = {\n"
        "    let process = Process.fromAddress(started);\n"
        "    Io.println(Io.show(List.contains(Process.live(), process)));\n"
        "    monitor(process, Ended);\n"
        "    send(started, 1);\n"
        "    receive { Ended(down) -> Io.println(Io.show(#(down.reason, down.site))) };\n"
        "    monitor(process, Ended);\n"
        "    receive { Ended(down) -> Io.println(Io.show(down.reason)) };\n"
        "    Io.println(Io.show(#(sites(), Option.map(Process.status(Process.current()),\n"
        "                                             fn(status) = status.queued))))\n"
        "}\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    Io.println(Io.show(sites()));\n"
        "    let returning = Process.spawnOwned(fn() = helper(fn() = Unit));\n"
        "    let faulting = List.map([fn() = helper(fn() = fault(\"boom\"))],"
        " Process.spawnOwned);\n"
        "    Io.println(Io.show(sites()));\n"
        "    ended(returning);\n"
        "    List.forEach(faulting, ended)\n"
        "}\n",
        #{faults => ern_helpers:reporter(), stderr => fun(_) -> ok end}),
    ?assertEqual(<<"[]\n"
                   "[\"M.main:19\", \"M.main:20\"]\n"
                   "true\n#(Returned, \"M.main:19\")\nUnknown\n#([\"M.main:20\"], Some(0))\n"
                   "true\n#(Fault(\"boom\"), \"M.main:20\")\nUnknown\n#([], Some(0))\n">>, Output),
    ?assertMatch([{'FaultReport', _, <<"M.main:20">>, <<"boom">>, _, _, _, _, _, _}],
                 ern_helpers:reported()).

%% report Appendix E.21: `Process.owned` lists no process that has ended,
%% also before the runtime's reaper has taken its end
ended_helper_is_not_listed_test() ->
    Self = self(),
    run(fun() ->
            Helper = helper(fun idle/0),
            Listed = ern_rt:owned(erlang:self()) =:= [Helper],
            Reaper = ern_rt:launch_reaper(),
            true = erlang:suspend_process(Reaper),
            ern_rt:kill(Helper),
            ok = ern_waits:ended([Helper]),
            Self ! {listed, {Listed, ern_rt:owned(erlang:self())}},
            erlang:resume_process(Reaper)
        end),
    ?assertEqual({true, []}, ern_waits:wait(listed)).

%% report Appendix E.21, §11.2, §11.8: an owned process is of its owner's
%% chain, as a process the owner spawns is, so that a case's or a session's
%% end and its faults find it
owned_process_is_of_its_owners_chain_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Root = ern_rt:spawn_root(fun() ->
                                         EntryProcess ! {helper, helper(fun idle/0)},
                                         idle()
                                     end, <<"root">>),
            Self ! {roots, {Root, ern_rt:root_of(ern_waits:wait(helper))}}
        end),
    {Root, Of} = ern_waits:wait(roots),
    ?assertEqual(Root, Of).

%% report §6.9, Appendix E.21: a restart ends what the old run started with
%% `Process.spawnOwned`, by a fault and as a supervisor asks for one, at
%% each of many: at the new run's first line it has ended, killed, and
%% `Process.owned` lists what the process started before it entered the
%% restarting function, which lives on, and nothing else
restart_ends_what_the_run_started_test_() ->
    [{timeout, 60, fun() -> ?assertEqual({Way, lists:duplicate(?ROUNDS, {[before], 'Killed'})},
                                         {Way, restarted_again(Wait, Restart)})
                   end}
     || {Way, Wait, Restart} <-
            [{fault, fun crashing/0, fun(Pid) -> Pid ! boom, ok end},
             {asked, fun idle/0, fun(Pid) -> true = ern_rt:ask_restart(Pid), ok end}]].

%% Each round's restart by Restart of a process that starts one before its
%% restarting function and one in each run, which then waits by Wait: what
%% it owned at the new run's first line, by when it was started, and how
%% the old run's ended.
restarted_again(Wait, Restart) ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Pid = ern_rt:spawn(fun() ->
                                   Before = helper(fun idle/0),
                                   Run = fun() ->
                                             Owned = ern_rt:owned(erlang:self()),
                                             EntryProcess ! {run, {Before, Owned,
                                                                   helper(fun idle/0)}},
                                             Wait()
                                         end,
                                   (ern_rt:restarting('Unlimited', Run))()
                               end, <<"owner">>),
            {Before, [Before], First} = ern_waits:wait(run),
            Self ! {rounds, restarted_rounds(Pid, Restart, First, ?ROUNDS)}
        end),
    ern_waits:wait(rounds).

restarted_rounds(_, _, _, 0) ->
    [];
restarted_rounds(Pid, Restart, Old, Left) ->
    watched(Old),
    ok = Restart(Pid),
    {Before, Owned, New} = ern_waits:wait(run),
    [{[case Process of
           Before -> before;
           Old -> old;
           _ -> other
       end || Process <- Owned], reason()}
     | restarted_rounds(Pid, Restart, New, Left - 1)].

%% report §6.9, Appendix E.21: the mailbox a restart empties is emptied once
%% what the old run started has ended, so that the new run takes nothing it
%% sent. The launch's killer is held until the process the old run started
%% has sent its owner a message, the restart under way
restart_takes_nothing_of_the_old_helper_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Run = fun() ->
                      Owner = erlang:self(),
                      {message_queue_len, Queued} = erlang:process_info(Owner, message_queue_len),
                      Helper = helper(fun() -> receive go -> Owner ! late end, idle() end),
                      EntryProcess ! {run, {Queued, Helper}},
                      idle()
                  end,
            Owner = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"owner">>),
            {0, Helper} = ern_waits:wait(run),
            Killer = ern_helpers:killer(),
            true = erlang:suspend_process(Killer),
            ok = ern_waits:sent(Owner, Killer, fun() -> ern_rt:ask_restart(Owner) end),
            ok = ern_waits:sent(Helper, Owner, fun() -> Helper ! go end),
            true = erlang:resume_process(Killer),
            {Queued, _} = ern_waits:wait(run),
            Self ! {queued, Queued}
        end),
    ?assertEqual(0, ern_waits:wait(queued)).

%% report §6.9, Appendix E.21: with one restarting function inside
%% another, a restart of the inner one ends what its own run started and
%% leaves what the outer one's run did, and a restart of the outer one ends
%% what both runs started
nested_restarts_end_their_own_runs_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Told = fun(Run) -> EntryProcess ! {run, {Run, ern_rt:owned(erlang:self())}} end,
            Inner = fun() -> Told(inner), helper(fun idle/0), crashing() end,
            Outer = fun() ->
                        Told(outer),
                        helper(fun idle/0),
                        (ern_rt:restarting({'RestartLimit', 1, 60000}, Inner))()
                    end,
            Pid = ern_rt:spawn(fun() ->
                                   helper(fun idle/0),
                                   (ern_rt:restarting('Unlimited', Outer))()
                               end, <<"owner">>),
            Runs = [ern_waits:wait(run) || _ <- [outer, inner]],
            Pid ! boom,
            InnerAgain = ern_waits:wait(run),
            Pid ! boom,
            OuterAgain = [ern_waits:wait(run) || _ <- [outer, inner]],
            Self ! {runs, Runs ++ [InnerAgain | OuterAgain]}
        end),
    [{outer, [Before]}, {inner, First}, {inner, Second}, {outer, Third}, {inner, Fourth}] =
        ern_waits:wait(runs),
    ?assertEqual({First, [Before]}, {Second, Third}),
    ?assertMatch({2, true, 2, []}, {length(First), lists:member(Before, First),
                                    length(Fourth), (Fourth -- [Before]) -- (Fourth -- First)}).

%% report §6.9, Appendix E.21: an owned process that is itself `restarting`
%% ends at its owner's end, and runs its function once
restarting_helper_ends_with_its_owner_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Run = fun() -> EntryProcess ! {run, erlang:self()}, idle() end,
            Owner = owning(ern_rt:restarting('Unlimited', Run)),
            Helper = ern_waits:wait(run),
            watched(Helper),
            ern_rt:kill(Owner),
            Reason = reason(),
            Self ! {ended, {Reason, ern_helpers:taken(run)}}
        end),
    ?assertEqual({'Killed', []}, ern_waits:wait(ended)).

%% report §6.9, Appendix E.21: what a monitor's wrap starts is its
%% recipient's, whose `Process.owned` lists it and with whose end it ends;
%% where the recipient restarts as the wrap runs on, it has ended when the
%% new run begins
wrap_starts_for_its_recipient_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Wrap = fun(_) ->
                       EntryProcess ! {wrap, helper(fun idle/0)},
                       receive go -> wrapped end
                   end,
            Run = fun() ->
                      Owned = ern_rt:owned(erlang:self()),
                      EntryProcess ! {run, Owned},
                      ern_rt:monitor(ended_process(), Wrap),
                      idle()
                  end,
            Owner = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"owner">>),
            First = ern_waits:wait(run),
            Old = ern_waits:wait(wrap),
            Listed = ern_rt:owned(Owner) =:= [Old],
            watched(Old),
            true = ern_rt:ask_restart(Owner),
            Second = ern_waits:wait(run),
            Restarted = {erlang:is_process_alive(Old), reason()},
            New = ern_waits:wait(wrap),
            watched(New),
            ern_rt:kill(Owner),
            Self ! {wrapped, {First, Listed, Second, Restarted, reason()}}
        end),
    ?assertEqual({[], true, [], {false, 'Killed'}, 'Killed'}, ern_waits:wait(wrapped)).

%% report §6.9, Appendix E.21: a process a wrap has asked for as its
%% recipient restarts, and that starts before the runtime's reaper has
%% taken the restart, is the old run's and has ended when the new run
%% begins. The recipient is held once the clock has taken the restart,
%% which ends the deliveries under way, until the wrap of one begun after
%% has asked the reaper, held in its turn until the recipient asks it
wrap_starts_as_its_recipient_restarts_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Reaper = ern_rt:launch_reaper(),
            Clock = ern_rt:system_process(clock),
            Watched = ern_rt:spawn(fun idle/0, <<"watched">>),
            Wrap = fun(_) ->
                       EntryProcess ! {wrap, erlang:self()},
                       receive go -> {helper, helper(fun idle/0)} end
                   end,
            Run = fun() ->
                      EntryProcess ! {run, ern_rt:owned(erlang:self())},
                      ern_rt:start_cause() =:= 'First' andalso ern_rt:monitor(Watched, Wrap),
                      idle()
                  end,
            Owner = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"owner">>),
            [] = ern_waits:wait(run),
            ok = ern_waits:waiting(Owner),
            true = erlang:suspend_process(Clock),
            ok = ern_waits:sent(Owner, Clock, fun() -> ern_rt:ask_restart(Owner) end),
            true = erlang:suspend_process(Owner),
            ok = ern_waits:sent(Clock, Owner, fun() -> erlang:resume_process(Clock) end),
            ern_rt:kill(Watched),
            Delivery = ern_waits:wait(wrap),
            1 = erlang:trace(Reaper, true, [procs]),
            true = erlang:suspend_process(Reaper),
            Delivery ! go,
            ok = ern_waits:until(Delivery, fun(Status) -> asking(Delivery, Status) end),
            ok = ern_waits:sent(Owner, Reaper, fun() -> erlang:resume_process(Owner) end),
            true = erlang:resume_process(Reaper),
            Helper = receive {trace, Reaper, spawn, Pid, _} -> Pid end,
            Second = ern_waits:wait(run),
            1 = erlang:trace(Reaper, false, [procs]),
            ern_waits:flushed(Reaper),
            Self ! {restarted, {Second, erlang:is_process_alive(Helper)}}
        end),
    ?assertEqual({[], false}, ern_waits:wait(restarted)).

%% report §6.9, Appendix E.21: a process a monitor's wrap starts for a
%% recipient that has ended is killed before it runs its function. The
%% reaper is held while the wrap asks it for the process and the recipient
%% ends, so that it takes the start first
wrap_starts_nothing_for_an_ended_recipient_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Reaper = ern_rt:launch_reaper(),
            Wrap = fun(_) ->
                       EntryProcess ! {wrap, erlang:self()},
                       receive go -> helper(fun() -> EntryProcess ! {ran, erlang:self()} end) end
                   end,
            Owner = ern_rt:spawn(fun() -> ern_rt:monitor(ended_process(), Wrap), idle() end,
                                 <<"owner">>),
            Delivery = ern_waits:wait(wrap),
            1 = erlang:trace(Reaper, true, [procs]),
            true = erlang:suspend_process(Reaper),
            Delivery ! go,
            ok = ern_waits:until(Delivery, fun(Status) -> asking(Delivery, Status) end),
            OwnerRef = erlang:monitor(process, Owner),
            ern_rt:kill(Owner),
            receive {'DOWN', OwnerRef, process, Owner, _} -> ok end,
            true = erlang:resume_process(Reaper),
            Helper = receive {trace, Reaper, spawn, Pid, _} -> Pid end,
            1 = erlang:trace(Reaper, false, [procs]),
            ern_waits:flushed(Reaper),
            ok = ern_waits:ended([Helper]),
            Self ! {ran, ern_helpers:taken(ran)}
        end),
    ?assertEqual([], ern_waits:wait(ran)).

%% Whether Pid, of Status, waits for the reaper's answer to a start it
%% asked for, in the runtime's code and not this module's.
asking(Pid, Status) ->
    Status =:= waiting
        andalso case erlang:process_info(Pid, current_function) of
                    {current_function, {ern_rt, _, _}} -> true;
                    _ -> false
                end.

%% report §6.5, Appendix E.21: what an adapted address's function starts
%% with `Process.spawnOwned` in the sender's node is the sender's: it ends
%% with the sender, and the address's process owns nothing
adapted_starts_for_its_sender_test() ->
    Self = self(),
    run(fun() ->
            Address = ern_rt:adapted(ern_rt:self(), fun(_) -> {adapted, helper(fun idle/0)} end),
            Sender = ern_rt:spawn(fun() -> ern_rt:send(Address, 1), idle() end, <<"sender">>),
            Helper = ern_waits:wait(adapted),
            Owned = {ern_rt:owned(Sender) =:= [Helper], ern_rt:owned(erlang:self())},
            watched(Helper),
            ern_rt:kill(Sender),
            Self ! {sent, {Owned, reason()}}
        end),
    ?assertEqual({{true, []}, 'Killed'}, ern_waits:wait(sent)).

%% report Appendix E.21, §8.4: a process the runtime did not start, which
%% calls a function of the program's given to foreign code, owns what that
%% function starts, as a program's own process does
foreign_caller_owns_test() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Caller = erlang:spawn(fun() ->
                                      EntryProcess ! {helpers, [helper(fun idle/0),
                                                                helper(fun idle/0)]},
                                      receive stop -> ok end
                                  end),
            Helpers = ern_waits:wait(helpers),
            Listed = lists:sort(ern_rt:owned(Caller)) =:= lists:sort(Helpers),
            lists:foreach(fun watched/1, Helpers),
            Caller ! stop,
            Self ! {foreign, {Listed, [reason() || _ <- Helpers]}}
        end),
    ?assertEqual({true, ['Killed', 'Killed']}, ern_waits:wait(foreign)).

%% report Appendix E.21, §6.6: an owned process that waits in a call of its
%% owner as the owner is killed ends, killed or by the call's fault,
%% whichever comes first, at each of many rounds
caller_of_its_owner_ends_test() ->
    Self = self(),
    run(fun() ->
            Rounds = [begin
                          Owner = owning_caller(),
                          [Helper] = ern_rt:owned(Owner),
                          ok = ern_waits:calling(Helper),
                          watched(Helper),
                          ern_rt:kill(Owner),
                          reason()
                      end || _ <- lists:seq(1, ?ROUNDS)],
            Self ! {reasons, lists:usort(Rounds)}
        end),
    Reasons = ern_waits:wait(reasons),
    ?assertEqual([], Reasons -- ['Killed', {'Fault', <<"callee was killed">>}]),
    ?assertNotEqual([], Reasons).

%% A process that owns one that waits in a call of it, and never answers.
owning_caller() ->
    EntryProcess = self(),
    Owner = ern_rt:spawn(fun() ->
                             Address = ern_rt:self(),
                             _ = helper(fun() -> calling(Address) end),
                             EntryProcess ! {owning, started},
                             idle()
                         end, <<"owner">>),
    started = ern_waits:wait(owning),
    Owner.

%% report §8.6, Appendix E.21: an owner and the process it owns that wait
%% for each other are a deadlock, which ends the program
deadlock_of_owner_and_owned_test() ->
    {Result, _} = ern_program:run(
        "type Msg = Ask(reply : Reply(Int)) | Go\n"
        "fn helper(owner : Address(Msg)) : Unit =\n"
        "    Io.println(Io.show(Address.callForever(owner, fn(reply) = Ask(=reply))))\n"
        "export fn main() : Unit receiving Msg = {\n"
        "    let main = self();\n"
        "    let _ = Process.spawnOwned(fn() = helper(main));\n"
        "    receive { Go -> Unit }\n"
        "}\n"),
    ?assertMatch({fault, <<"deadlock">>, _}, Result).

%% report §8.6, §6.9, Appendix E.21: a restart that waits for the end of
%% what the old run started is no deadlock, however long that end takes.
%% The launch's killer is held until the runtime has looked twice
restarts_wait_is_no_deadlock_test() ->
    Self = self(),
    Run = fun() ->
              Self ! {run, ern_rt:owned(erlang:self())},
              case ern_rt:start_cause() of
                  'First' ->
                      _ = helper(fun idle/0),
                      Killer = ern_helpers:killer(),
                      EntryProcess = self(),
                      Holder = erlang:spawn(fun() -> held_for_two_looks(EntryProcess, Killer) end),
                      receive {held, Holder} -> ern_rt:fault(<<"boom">>) end;
                  _ ->
                      ok
              end
          end,
    run(ern_rt:restarting({'RestartLimit', 1, 60000}, Run)),
    ?assertEqual({[[], []], [<<"boom">>]}, {ern_helpers:taken(run), reported_causes()}).

held_for_two_looks(EntryProcess, Killer) ->
    true = erlang:suspend_process(Killer),
    EntryProcess ! {held, erlang:self()},
    ok = ern_waits:looked(2),
    erlang:resume_process(Killer).

%% report §7.4, §12.5, Appendix E.21: with the host's table of processes
%% full, `Process.spawnOwned` faults its caller with `error:system_limit`,
%% as a spawn does, and what an owner started before ends at its restart
%% and at its end all the same. It runs in a host of its own, whose table
%% of 1024 processes the program fills
full_table_test_() ->
    {timeout, 60,
     fun() ->
         ?assertEqual({system_limit, {[], 'Killed'}, 'Killed'},
                      ern_helpers:in_a_small_host(?MODULE, at_a_full_table, []))
     end}.

%% The program of full_table_test_, run in its host: what a start of an
%% owned process answered at the full table, what the process of the
%% restarted owner's new run owned and how the old run's had ended, and
%% how the new run's ended at the owner's end. What each ended with is told
%% to a process of the host's, since a wrap needs a process of its own.
-spec at_a_full_table() -> term().
at_a_full_table() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Run = fun() ->
                      EntryProcess ! {run, ern_rt:owned(erlang:self())},
                      receive start -> EntryProcess ! {helper, helper(fun idle/0)} end,
                      crashing()
                  end,
            Owner = ern_rt:spawn(ern_rt:restarting('Unlimited', Run), <<"owner">>),
            [] = ern_waits:wait(run),
            Owner ! start,
            First = ern_waits:wait(helper),
            FirstRef = erlang:monitor(process, First),
            Filled = ern_helpers:filled_table(),
            Refused = try helper(fun idle/0) catch error:Limit -> Limit end,
            Owner ! boom,
            Restarted = {ern_waits:wait(run), host_reason(FirstRef)},
            %% room for the new run's own, taken again at once
            exit(hd(Filled), kill),
            ok = ern_waits:ended([hd(Filled)]),
            Owner ! start,
            Second = ern_waits:wait(helper),
            SecondRef = erlang:monitor(process, Second),
            Again = ern_helpers:filled_table(),
            ern_rt:kill(Owner),
            Ended = host_reason(SecondRef),
            [exit(Pid, kill) || Pid <- Again ++ tl(Filled)],
            ok = ern_waits:ended(Again ++ tl(Filled)),
            Self ! {full, {Refused, Restarted, Ended}}
        end),
    ern_waits:wait(full).

host_reason(MonitorRef) ->
    receive {'DOWN', MonitorRef, process, _, {ern, killed}} -> 'Killed' after 5000 -> timeout end.

%% report Appendix E.21, §10: an owner that has started a thousand
%% processes, each of which has ended, holds what it held before them, its
%% dictionary and the runtime's rows of what it owns among it, and so does
%% the runtime's reaper
ended_helpers_leave_nothing_test() ->
    Self = self(),
    run(fun() ->
            Started = fun(Count) ->
                          ok = ern_waits:ended([helper(fun() -> ok end)
                                                || _ <- lists:seq(1, Count)]),
                          {ern_reaper_tests:reaper_words(), ets:info(ern_owned, size),
                           erlang:process_info(erlang:self(), dictionary)}
                      end,
            First = Started(1000),
            Self ! {held, {First, Started(1000)}}
        end),
    {{_, Rows, _} = First, Second} = ern_waits:wait(held),
    ?assertEqual({0, First}, {Rows, Second}).

%% report Appendix E.21, §6.9: the processes one owner owns all end with
%% it, 100,000 of them, and the runtime's reaper starts other processes
%% meanwhile
many_end_with_their_owner_test_() ->
    {timeout, 60, fun many_end_with_their_owner/0}.

many_end_with_their_owner() ->
    Self = self(),
    run(fun() ->
            EntryProcess = self(),
            Owner = ern_rt:spawn(fun() ->
                                     Helpers = [helper(fun forever/0)
                                                || _ <- lists:seq(1, ?MANY)],
                                     EntryProcess ! {helpers, Helpers},
                                     forever()
                                 end, <<"owner">>),
            Helpers = receive {helpers, Started} -> Started end,
            Owned = length(ern_rt:owned(Owner)),
            ern_rt:kill(Owner),
            Other = ern_rt:spawn(fun() -> EntryProcess ! {other, started}, idle() end,
                                 <<"other">>),
            started = ern_waits:wait(other),
            ok = ern_waits:ended(Helpers),
            _ = ern_reaper_tests:reaper_words(),
            Self ! {many, {Owned, erlang:is_process_alive(Other), ets:info(ern_owned, size)}}
        end),
    ?assertEqual({?MANY, true, 0}, receive {many, Seen} -> Seen end).

%%
%% Helpers
%%

%% Main run as a program's entry process, its faults reported to the test.
run(Main) ->
    ok = ern_rt:run_main(Main, <<"main">>,
                         (ern_helpers:silent())#{faults => ern_helpers:reporter()}).

%% The causes of the faults reported so far, in the order they came.
reported_causes() ->
    [Cause || {'FaultReport', _, _, Cause, _, _, _, _, _, _} <- ern_helpers:reported()].

%% A process the calling process owns, as `Process.spawnOwned` starts one.
helper(Function) ->
    ern_rt:process_of(ern_rt:spawn_owned(Function, <<"M.helper:1">>)).

%% A process that owns one that runs Function.
owning(Function) ->
    ern_rt:process_of(ern_rt:spawn(fun() -> helper(Function), idle() end, <<"owner">>)).

%% A program's process that has ended.
ended_process() ->
    Pid = ern_rt:process_of(ern_rt:spawn(fun() -> ok end, <<"ended">>)),
    ok = ern_waits:ended([Pid]),
    Pid.

%% The wait of a process a test ends: a timed one, so that no look for a
%% deadlock ends the program first, and one that arms no timer, where
%% there are many.
idle() ->
    ern_rt:sleep(600000).

%% A wait in a call of Address, which never answers it.
calling(Address) ->
    ern_rt:call_forever(Address, fun(Reply) -> Reply end).

forever() ->
    receive never -> ok end.

%% A wait that faults once told to.
crashing() ->
    receive boom -> ern_rt:fault(<<"boom">>) end.

%% Pid monitored by the entry process, which reason/0 then answers for.
watched(Pid) ->
    ern_rt:monitor(Pid, fun(Down) -> {ended, Down} end).

%% How the next process watched ended, by the reason its monitor told.
reason() ->
    case ern_waits:wait(ended) of
        {'Down', _, Reason, <<"M.helper:1">>} -> Reason;
        Other -> Other
    end.
