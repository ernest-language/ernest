%% Report Appendix E.17: a file `Fs.copy` creates, whose permission bits
%% are set before a byte is written, and which no other user can open
%% before they are set where they refuse it.
-module(ern_fs_copy_tests).

%% run in a host of its own, by their names (under/3)
-export([copied/1, copied_at_the_file_limit/1]).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%% report Appendix E.17: a copy whose source's bits refuse other users
%% what the mask leaves them is made empty in a directory of the runtime's
%% own beside its place, which no other user can enter, given its bits and
%% renamed into its place before a byte is written, and the directory is
%% then gone. Any other copy opens the file at its place and sets its bits,
%% with no call of the host's more. The host's calls in their order show
%% it, under the masks 0o022 and 0o077, and so do the copies' bits: those
%% the mask leaves of the source's. A link to nothing, a set-group
%% directory and the copies that make nothing are as the comments below
%% say. Nothing is left beside a copy. Written before the code, which made
%% each file at its place with the mask's bits and set its own after
copy_bits_test_() ->
    {timeout, 120, fun copy_bits/0}.

copy_bits() ->
    ern_helpers:tmp("ern_copy_bits_", fun(Dir) ->
        Other = other_group(),
        WideCalls = copies(Dir, "022", Other),
        ?assertEqual([{"private_copy", 8#600}, {"group_copy", 8#640}, {"script_copy", 8#755},
                      {"sub/target", 8#600}, {"shared/copy", 8#600}],
                     [{File, bits(Dir, File)}
                      || File <- ["private_copy", "group_copy", "script_copy", "sub/target",
                                  "shared/copy"]]),
        Private = name(Dir, "private"),
        Script = name(Dir, "script"),
        [Copy, Target, InShared] = [name(Dir, File)
                                    || File <- ["private_copy", "sub/target", "shared/copy"]],
        Dangling = name(Dir, "dangling"),
        %% made in a directory of its own beside its place, and renamed there
        [{open, [Private, _]}, {read_link_all, [Copy]}, {make_dir, [Own]},
         {change_mode, [Own, 8#700]}, {open, [New, _]}, {change_mode, [New, 8#600]},
         {rename, [New, Copy]}, {del_dir, [Own]}] = calls(WideCalls, "private_copy"),
        ?assertEqual({unicode:characters_to_binary(Dir), Own, <<".ern-">>},
                     {filename:dirname(Own), filename:dirname(New),
                      binary:part(filename:basename(Own), 0, 5)}),
        %% every other copy as it was, opened at its place, its bits set
        ?assertMatch([{open, [Script, _]}, {open, [_, _]}, {change_mode, [_, 8#755]}],
                     calls(WideCalls, "script_copy")),
        %% a link to nothing: the file made where it leads, the directory
        %% beside that file, the link kept
        [{open, [Private, _]}, {read_link_all, [Dangling]}, {read_link_all, [Linked]},
         {make_dir, [LinkedOwn]} | _] = calls(WideCalls, "dangling"),
        ?assertEqual({Target, name(Dir, "sub"), {ok, "sub/target"}, {ok, <<"secret">>}},
                     {Linked, filename:dirname(LinkedOwn), file:read_link(Dangling),
                      file:read_file(Target)}),
        %% a copy in a set-group directory of another group than the user's
        %% own takes the directory's group, covered only where the user has
        %% a group beside its own
        {ok, #file_info{gid = SharedGroup}} = file:read_file_info(name(Dir, "shared")),
        {ok, #file_info{gid = CopyGroup}} = file:read_file_info(InShared),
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
                     [Answer || {File, Answer} <- answers(WideCalls),
                                lists:member(File, ["closed/copy", "missing/copy", "new/"])]),
        ?assertEqual([], left(Dir)),
        %% the mask that leaves other users nothing: no directory of its own
        ern_helpers:tmp("ern_copy_narrow_", fun(Narrow) ->
            ShutCalls = copies(Narrow, "077", none),
            ?assertEqual([{"private_copy", 8#600}, {"group_copy", 8#600},
                          {"script_copy", 8#700}],
                         [{File, bits(Narrow, File)}
                          || File <- ["private_copy", "group_copy", "script_copy"]]),
            NarrowCopy = name(Narrow, "private_copy"),
            ?assertMatch([{open, [_, _]}, {open, [NarrowCopy, _]},
                          {change_mode, [NarrowCopy, 8#600]}],
                         calls(ShutCalls, "private_copy")),
            ?assertEqual([], left(Narrow))
        end)
    end).

%% report Appendix E.17: a copy whose file the limit of open files keeps
%% from being made in the runtime's directory answers the host's limit,
%% `AtLimit("too many open files")`, and leaves nothing beside its place,
%% the directory it had made removed. The copy runs in a host of its own
%% under `ulimit -n`, with one file left to open, which the source takes,
%% so that the listing of the new directory is refused. Written with the
%% code
copy_at_the_file_limit_test_() ->
    {timeout, 60, fun copy_at_the_file_limit/0}.

copy_at_the_file_limit() ->
    ern_helpers:tmp("ern_copy_limit_", fun(Dir) ->
        made(Dir),
        ?assertEqual({'Left', {'AtLimit', <<"too many open files">>}},
                     under("ulimit -n 64 && umask 022", copied_at_the_file_limit, [Dir])),
        ?assertEqual({error, enoent}, file:read_file_info(name(Dir, "limited"))),
        ?assertEqual([], left(Dir))
    end).

%% The copies of copied/1 made in Dir, in a host under Mask, each file's
%% name, its answer and the calls it made; Other is a group the set-group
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
        under("umask " ++ Mask, copied, [Dir])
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

%% Each copy's name and answer, in their order.
answers(Calls) ->
    [{File, Answer} || {File, Answer, _} <- Calls].

calls(Calls, File) ->
    {File, _, Called} = lists:keyfind(File, 1, Calls),
    Called.

%% Report Appendix E.17: each copy of the sources in Dir, its answer, and
%% the calls of the host's `file` module that write, open or follow a link
%% that it made, in their order. Run in a host of its own (under/3).
-spec copied(file:filename()) -> [{string(), term(), [{atom(), list()}]}].
copied(Dir) ->
    Copies = [{"private", "private_copy"}, {"group", "group_copy"},
              {"script", "script_copy"}, {"private", "dangling"},
              {"private", "shared/copy"}, {"private", "closed/copy"},
              {"private", "missing/copy"}, {"private", "new/"}],
    Self = self(),
    Copy = ern_named:function('ern@fs', copy),
    %% the program's mask, read once before the copies, by a program of the
    %% helper's
    _ = ern_os:umask(),
    Functions = [{open, 2}, {read_link_all, 1}, {make_dir, 1}, {change_mode, 2}, {rename, 2},
                 {del_dir, 1}],
    [1 = erlang:trace_pattern({file, Function, Arity}, true, [global])
     || {Function, Arity} <- Functions],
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
    Answers = [receive {copied, To, Answer} -> {To, Answer} end || {_, To} <- Copies],
    lists:zipwith(fun({To, Answer}, Called) -> {To, Answer, Called} end,
                  Answers, by_worker(traced(), [])).

%% Report Appendix E.17, §12: a copy at the limit of open files with one
%% file left, which the source's open takes. Run in a host of its own.
-spec copied_at_the_file_limit(file:filename()) -> term().
copied_at_the_file_limit(Dir) ->
    ok = ern_code:load_runtime(),
    _ = ern_os:umask(),
    Self = self(),
    Copy = ern_named:function('ern@fs', copy),
    ok = ern_rt:run_main(
           fun() ->
               [Last | Held] = filled(filename:join(Dir, "private"), []),
               ok = file:close(Last),
               Copied = Copy(path(Dir, "private"), path(Dir, "limited"), 5000),
               lists:foreach(fun file:close/1, Held),
               Self ! {copied, Copied}
           end, <<"main">>, ern_helpers:quiet()),
    receive {copied, Copied} -> Copied end.

%% Files opened until the host refuses one, each kept, the last first.
filled(File, Held) ->
    case file:open(File, [read, raw]) of
        {ok, Opened} -> filled(File, [Opened | Held]);
        {error, emfile} -> Held
    end.

%% The calls traced, by the process that made them, each process's in
%% their order and the processes in the order of their first call.
by_worker([], Acc) ->
    lists:reverse([lists:reverse(Calls) || {_, Calls} <- Acc]);
by_worker([{Pid, Call} | Rest], Acc) ->
    case lists:keyfind(Pid, 1, Acc) of
        {Pid, Calls} -> by_worker(Rest, lists:keyreplace(Pid, 1, Acc, {Pid, [Call | Calls]}));
        false -> by_worker(Rest, [{Pid, [Call]} | Acc])
    end.

traced() ->
    receive
        {trace, Pid, call, {file, Function, Arguments}} -> [{Pid, {Function, Arguments}} | traced()]
    after 0 ->
        []
    end.

%% What the function answers, called in a host of its own that a shell
%% starts after Setting, a mask or a limit of open files.
under(Setting, Function, Arguments) ->
    Own = [Dir || Dir <- code:get_path(), not lists:prefix(code:root_dir(), Dir)],
    Started = Setting ++ " && exec erl \"$@\"",
    {ok, Host, _} = peer:start(#{connection => standard_io,
                                 exec => {"/bin/sh", ["-c", Started, "sh"]},
                                 args => ["-kernel", "logger_level", "notice"
                                          | lists:append([["-pz", Dir] || Dir <- Own])]}),
    try
        peer:call(Host, ?MODULE, Function, Arguments, 60000)
    after
        peer:stop(Host)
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
