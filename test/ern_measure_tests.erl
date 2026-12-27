%% `make bench`'s measuring machine, ern_measure: every exported function of
%% the standard library and the libraries is measured, by arguments drawn
%% from its type or by a scenario, or listed with the reason it cannot be,
%% and every call the machine makes runs. Written with the machine; it times
%% nothing, so what the machine reports is not checked here, only that it
%% can report on every function.
-module(ern_measure_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix E.0 rule 1: each function is measured beside the host's,
%% or named with why it is not, on arguments that reach its work; at 100,
%% past the 10 at which a function's other arguments are drawn at most, so
%% that a row whose other argument must follow its subject's size fails
%% here as it fails in the bench
every_function_measured_test_() ->
    {timeout, 120, fun every_function_measured/0}.

every_function_measured() ->
    Rows = ern_measure:measured([100], once),
    ?assertEqual(length(ern_measure:entries()), length(Rows)),
    ?assertEqual([], [{iolist_to_binary(Display), Outcome}
                      || #{display := Display, outcome := Outcome} <- Rows,
                         not accounted(Outcome)]),
    %% each call reaches the work its function is named for: none answers a
    %% refusal, `None` or `Left`, but those that answer one in any launch
    %% the bench makes
    ?assertEqual(lists:sort(refused()),
                 lists:sort([iolist_to_binary(Display)
                             || #{display := Display, outcome := Outcome} <- Rows,
                                lists:any(fun refusal/1, ern_measure:answers(Outcome))])).

refusal('None') -> true;
refusal({'Left', _}) -> true;
refusal(_) -> false.

%% The calls that answer a refusal in the bench's launch: a peer, which a
%% run of one node has none of, and the host's services' measures, which
%% answer None where the service does not run, as in that launch.
refused() ->
    [<<"Process.peer">>, <<"Utilization.cpu">>, <<"Utilization.memory">>,
     <<"Utilization.disk">>].

%% report Appendix E.0 rule 1: the host's side of a pure function is a call
%% compiled in a fun's body, as Ernest's side is compiled code that calls
%% the host, and no export applied, which meets the collector differently
%% where a BIF builds a large result
every_host_compiled_test() ->
    ?assertEqual([], [Display || Display := Host <- ern_measure:hosts(),
                                 erlang:fun_info(Host, type) =/= {type, local}]).

%% report Appendix E.0 rule 1: each function a table of the machine names,
%% the host's, the scenarios', the arguments' or the sizes', is an exported
%% function of the library, so that nothing written for a row is lost to a
%% name that is not its own. A regression test: a scenario of the prelude's
%% `kill`, which no library exports, never ran
every_name_an_entry_test() ->
    Displays = [iolist_to_binary(Display) || #{display := Display} <- ern_measure:entries()],
    ?assertEqual([], [Name || Name <- ern_measure:named(), not lists:member(Name, Displays)]).

%% A function the machine timed, in a scenario or with another's, or one
%% that is no function or that no measurement can reach.
accounted({timed, _}) -> true;
accounted({system, _}) -> true;
accounted({within, _}) -> true;
accounted({not_measured, Reason}) ->
    lists:member(Reason, [<<"a top-level binding, no function">>, <<"reads standard input">>,
                          <<"reads a terminal">>, <<"ends the program, or faults the caller">>,
                          <<"acts on a peer, which a run of one node cannot reach">>]);
accounted(_) -> false.
