%% ern_private_dir: a directory of its owner's alone, which a job, a node
%% and `Fs.copy` make.
-module(ern_private_dir_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%% report §11.2, Appendix E.17: a directory is made its owner's alone,
%% mode 0700, and keeps the set-group-ID bit a directory with one hands
%% down; a path where something stands answers `exists`, and one whose
%% parent is not there the host's reason. Written with the code, which
%% moved here from the job's
made_test() ->
    Dir = filename:join(os:getenv("ERN_TEST_DIR", os:getenv("TMPDIR", "/tmp")),
                        "ern_private_dir_" ++ os:getpid() ++ "_"
                        ++ integer_to_list(erlang:unique_integer([positive]))),
    ok = file:make_dir(Dir),
    try
        Shared = filename:join(Dir, "shared"),
        ok = file:make_dir(Shared),
        ok = file:change_mode(Shared, 8#2775),
        Answers = [ern_private_dir:made(filename:join(Dir, Name))
                   || Name <- ["own", "own", "missing/own", "shared/own"]],
        ?assertEqual([ok, exists, {error, enoent}, ok], Answers),
        ?assertEqual({8#700, 8#2700, {ok, []}},
                     {bits(filename:join(Dir, "own")), bits(filename:join(Shared, "own")),
                      file:list_dir(filename:join(Dir, "own"))})
    after
        file:del_dir_r(Dir)
    end.

bits(Dir) ->
    {ok, #file_info{mode = Mode}} = file:read_file_info(Dir),
    Mode band 8#7777.
