%% Report Appendix E.17: a file `Fs.copy` creates, which has the permission
%% bits the mask leaves of the source's from its making, so that no user
%% they refuse can open it.
-module(ern_fs_copy_tests).

%% run in a host of its own, by their names (ern_helpers:in_a_host_under/4)
-export([copied/1, copied_at_the_file_limit/1]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%% report Appendix E.17: a file a copy creates has the bits the mask leaves
%% of the source's, under the masks 0o022 and 0o077, and has them as it is
%% made: the host's trace shows that the copy changes no file's mode, makes
%% no directory and renames nothing. A link to nothing, a set-group
%% directory and the copies that make nothing are as the comments below
%% say, and nothing is left beside a copy. Rewritten with the code that
%% makes the file with its bits, before which some copies set them after
copy_bits_test_() ->
    {timeout, 120, fun copy_bits/0}.

copy_bits() ->
    ern_helpers:tmp("ern_copy_bits_", fun(Dir) ->
        Other = other_group(),
        {WideAnswers, WideCalls} = copies(Dir, "022", Other),
        ?assertEqual([{"private_copy", 8#600}, {"group_copy", 8#640}, {"script_copy", 8#755},
                      {"sub/target", 8#600}, {"shared/copy", 8#600}],
                     [{File, bits(Dir, File)}
                      || File <- ["private_copy", "group_copy", "script_copy", "sub/target",
                                  "shared/copy"]]),
        ?assertEqual([], WideCalls),
        %% a link to nothing: the file made where it leads, the link kept
        ?assertEqual({{ok, "sub/target"}, {ok, <<"secret">>}},
                     {file:read_link(name(Dir, "dangling")),
                      file:read_file(name(Dir, "sub/target"))}),
        %% a copy in a set-group directory of another group than the user's
        %% own takes the directory's group, covered only where the user has
        %% a group beside its own
        {ok, #file_info{gid = SharedGroup}} = file:read_file_info(name(Dir, "shared")),
        {ok, #file_info{gid = CopyGroup}} = file:read_file_info(name(Dir, "shared/copy")),
        ?assertEqual(SharedGroup, CopyGroup),
        ?assert(Other =:= none orelse SharedGroup =:= Other),
        %% a copy into a directory that may not be written, covered only
        %% where the test does not run as root, into one that is not there
        %% and to a path a separator ends makes nothing
        Denied = case string:trim(os:cmd("id -u")) of
                     "0" -> {'Right', 'Unit'};
                     _ -> {'Left', 'Denied'}
                 end,
        ?assertEqual([Denied, {'Left', 'NotFound'}, {'Left', 'NotAFile'}],
                     [Answer || {File, Answer} <- WideAnswers,
                                lists:member(File, ["closed/copy", "missing/copy", "new/"])]),
        ?assertEqual([], left(Dir)),
        ern_helpers:tmp("ern_copy_narrow_", fun(Narrow) ->
            {_, NarrowCalls} = copies(Narrow, "077", none),
            ?assertEqual([{"private_copy", 8#600}, {"group_copy", 8#600},
                          {"script_copy", 8#700}],
                         [{File, bits(Narrow, File)}
                          || File <- ["private_copy", "group_copy", "script_copy"]]),
            ?assertEqual([], NarrowCalls)
        end)
    end).

%% report Appendix E.17: a copy whose destination the limit of open files
%% keeps from being made answers the host's limit, `AtLimit("too many open
%% files")`, and leaves nothing at its place. The copy runs in a host of
%% its own under `ulimit -n`, with one file left to open, which the source
%% takes. Written with the code
copy_at_the_file_limit_test_() ->
    {timeout, 60, fun copy_at_the_file_limit/0}.

copy_at_the_file_limit() ->
    ern_helpers:tmp("ern_copy_limit_", fun(Dir) ->
        made(Dir),
        ?assertEqual({'Left', {'AtLimit', <<"too many open files">>}},
                     ern_helpers:in_a_host_under("ulimit -n 64 && umask 022", ?MODULE,
                                                 copied_at_the_file_limit, [Dir])),
        ?assertEqual({error, enoent}, file:read_file_info(name(Dir, "limited"))),
        ?assertEqual([], left(Dir))
    end).

%% The copies of copied/1 made in Dir, in a host under Mask: each file's
%% name and answer, and the calls they made; Other is a group the set-group
%% directory takes, or `none`.
copies(Dir, Mask, Other) ->
    made(Dir),
    Shared = filename:join(Dir, "shared"),
    ok = file:make_dir(Shared),
    ok = case Other of
             none -> ok;
             _ -> file:change_group(Shared, Other)
         end,
    ok = file:change_mode(Shared, 8#2775),
    Closed = filename:join(Dir, "closed"),
    ok = file:make_dir(Closed),
    ok = file:change_mode(Closed, 8#555),
    try
        ern_helpers:in_a_host_under("umask " ++ Mask, ?MODULE, copied, [Dir])
    after
        file:change_mode(Closed, 8#755)
    end.

%% The sources, a link to nothing and the directory it leads into.
made(Dir) ->
    lists:foreach(fun({File, Bits}) ->
                      ok = file:write_file(filename:join(Dir, File), <<"secret">>),
                      ok = file:change_mode(filename:join(Dir, File), Bits)
                  end, [{"private", 8#600}, {"group", 8#640}, {"script", 8#755}]),
    ok = file:make_dir(filename:join(Dir, "sub")),
    ok = file:make_symlink("sub/target", filename:join(Dir, "dangling")).

%% Report Appendix E.17: each copy of the sources in Dir and its answer,
%% and the calls of the host's `file` module that change a mode, make a
%% directory or rename that the copies made. Run in a host of its own
%% (copies/3).
-spec copied(file:filename()) -> {[{string(), term()}], [{atom(), list()}]}.
copied(Dir) ->
    Copies = [{"private", "private_copy"}, {"group", "group_copy"},
              {"script", "script_copy"}, {"private", "dangling"},
              {"private", "shared/copy"}, {"private", "closed/copy"},
              {"private", "missing/copy"}, {"private", "new/"}],
    Self = self(),
    Copy = ern_named:function('ern@fs', copy),
    [1 = erlang:trace_pattern({file, Function, Arity}, true, [global])
     || {Function, Arity} <- [{change_mode, 2}, {make_dir, 1}, {rename, 2}]],
    ok = ern_rt:run_main(
           fun() ->
               Fs = ern_rt:process_of(ern_rt:system_process(fs)),
               1 = erlang:trace(Fs, true, [call, set_on_spawn, {tracer, Self}]),
               [Self ! {copied, To, Copy(path(Dir, From), path(Dir, To), 5000)}
                || {From, To} <- Copies],
               erlang:trace(Fs, false, [call, set_on_spawn])
           end, <<"main">>, ern_helpers:quiet()),
    Delivered = erlang:trace_delivered(all),
    receive {trace_delivered, all, Delivered} -> ok end,
    {[receive {copied, To, Answer} -> {To, Answer} end || {_, To} <- Copies], traced()}.

%% Report Appendix E.17, §12: a copy at the limit of open files with one
%% file left, which the source's open takes. Run in a host of its own.
-spec copied_at_the_file_limit(file:filename()) -> term().
copied_at_the_file_limit(Dir) ->
    ok = ern_code:load_runtime(),
    Self = self(),
    Copy = ern_named:function('ern@fs', copy),
    ok = ern_rt:run_main(
           fun() ->
               [One | Held] = ern_helpers:filled_files(),
               ok = file:close(One),
               Copied = Copy(path(Dir, "private"), path(Dir, "limited"), 5000),
               lists:foreach(fun file:close/1, Held),
               Self ! {copied, Copied}
           end, <<"main">>, ern_helpers:quiet()),
    receive {copied, Copied} -> Copied end.

traced() ->
    receive
        {trace, _, call, {file, Function, Arguments}} -> [{Function, Arguments} | traced()]
    after 0 ->
        []
    end.

%% A group of the user's beside its own, or `none`.
other_group() ->
    Own = string:trim(os:cmd("id -g")),
    case [Group || Group <- string:lexemes(os:cmd("id -G"), " \n"), Group =/= Own] of
        [Group | _] -> list_to_integer(Group);
        [] -> none
    end.

%% The runtime's directories left under Dir, at any depth.
left(Dir) ->
    filelib:wildcard("**/.ern-*", Dir).

bits(Dir, File) ->
    {ok, #file_info{mode = Mode}} = file:read_file_info(filename:join(Dir, File)),
    Mode band 8#7777.

name(Dir, File) ->
    unicode:characters_to_binary(filename:join(Dir, File)).

path(Dir, File) ->
    {'Path', unicode:characters_to_binary([Dir, "/", File])}.
