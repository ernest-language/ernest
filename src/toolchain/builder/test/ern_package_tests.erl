%% Report §11.9: the root package's reader. Its jobs are ern_cli_tests'
%% and ern_installation_tests'; this is the comparison behind the line of
%% a failed build, given a running release no job can be.
-module(ern_package_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.9: the line of a failed build is written where the package's
%% `ernest` names an earlier major number than the running `ern`'s: a patch
%% or a minor behind gives none, a major behind gives the line, the running
%% release and a later one none, and a running development build is
%% compared by its release's number
earlier_line_by_major_test() ->
    Running = {{1, 2, 3}, "1.2.3"},
    ?assertEqual(none, earlier("1.2.0", Running)),
    ?assertEqual(none, earlier("1.1.9", Running)),
    ?assertEqual("p: written for ern 0.17.0, and this is ern 1.2.3; r",
                 earlier("0.17.0", Running)),
    ?assertEqual(none, earlier("1.2.3", Running)),
    ?assertEqual(none, earlier("1.3.0", Running)),
    ?assertEqual(none, earlier("2.0.0", Running)),
    ?assertEqual("p: written for ern 0.17.0, and this is ern 1.0.0-dev; r",
                 earlier("0.17.0", {{1, 0, 0}, "1.0.0-dev"})).

%% The line of a manifest whose `ernest` is Ernest, said for a package `p`
%% with the remedy `r`, to a running `ern` of Running.
earlier(Ernest, Running) ->
    ern_package:earlier_line("p: written for ern ", Ernest, "; r", Running).
