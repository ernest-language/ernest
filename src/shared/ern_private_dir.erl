%% Report §8.3, §11, §11.2, Appendix E.17: a directory of its owner's
%% alone, which a job makes to write a file no other user may open
%% (ern_job), a node its configuration's (ern_node), and the runtime a
%% file `Fs.copy` makes that no other user may read (ern_fs).
-module(ern_private_dir).

-export([made/1]).

-include_lib("kernel/include/file.hrl").

%% A directory made at Dir here or not at all, and its owner's alone
%% before anything is written in it, so that no other user can open a file
%% there or put a link where its maker writes; what another put in it
%% before it was its owner's alone would be written through, a link among
%% them, so it must hold nothing then, `held` where it does, the entry left
%% where it stands. It keeps the set-group-ID bit that a directory with one
%% gives it, by which a file made in it has the group a file beside it has.
%% `exists` where something stands at its path, and otherwise the host's
%% reason it was not made.
-spec made(file:name_all()) -> ok | exists | held | {error, file:posix()}.
made(Dir) ->
    case file:make_dir(Dir) of
        ok ->
            GroupBit = case file:read_file_info(Dir, [raw]) of
                           {ok, #file_info{mode = Made}} -> Made band 8#2000;
                           {error, _} -> 0
                       end,
            case {file:change_mode(Dir, 8#700 bor GroupBit), file:list_dir_all(Dir)} of
                {ok, {ok, []}} -> ok;
                {ok, {ok, _}} -> held;
                {ok, {error, _} = Error} -> Error;
                {{error, _} = Error, _} -> Error
            end;
        {error, eexist} ->
            exists;
        {error, _} = Error ->
            Error
    end.
