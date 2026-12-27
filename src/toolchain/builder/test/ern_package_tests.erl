%% Report §11.9: the root package's reader. Its jobs are ern_cli_tests'
%% and ern_installation_tests'; this is the comparison behind the line of
%% a failed build, given a running release no job can be.
-module(ern_package_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.9: the line of a failed build is written where the package's
%% `ernest` names an earlier minor than the running `ern`'s, by their first
%% two numbers: a patch behind gives none, a minor or a major behind gives
%% the line, the running release and a later one none, and a running
%% development build is compared by its release's numbers
earlier_line_by_minor_test() ->
    Running = {{0, 17, 3}, "0.17.3"},
    ?assertEqual(none, earlier("0.17.0", Running)),
    ?assertEqual("p: written for ern 0.16.9, and this is ern 0.17.3; r",
                 earlier("0.16.9", Running)),
    ?assertEqual("p: written for ern 1.2.0, and this is ern 2.0.0; r",
                 earlier("1.2.0", {{2, 0, 0}, "2.0.0"})),
    ?assertEqual(none, earlier("0.17.3", Running)),
    ?assertEqual(none, earlier("0.17.4", Running)),
    ?assertEqual(none, earlier("0.18.0", Running)),
    ?assertEqual("p: written for ern 0.16.0, and this is ern 0.17.0-dev; r",
                 earlier("0.16.0", {{0, 17, 0}, "0.17.0-dev"})).

%% The line of a manifest whose `ernest` is Ernest, said for a package `p`
%% with the remedy `r`, to a running `ern` of Running.
earlier(Ernest, Running) ->
    ern_package:earlier_line("p: written for ern ", Ernest, "; r", Running).
