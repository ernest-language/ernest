%% Report Appendix E.17: a file opened by its path for `Fs`, by the
%% runtime's library in C (c_src/ern_fs_open.c), so that the open waits for
%% no other process: no named pipe's writer or reader, and no holder of a
%% lease on the file. The file is the host's own raw file, made of the
%% descriptor the library opened, and so its calling process's, closed by
%% file:close/1 or as the process ends.
%%
%% A process killed between the two leaves the descriptor open until the
%% host ends. So a process that opens a file here is one the runtime makes
%% for it, which no program can name, and which is killed at a launch's end
%% alone while it may be opening one (ern_fs, ern_code:compiled_read/1).
-module(ern_fs_open).

-export([opened/2, opened/3]).

-on_load(loaded/0).
-nifs([descriptor/3]).

-type purpose() :: read | sync | write | append.

%% Report Appendix E.17: the file the path names, opened to be read or
%% synced, or to be written from its start or at its end, a write cutting
%% nothing; or the host's reason it is not, `eisdir` for a directory and
%% `not_regular` for anything else that is neither a regular file nor
%% another kind the purpose works on: a sync's a directory, and an append's
%% a device, a write to which does not wait either. A write and an append make a file
%% where the path names none, with the bits the mask leaves of 0o666, or of
%% those given.
-spec opened(binary(), purpose()) -> {ok, file:fd()} | {error, not_regular | badarg | file:posix()}.
opened(Path, Purpose) ->
    opened(Path, Purpose, 8#666).

-spec opened(binary(), purpose(), 0..8#777) ->
          {ok, file:fd()} | {error, not_regular | badarg | file:posix()}.
opened(Path, Purpose, Mode) ->
    case descriptor(<<Path/binary, 0>>, Purpose, Mode) of
        {ok, Descriptor} -> prim_file:file_desc_to_ref(Descriptor, host_modes(Purpose));
        Refused -> Refused
    end.

host_modes(Purpose) when Purpose =:= read; Purpose =:= sync -> [read];
host_modes(_) -> [write].

%% The library beside the runtime's modules, build/runtime/priv, as the
%% helper is (ern_os).
loaded() ->
    Priv = filename:join([filename:dirname(code:which(?MODULE)), "..", "priv"]),
    erlang:load_nif(filename:join(Priv, ?MODULE), 0).

-spec descriptor(binary(), purpose(), 0..8#777) ->
          {ok, non_neg_integer()} | {error, not_regular | badarg | file:posix()}.
descriptor(_Path, _Purpose, _Mode) ->
    erlang:nif_error(not_loaded).
