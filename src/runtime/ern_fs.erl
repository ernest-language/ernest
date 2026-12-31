%% Report §8.2, Appendix E.17: the process behind Fs's reference, and the
%% process behind an open file. The first answers each of Fs's messages
%% with Either(Io.Error, a), doing the work in a process of its own so that
%% one slow file does not hold up the rest. A file is opened by its path
%% through ern_fs_open, whose open waits for no other process. The work on
%% an open file goes around the host's file server, which does one request
%% at a time: raw, as the host calls it. What is done by a path alone, as a
%% listing, a rename or a directory made, goes through that server where
%% the host's `file` has no raw form of it. No process that opens a file
%% is killed while it may be opening it, but at a launch's end, since that
%% would leave the file open.
%%
%% A Path is {'Path', Bytes} and an Entry's fields are in declared order
%% (report §3.5): path, modified, size, kind, mode and user, as entry/2
%% builds them.
%%
%% An open file is a process that holds a raw file of the host's, which
%% only the process that opened it may read, and makes its requests one at
%% a time, in the order they came. It traps no exits, so that a close or a
%% kill ends it at once, even while the host makes a read for it; the host
%% closes its file as it ends, or once that read returns.
-module(ern_fs).

-export([loop/0, read/1, is_utf8/1, name_bytes/1, private/1]).

-include_lib("kernel/include/file.hrl").

%% Report Appendix E.17: the largest offset a file of the host's may have,
%% past which the host refuses a read, and the most bytes one read of an
%% open file asks the host for, which makes room for them before it reads.
-define(LAST_OFFSET, ((1 bsl 63) - 1)).
-define(PIECE, (1 bsl 20)).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [serve/1, word_answered/3, opening/4, file_loop/4]}).

%% Report §8.6: every open file is linked to this process, which the
%% runtime kills when the program ends, so none outlives it; this process
%% traps the exits, so that one ending takes nothing else with it, and
%% forgets what the runtime recorded of the one that ended.
-spec loop() -> no_return().
loop() ->
    process_flag(trap_exit, true),
    serve(erlang:self()).

serve(Fs) ->
    receive
        {'EXIT', Pid, _} ->
            ern_rt:forget_opened(Pid),
            serve(Fs);
        Message ->
            try erlang:spawn(fun() -> work(Message, Fs) end)
            catch error:system_limit -> answered_limited(Message)
            end,
            serve(Fs)
    end.

%% Report §7.4, §12.5: a request whose process the host's full table of
%% processes keeps from being made answers `Left(AtLimit("error:system_limit"))`,
%% this process living on.
answered_limited(Message) ->
    ern_rt:answer(reply_of(Message), {'Left', ern_io:limited()}).

%% The reply a request carries among its fields.
reply_of(Message) ->
    [Reply] = [Field || Field <- tuple_to_list(Message), ern_rt:is_reply(Field)],
    Reply.

%% Report Appendix E.17: a path that holds U+0000 names no file, and the
%% request is answered so before any work, the first such path named.
work(Message, Fs) ->
    Fields = tuple_to_list(Message),
    case [Bytes || {'Path', Bytes} <- Fields, ern_io:is_holding_nul(Bytes)] of
        [] -> handle(Message, Fs);
        [Path | _] -> ern_rt:answer(reply_of(Message), {'Left', ern_io:nul_path(Path)})
    end.

%% Report Appendix E.17: an open file, opened by a process of its own
%% (opened/4) before the request's milliseconds pass from its arrival.
handle({'Open', Path, Ms, Owner, Reply}, Fs) ->
    ern_rt:answer(Reply, opened(text(Path), ern_rt:deadline(Ms), Owner, Fs));
handle(Message, _Fs) ->
    handle(Message).

handle({'Read', Path, Reply}) ->
    answer(Reply, read(text(Path)));
handle({'Write', Path, Bytes, Reply}) ->
    answer(Reply, done_on(ern_fs_open:opened(text(Path), write),
                          fun(File) -> file:write(File, Bytes) end));
handle({'Append', Path, Bytes, Reply}) ->
    answer(Reply, done_on(ern_fs_open:opened(text(Path), append),
                          fun(File) -> file:write(File, Bytes) end));
handle({'ListEntries', Path, Reply}) ->
    Directory = text(Path),
    answer(Reply, case file:list_dir_all(Directory) of
                      {ok, Names} ->
                          named_entries(Directory, lists:sort(lists:map(fun name_bytes/1, Names)));
                      {error, enotdir} -> not_directory(Directory);
                      Error -> Error
                  end);
handle({'Stat', Path, Reply}) ->
    answer(Reply, entry(text(Path)));
%% Report Appendix E.17: a regular file's bytes or a directory's entries
%% on the disk, the path opened anew and synced.
handle({'Sync', Path, Reply}) ->
    answer(Reply, done_on(ern_fs_open:opened(text(Path), sync), fun file:sync/1));
handle({'MakeDir', Path, Reply}) ->
    answer(Reply, unit(filelib:ensure_path(text(Path))));
%% Report Appendix E.17: the permission bits as the host writes them; a
%% mode beyond them, or with the bit 0o1000, which file:change_mode/2 drops
%% and answers ok, is an argument the host cannot take whole.
handle({'SetMode', _Path, Mode, Reply}) when Mode < 0; Mode > 8#7777 ->
    answer(Reply, {error, {invalid, ["the mode ", octal(Mode), " is not from 0 to 0o7777"]}});
handle({'SetMode', _Path, Mode, Reply}) when Mode band 8#1000 =/= 0 ->
    answer(Reply, {error, {invalid, ["the mode ", octal(Mode),
                                     " has the bit 0o1000, which the host does not write"]}});
handle({'SetMode', Path, Mode, Reply}) ->
    answer(Reply, unit(file:change_mode(text(Path), Mode)));
%% Report Appendix E.17: a link is removed, not what it leads to.
handle({'Remove', Path, Reply}) ->
    Text = text(Path),
    answer(Reply, unit(case file:read_link_info(Text, [raw]) of
                           {ok, #file_info{type = directory}} -> emptied(file:del_dir(Text));
                           _ -> file:delete(Text, [raw])
                       end));
handle({'Rename', Source, Destination, Reply}) ->
    From = text(Source),
    To = text(Destination),
    answer(Reply, unit(case emptied(file:rename(From, To)) of
                           {error, Error} when Error =:= enotdir; Error =:= ebusy;
                                               Error =:= einval ->
                               {error, not_renamed(From, To, Error)};
                           Renamed ->
                               Renamed
                       end));
%% Report Appendix E.17: the link at the path, holding the target as it is
%% written, which may name nothing.
handle({'MakeSymlink', Path, Target, Reply}) ->
    answer(Reply, unit(file:make_symlink(text(Target), text(Path))));
%% Report Appendix E.17: a second name for a regular file. The target's
%% own entry is read, no link followed, since the host links a link's
%% name and not the file it leads to.
handle({'MakeHardLink', Path, Target, Reply}) ->
    Existing = text(Target),
    answer(Reply, case file:read_link_info(Existing, [raw]) of
                      {ok, #file_info{type = regular}} ->
                          unit(file:make_link(Existing, text(Path)));
                      {ok, _} ->
                          {error, not_regular};
                      Error ->
                          Error
                  end);
%% Report Appendix E.17: None for a path that names anything but a link.
handle({'ReadLink', Path, Reply}) ->
    answer(Reply, case file:read_link_all(text(Path)) of
                      {ok, Target} -> utf8_target(name_bytes(Target));
                      {error, einval} -> {ok, 'None'};
                      Error -> Error
                  end);
%% Report Appendix E.17: a new file, claimed by its name at once, or none:
%% one whose write fails is removed.
handle({'MakeFile', Path, Bytes, Reply}) ->
    Text = text(Path),
    answer(Reply, case file:open(Text, [write, exclusive, raw, binary]) of
                      {ok, _} = Opened ->
                          case done_on(Opened, fun(File) -> file:write(File, Bytes) end) of
                              {error, _} = Error -> gone(Text, Error);
                              Made -> Made
                          end;
                      Error ->
                          Error
                  end);
%% Report Appendix E.17: a directory of a new name in the parent, made as
%% makeDir makes one and so under the program's mask; its mode is set, and
%% it is seen to hold nothing, before its path is answered (temp_dir/1).
handle({'MakeTempDir', Parent, Reply}) ->
    answer(Reply, temp_dir(text(Parent)));
%% Report Appendix E.17: the modification time, kept to the second, as the
%% host sets it; the access time is left as it was. The host refuses a
%% time past its 64-bit seconds as a bad argument.
handle({'SetModified', Path, ModifiedMs, Reply}) ->
    Text = text(Path),
    answer(Reply, case file:read_file_info(Text, [raw, {time, posix}]) of
                      {ok, #file_info{atime = Atime}} ->
                          Info = #file_info{atime = Atime,
                                            mtime = floor_div(ModifiedMs, 1000)},
                          case file:write_file_info(Text, Info, [raw, {time, posix}]) of
                              {error, badarg} ->
                                  {error, {invalid, ["the time ", integer_to_list(ModifiedMs),
                                                     " is past the host's 64-bit seconds"]}};
                              Written ->
                                  unit(Written)
                          end;
                      Error ->
                          Error
                  end);
handle({'Copy', SourcePath, DestinationPath, Reply}) ->
    answer(Reply, done_on(ern_fs_open:opened(text(SourcePath), read),
                          fun(From) -> copied(From, text(DestinationPath)) end)).

%% Report Appendix E.17, §7.4, §12.5: the open file's process started, and
%% its answer, or `Left(AtLimit("error:system_limit"))` where the host's full
%% table of processes refuses it.
opened(Text, Deadline, Owner, Fs) ->
    Worker = erlang:self(),
    try erlang:spawn(fun() -> opening(Text, Owner, Worker, Fs) end) of
        OpenFile -> word_answered(OpenFile, Owner, Deadline)
    catch
        error:system_limit -> {'Left', ern_io:limited()}
    end.

%% Report Appendix E.17: the open file's word, where it comes before the
%% deadline: that it holds the file, which is recorded as opened, under its
%% owner, before it is let go on and its address given out
%% (ern_rt:opened_file/2), or the host's refusal. At the deadline the open
%% answers `Left(Timeout)`, and the open file, which no process can name
%% yet, is told that its file is let go, so that one the host opens after is
%% closed at once. It is told and not killed, since a kill while the host
%% opens its file would leave the file open (ern_fs_open).
%%
%% Report §6.9: the open file opens once it is recorded and before its
%% address is given out, so that a run its owner begins once the open has
%% answered is not the run that opened it, however late the open file runs
%% then (ern_rt:opened_now/1).
word_answered(OpenFile, Owner, Deadline) ->
    receive
        {OpenFile, opened} ->
            ern_rt:opened_file(OpenFile, Owner),
            ern_rt:opened_now(OpenFile),
            OpenFile ! go,
            {'Right', OpenFile};
        {OpenFile, refused, Error} ->
            {'Left', io_error(Error)}
    after ern_rt:remaining(Deadline) ->
        case ern_rt:remaining(Deadline) of
            0 ->
                OpenFile ! let_go,
                {'Left', 'Timeout'};
            _ ->
                word_answered(OpenFile, Owner, Deadline)
        end
    end.

%% Report Appendix E.17: the open file's process, linked to the file
%% system's process from its start (loop/0), and watching its owner from
%% then too, so that what an owner holds is what watches it (ern_rt:owned/1).
%% Report §6.9: the watch is the host's priority monitor, whose `DOWN` the
%% open file takes ahead of the requests already in its mailbox, so that
%% its owner's death makes none of them; a read the host is making then
%% returns first.
%%
%% Report Appendix E.17: it tells Worker whether it holds the file, and
%% waits for the word that its address is given out, or that the open's time
%% passed first, at which it closes the file and ends (word_answered/3).
opening(Text, Owner, Worker, Fs) ->
    link(Fs),
    MonitorRef = erlang:monitor(process, Owner, [priority]),
    case ern_fs_open:opened(Text, read) of
        {ok, File} ->
            Worker ! {erlang:self(), opened},
            receive
                go -> file_loop(File, Text, MonitorRef, infinity);
                let_go -> file:close(File)
            end;
        {error, Error} ->
            Worker ! {erlang:self(), refused, Error}
    end.

%% Report Appendix E.17: the open file's requests, one at a time, in the
%% order they came, each made whether or not its caller still waits, a
%% read of the file it opened, at the offset the read names, and its entry
%% as it is, its path the one the open was given; its owner's death, which
%% kills it (report §6.9); and a fault in an adapted address's function, or
%% a bad message's, which ends it (report §6.5, §8.4). Report §7.4: an
%% offset or a count below 0 is 0.
%%
%% An open file still references the bytes of the read it answered until
%% it is next collected, which one that waits is not; so once it has
%% answered and its mailbox holds nothing it takes, Wait 0, it is collected
%% before it waits, and holds none of the bytes it answered.
file_loop(File, Text, MonitorRef, Wait) ->
    receive
        {'ReadAt', Offset, Count, Reply} ->
            answer(Reply, read_at(File, max(Offset, 0), max(Count, 0))),
            file_loop(File, Text, MonitorRef, 0);
        {'StatOpen', Reply} ->
            answer(Reply, entry(Text, file:read_file_info(File, [raw, {time, posix}]))),
            file_loop(File, Text, MonitorRef, 0);
        {'DOWN', MonitorRef, process, _, _} ->
            exit({ern, killed});
        {'$ern_fault', Thrown} ->
            exit(ern_rt:fault_ended(Thrown))
    after Wait ->
        erlang:garbage_collect(),
        file_loop(File, Text, MonitorRef, infinity)
    end.

%% Report Appendix E.17, E.28: the bytes of the regular file the path names,
%% read from its start to its end, and at no offset, since some file
%% systems, FUSE's among them, have regular files that take none. A file is
%% read as it is when its size is read, in one piece, and what is written at
%% its end after that is the next read's. One that states no size, as the
%% kernel's do, is read in pieces up to its end (whole/2). Its calling
%% process is one no program can name (ern_fs_open).
-spec read(binary()) -> {ok, binary()} | {error, not_regular | badarg | file:posix()}.
read(Path) ->
    case ern_fs_open:opened(Path, read) of
        {ok, File} ->
            Read = case file:read_file_info(File, [raw]) of
                       {ok, #file_info{size = 0}} -> whole(File, []);
                       {ok, #file_info{size = Size}} -> stated(file:read(File, Size));
                       Failed -> Failed
                   end,
            _ = file:close(File),
            Read;
        Error ->
            Error
    end.

%% The bytes of a file cut to nothing after its size was read are none.
stated(eof) -> {ok, <<>>};
stated(Read) -> Read.

%% The bytes from where the file is read to, up to its end, Read holding the
%% pieces read so far, the last first. The host reads a piece until it has
%% its count or meets the end, so a piece with fewer bytes is the last.
whole(File, Read) ->
    case file:read(File, ?PIECE) of
        {ok, Bytes} when byte_size(Bytes) < ?PIECE -> {ok, joined([Bytes | Read])};
        {ok, Bytes} -> whole(File, [Bytes | Read]);
        eof -> {ok, joined(Read)};
        Error -> Error
    end.

%% Report Appendix E.17: up to Count bytes of the file from Offset,
%% fewer at its end and none past it, however large either is, read where
%% they lie. The host makes room for a read's count before it reads, and
%% refuses a read that would pass the largest offset a file may have, so
%% the host is asked at once for no more than the opened file's entry says
%% the file holds, or than ?PIECE where it states no size past the offset,
%% and for nothing past that offset.
%%
%% A count above ?PIECE is asked for at once up to the entry's size, which
%% joins no pieces: the rest, of a file that grew since, is read in pieces
%% only where that read came back full, the first no larger than that read
%% (pieces/5). Report §10: a read costs a fraction of the host's, its bytes
%% copied by no join but where a file outgrows its entry or states no size.
read_at(File, Offset, Count) when Count > ?PIECE, Offset < ?LAST_OFFSET ->
    case file:read_file_info(File, [raw]) of
        {ok, #file_info{size = Size}} when Size > Offset ->
            Asked = min(min(Count, Size - Offset), ?LAST_OFFSET - Offset),
            case file:pread(File, Offset, Asked) of
                {ok, Bytes} when byte_size(Bytes) =:= Asked, Asked < Count ->
                    pieces(File, Offset + Asked, Count - Asked, [Bytes], min(Asked, ?PIECE));
                {ok, Bytes} -> {ok, Bytes};
                eof -> {ok, <<>>};
                Error -> Error
            end;
        {ok, _} ->
            pieces(File, Offset, Count, [], ?PIECE);
        Error ->
            Error
    end;
read_at(File, Offset, Count) ->
    pieces(File, Offset, Count, [], ?PIECE).

%% Up to Count bytes from Offset, in pieces, Read holding the pieces read
%% so far, the last first: the first piece asks for no more than Most
%% bytes, each after it no more than ?PIECE, and none past the largest
%% offset. The host reads a piece until it has its count or a read of its
%% own answers none, so a piece with fewer bytes than it asked for ends at
%% the end of the file, a file of the host's that states no size among
%% them.
pieces(_File, Offset, Count, Read, _Most) when Count =:= 0; Offset >= ?LAST_OFFSET ->
    {ok, joined(Read)};
pieces(File, Offset, Count, Read, Most) ->
    Asked = min(min(Count, Most), ?LAST_OFFSET - Offset),
    case file:pread(File, Offset, Asked) of
        {ok, Bytes} when byte_size(Bytes) < Asked -> {ok, joined([Bytes | Read])};
        {ok, Bytes} -> pieces(File, Offset + Asked, Count - Asked, [Bytes | Read], ?PIECE);
        eof -> {ok, joined(Read)};
        Error -> Error
    end.

joined([]) -> <<>>;
joined([Bytes]) -> Bytes;
joined(Read) -> iolist_to_binary(lists:reverse(Read)).

%% Report Appendix E.17: the source, open at its start, copied into the file
%% at Destination. A destination that names nothing is made with the
%% source's permission bits less the program's mask, as cp(1) makes it, and
%% has them as it is made, so that no user they refuse can open it; one
%% that names a file keeps its own.
%%
%% The destination is opened without being cut, copied into from its start,
%% and cut where the copy ended (cut/2). A file copied onto itself, by one
%% path or by two, has each byte written over itself, and keeps its content.
%% A copy that fails midway leaves the source's bytes up to where it failed
%% and the destination's old bytes past them.
copied(From, Destination) ->
    case file:read_file_info(From, [raw]) of
        {ok, #file_info{mode = Mode}} ->
            done_on(ern_fs_open:opened(Destination, copy, Mode band 8#777),
                    fun(To) -> cut(file:copy(From, To), To) end);
        Error ->
            Error
    end.

%% A copy's answer, the destination cut where the copy ended, at the
%% position the copy left its handle at, where the copy was whole.
cut({ok, _} = Copied, To) ->
    case file:truncate(To) of
        ok -> Copied;
        Error -> Error
    end;
cut(Error, _) ->
    Error.

%% The answer of the work done on a file just opened, which is closed after
%% it: the open's error, the work's, or the close's, since the host may
%% report a write's failure at the close.
done_on({ok, File}, Work) ->
    case {Work(File), file:close(File)} of
        {{error, _} = Error, _} -> Error;
        {_, Closed} -> unit(Closed)
    end;
done_on(Error, _) ->
    Error.

%% Report Appendix E.17: the host says "not a directory" of a path that
%% names a regular file and of one that leads through it; the first names
%% something list does not work on, the second leads to nothing.
not_directory(Directory) ->
    case file:read_file_info(Directory, [raw]) of
        {ok, _} -> {error, not_regular};
        _ -> {error, enotdir}
    end.

%% Report Appendix E.17: why the host refused a rename. One of a directory
%% onto anything else, or of anything else onto a directory, is `NotAFile`.
%% The host says eisdir of the second (ern_io:host_error/2), and of both, by
%% how the paths end, enotdir, which it says too of a path that leads
%% through a file, or its error for a path that ends in `.` or `..`, ebusy
%% on Linux and einval elsewhere. It says einval too of a directory renamed
%% under itself, which the two paths show where both are written alike, and
%% elsewhere the error stands.
not_renamed(From, To, Error) ->
    case {is_directory(From), is_directory(To)} of
        {false, true} -> not_regular;
        {true, false} when Error =/= einval -> not_regular;
        {true, true} when Error =:= enotdir -> not_regular;
        _ when Error =:= einval -> under_itself(filename:split(From), From, To);
        _ -> Error
    end.

under_itself(Names, From, To) ->
    case lists:prefix(Names, filename:split(To)) of
        true ->
            {invalid, ["the path ", ern_io:quoted(To), " lies under ", ern_io:quoted(From),
                       ", the directory to rename"]};
        false -> einval
    end.

%% Whether the path names a directory, no link followed but where a
%% separator ends the path, or none where it names nothing.
is_directory(Path) ->
    case file:read_link_info(Path, [raw]) of
        {ok, #file_info{type = Type}} -> Type =:= directory;
        {error, _} -> none
    end.

%% Report Appendix E.17: a directory's removal, or a rename onto it,
%% `NotEmpty` where it holds an entry, which the host says eexist of.
emptied({error, eexist}) -> {error, not_empty};
emptied(Done) -> Done.

%% Every answer is Right(v) or Left(Io.Error).
answer(Reply, {ok, Value}) ->
    ern_rt:answer(Reply, {'Right', Value});
answer(Reply, {error, Error}) ->
    ern_rt:answer(Reply, {'Left', io_error(Error)}).

unit(ok) -> {ok, 'Unit'};
unit(Other) -> Other.

text({'Path', Bytes}) -> Bytes.

%% Report Appendix E.17, §12.1: a name that is not UTF-8 is no Path, so the
%% list answers NotUtf8 with the first such, in the order of their bytes.
named_entries(Directory, Names) ->
    case [Bytes || Bytes <- Names, not is_utf8(Bytes)] of
        [] -> entries(Directory, Names);
        [First | _] -> {error, {not_utf8, First}}
    end.

%% Whether the bytes are UTF-8, as a Path's and a String's are.
-spec is_utf8(binary()) -> boolean().
is_utf8(Bytes) ->
    is_binary(unicode:characters_to_binary(Bytes, utf8, utf8)).

%% A name the host gives as its bytes. The host gives a name decoded where
%% its names are UTF-8, and one that is not as its bytes; where they are
%% not, it gives every name's bytes.
-spec name_bytes(file:filename_all()) -> binary().
name_bytes(Name) when is_binary(Name) -> Name;
name_bytes(Name) ->
    case file:native_name_encoding() of
        utf8 -> unicode:characters_to_binary(Name);
        latin1 -> list_to_binary(Name)
    end.

%% Report Appendix E.17: each entry described as it is, a link as a link,
%% and one gone by the time it is described left out.
entries(Directory, Names) ->
    lists:foldl(fun(_, {error, _} = Error) ->
                        Error;
                   (EntryName, {ok, Acc}) ->
                        EntryText = filename:join(Directory, EntryName),
                        Info = file:read_link_info(EntryText, [raw, {time, posix}]),
                        case entry(EntryText, Info) of
                            {ok, Entry} -> {ok, [Entry | Acc]};
                            {error, enoent} -> {ok, Acc};
                            Error -> Error
                        end
                end, {ok, []}, lists:reverse(Names)).

%% Report Appendix E.17: Fs.Entry(path, modified, size, kind, mode, user),
%% modified in milliseconds and mode the permission bits alone, as setMode
%% takes them, where the host's mode holds the file's type too; stat
%% describes what the path leads to.
entry(Text) ->
    entry(Text, file:read_file_info(Text, [raw, {time, posix}])).

entry(Text, {ok, #file_info{type = Type, mtime = Seconds, size = Size, mode = Mode, uid = User}}) ->
    {ok, {'Entry', {'Path', Text}, Seconds * 1000, Size, kind(Type), Mode band 8#7777, User}};
entry(_, Error) ->
    Error.

%% Report Appendix E.17: Fs.Kind. The host's `other` is a named pipe or a
%% socket.
kind(regular) -> 'File';
kind(directory) -> 'Directory';
kind(symlink) -> 'Link';
kind(device) -> 'Device';
kind(_) -> 'Other'.

%% Report Appendix E.17: a link's target is a Path, whose text is UTF-8.
utf8_target(Bytes) ->
    case is_utf8(Bytes) of
        true -> {ok, {'Some', {'Path', Bytes}}};
        false -> {error, {not_utf8, Bytes}}
    end.

%% Report Appendix E.17: `ern-` and sixteen hexadecimal digits drawn at
%% random, drawn again where an entry has the name. A directory whose mode
%% or listing fails is removed; one found `held` (private/1), written into
%% by another as it was made, is left in its parent with that entry, and a
%% new name is drawn.
temp_dir(Parent) ->
    Name = <<"ern-", (binary:encode_hex(rand:bytes(8), lowercase))/binary>>,
    Directory = filename:join(Parent, Name),
    case file:make_dir(Directory) of
        ok ->
            case private(Directory) of
                ok ->
                    {ok, {'Path', Directory}};
                held ->
                    temp_dir(Parent);
                Error ->
                    _ = file:del_dir(Directory),
                    Error
            end;
        {error, eexist} ->
            temp_dir(Parent);
        Error ->
            Error
    end.

%% Report Appendix E.17: Directory's mode set to 0o700, its owner's alone,
%% and `ok` where it holds nothing then, as ern_private_dir:made/1
%% checks; `held` where another put an entry in it while its mode let them,
%% a link a later write would follow among them, the entry left where it
%% stands; or the host's reason where its mode could not be set or it could
%% not be read.
-spec private(binary()) -> ok | held | {error, file:posix()}.
private(Directory) ->
    case file:change_mode(Directory, 8#700) of
        ok ->
            case file:list_dir_all(Directory) of
                {ok, []} -> ok;
                {ok, _} -> held;
                Error -> Error
            end;
        Error ->
            Error
    end.

%% A file created whose write failed is removed, so that none is left.
gone(Text, Error) ->
    _ = file:delete(Text, [raw]),
    Error.

%% A mode as Ernest writes it in octal, `0o1777`.
octal(Mode) when Mode < 0 -> [$- | octal(-Mode)];
octal(Mode) -> ["0o", integer_to_list(Mode, 8)].

%% Seconds from milliseconds, rounded down, a time before the epoch too.
floor_div(Dividend, Divisor) when Dividend >= 0 -> Dividend div Divisor;
floor_div(Dividend, Divisor) -> -((-Dividend + Divisor - 1) div Divisor).

%% Report Appendix E.1: Io.Error for what the file module answers, the
%% runtime's own words for a file that is not regular, a directory that is
%% not empty, a name that is not UTF-8 and an argument the host cannot take
%% among them.
io_error(not_regular) -> 'NotAFile';
io_error(not_empty) -> 'NotEmpty';
io_error({not_utf8, Bytes}) -> {'NotUtf8', Bytes};
io_error({invalid, Text}) -> ern_io:invalid(Text);
io_error(Error) -> ern_io:host_error(Error, fun file:format_error/1).
