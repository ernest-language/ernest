%% Report §11.9: the host half of `ern unpack`, the foreign functions of
%% `Ernest.Unpack` (src/shell/ernest/unpack.ern), the job's Ernest, of
%% `Ernest.Unpack.Tree` (src/shell/ernest/unpack/tree.ern), what the named
%% packages need, and of `Ernest.Unpack.Rules`
%% (src/shell/ernest/unpack/rules.ern), the rules it shares with `ern
%% install`, which do the rest over `Fs` and `Crypto`. What `--download`
%% reads over the network is ern_download's.
%%
%% It answers the root package's entries, which the command read
%% (ern_cli:unpack/3); the entries of a named package's manifest, and the
%% lines on them, those that differ from the root package's and those of
%% `ern build`'s rule; what `--download` asks of an entry, and the root
%% package's manifest written with the entries it adds; an archive's
%% members, a regular file's bytes and its regular files written under a
%% directory, as the host's `erl_tar` reads them, a piece at a time
%% (read/3); the job's lock on `lib/.unpack`, held by the helper
%% (ern_os:job_locked/1); whether a `.beam` is named as a module §11.2 finds
%% first; and a `VERSION`'s form, by the one test `ern build` holds a named
%% package to (ern_package).
-module(ern_unpack).

-export([given/1, verbose/1, downloading/1, entries/0, is_downloading/0, entries_under/1,
         entries_in/1, entries_held/2, choice/2, taken/2, is_later/2, entry_text/1,
         entries_written/2, is_verbose/0, members/1, files/2, extracted/3, hold/1,
         is_found_first/1, held_version/1, version_of/1]).

-include_lib("builder/include/ern_build.hrl").

%% Report §11.9: an entry of a manifest, as `Ernest.Unpack.Rules.Entry`, its
%% name, its version, and its `url` and its `sha256` where it has them.
-type entry() :: {'Entry', binary(), binary(), ern_rt:option(binary()), ern_rt:option(binary())}.

%% Report §11.9: a package and the entries its manifest holds, as
%% `Ernest.Unpack.Tree.Package`, and an entry with the package whose
%% manifest holds it, as `Ernest.Unpack.Tree.Needed`.
-type package() :: {'Package', binary(), binary(), [entry()]}.
-type needed() :: {'Needed', entry(), package()}.

%% Report §11.9: the root package is the working directory, so its manifest
%% is named so.
-define(MANIFEST, "package.conf").

%% Report §11.9: what a package holds of its `VERSION`, as
%% `Ernest.Unpack.Rules.Held`.
-type held() :: 'NoVersion' | 'NotOfForm' | {'Version', binary(), binary()}.

%% Report §11.9: an archive as `erl_tar` reads it through read/3's reader:
%% the stream that inflates it, and none where the archive is read as it
%% stands; the inflated bytes read and not yet given; where the reader
%% stands, which is where `erl_tar` counts the first of them, a sparse
%% file's map left out (header_judged/2); whether the stream has given all
%% it will, and whether it broke; and whether the archive is read to be
%% judged or to be written. The calling process's dictionary holds it under
%% ?INFLATING while read/3 runs, since `erl_tar` gives its reader the same
%% handle at each call.
%%
%% Of an archive read to be judged it says too what `erl_tar` reads next
%% (judged/2): a header, the pax records or the long name a header
%% announced, or a member's bytes; the bytes of every such record and name
%% read of the archive (counted/2); and whether the records read since the
%% last member say that the next one is a sparse file.
-record(inflating, {stream = none :: zlib:zstream() | none,
                    pending = <<>> :: binary(),
                    at = 0 :: non_neg_integer(),
                    ended = false :: boolean(),
                    broken = false :: boolean(),
                    purpose :: judging | writing,
                    next = header :: header | records | name | contents,
                    announced = 0 :: non_neg_integer(),
                    is_sparse_next = false :: boolean()}).

-define(INFLATING, {?MODULE, inflating}).

%% Report §11.9: the two bounds of an archive's names and records.
%% ?ANNOUNCED_LIMIT bounds what `erl_tar` holds as it reads the archive: the
%% most it is given of pax records and long names together, 4 MiB. It reads
%% each of them whole, whatever its length, and keeps the records until
%% their member and each name until the archive's end. What else it reads is
%% small: a header, a file as it writes it in pieces of 64 KiB or less, and
%% a `VERSION` of at most 4 KiB.
%%
%% ?NAME_LIMIT bounds what the job holds as it judges a name, many times the
%% name's length: the longest a member's name may be, 4,096 bytes, past
%% which Linux takes no path.
-define(ANNOUNCED_LIMIT, (4 bsl 20)).
-define(NAME_LIMIT, 4096).

%% Report §11.9: the root package's entries, each of its form and the first
%% of its name, in the manifest's order, which the job reads once its run
%% has begun. Set once a job, as every persistent term is set at a launch
%% (docs/design/runtime.md).
-spec given([ern_package:entry()]) -> ok.
given(Entries) ->
    persistent_term:put({?MODULE, given}, Entries).

%% Report §11.9: whether the job, `ern unpack`, `ern install` or `ern
%% uninstall`, was given `--verbose`, which the rules the jobs share read
%% (`Ernest.Shell.Job.sayVerbose`). Set once a job, as given/1.
-spec verbose(boolean()) -> ok.
verbose(IsVerbose) ->
    persistent_term:put({?MODULE, verbose}, IsVerbose).

%% Report §11.9: whether `ern unpack` was given `--download`. Set once a job,
%% as given/1.
-spec downloading(boolean()) -> ok.
downloading(IsDownloading) ->
    persistent_term:put({?MODULE, downloading}, IsDownloading).

%% Report §11.9: the root package's entries, as given/1 was given them.
-spec entries() -> [entry()].
entries() ->
    values(persistent_term:get({?MODULE, given}, [])).

%% Report §11.9: whether the job downloads what `lib` lacks (downloading/1).
-spec is_downloading() -> boolean().
is_downloading() ->
    persistent_term:get({?MODULE, downloading}, false).

%% The entries as `Ernest.Unpack.Rules.Entry` values, and one such value as
%% ern_package takes an entry.
values(Entries) ->
    [{'Entry', list_to_binary(Name), list_to_binary(Version), ern_rt:option(Url),
      ern_rt:option(Sha256)}
     || #package_entry{name = Name, version = Version, url = Url, sha256 = Sha256} <- Entries].

entry({'Entry', Name, Version, Url, Sha256}) ->
    #package_entry{name = binary_to_list(Name), version = binary_to_list(Version),
                   url = given_or_none(Url), sha256 = given_or_none(Sha256)}.

given_or_none({'Some', Value}) -> Value;
given_or_none('None') -> none.

%% Report §11.9: the entries of their form that the manifest of the package's
%% directory Package holds, and that an archive's manifest holds, by its
%% text.
-spec entries_under({'Path', binary()}) -> [entry()].
entries_under({'Path', Package}) ->
    values(ern_package:entries_under(unicode:characters_to_list(Package))).

-spec entries_in(binary()) -> [entry()].
entries_in(Text) ->
    values(ern_package:entries_in(Text)).

%% Report §11.9: the lines on the entries of Packages, where the root
%% package's are Entries: those of the entries that differ from the root
%% package's, and those of `ern build`'s rule of a named package's entries
%% (ern_package:entries_held/3).
-spec entries_held([entry()], [package()]) -> {[binary()], [binary()]}.
entries_held(Entries, Packages) ->
    {Differing, Unmet} = ern_package:entries_held(
                           ?MANIFEST, [entry(Entry) || Entry <- Entries],
                           [{binary_to_list(Name), binary_to_list(Version),
                             [entry(Need) || Need <- Needs]}
                            || {'Package', Name, Version, Needs} <- Packages]),
    {[text(Line) || Line <- Differing], [text(Line) || Line <- Unmet]}.

%% Report §11.9: the line that refuses to choose between two entries of one
%% package, and none where there is nothing to choose (ern_package:choice/3).
-spec choice(needed(), needed()) -> ern_rt:option(binary()).
choice({'Needed', Entry, By}, {'Needed', OtherEntry, OtherBy}) ->
    case ern_package:choice(?MANIFEST, {said(By), entry(Entry)},
                            {said(OtherBy), entry(OtherEntry)}) of
        none -> 'None';
        Line -> {'Some', text(Line)}
    end.

said({'Package', Name, Version, _Needs}) ->
    binary_to_list(Name) ++ " " ++ binary_to_list(Version).

%% Report §11.9, §4.2: the refusal of Entry, which By's manifest holds,
%% where it names a namespace no package may take (ern_package:taken/2).
-spec taken(entry(), package()) -> ern_rt:option(binary()).
taken({'Entry', Name, Version, _Url, _Sha256}, By) ->
    case ern_package:taken([{binary_to_list(Name), binary_to_list(Version)}], said(By)) of
        [] -> 'None';
        [Line] -> {'Some', text(Line)}
    end.

%% Report §11.9: whether the version Version is later than Other.
-spec is_later(binary(), binary()) -> boolean().
is_later(Version, Other) ->
    ern_release:release(binary_to_list(Version)) > ern_release:release(binary_to_list(Other)).

%% Report §11.9: an entry as a manifest writes one (ern_package:entry_text/1).
-spec entry_text(entry()) -> binary().
entry_text(Entry) ->
    text(ern_package:entry_text(entry(Entry))).

%% Report §11.9: the root package's manifest written with Text, which holds
%% Entries, or why it is not (ern_package:entries_written/2).
-spec entries_written(binary(), [entry()]) -> {'Right', 'Unit'} | {'Left', binary()}.
entries_written(Text, Entries) ->
    try ern_package:entries_written(?MANIFEST, {Text, [entry(Entry) || Entry <- Entries]}) of
        ok -> {'Right', 'Unit'};
        changed -> {'Left', text([?MANIFEST, ": changed as ern unpack worked, so no entry is added;"
                                  " run it again"])}
    catch
        throw:{cli_error, Refusal} -> {'Left', text(Refusal)}
    end.

text(Text) ->
    unicode:characters_to_binary(Text).

%% Report §11.9: whether the job writes `--verbose`'s lines (verbose/1).
-spec is_verbose() -> boolean().
is_verbose() ->
    persistent_term:get({?MODULE, verbose}, false).

%% Report §11.9: the members of the archive Bytes, a tar archive compressed
%% by gzip, as `erl_tar` lists them, in the archive's order, each its name,
%% its kind, its mode and the bytes its header says it holds: a directory, a
%% regular file, tar's contiguous file among them, one of a kind the host
%% does not know, a pax global header among them, and any other, a sparse
%% file among them (header_judged/2). An archive the host cannot read is
%% answered with the host's reason, and so is one that holds a name the host
%% could not decode, a pax record's that is not UTF-8, in the words of the
%% header's that the host refuses (erl_tar:format_error/1).
-spec members(binary()) ->
          {'Right', [{'Member', binary(), 'Directory' | 'Regular' | 'Unknown' | 'Other',
                      integer(), non_neg_integer()}]}
              | {'Left', binary()}.
members(Bytes) ->
    case read(judging, Bytes, fun(Archive) -> erl_tar:table(Archive, [verbose]) end) of
        {ok, Listed} ->
            short_named(named(2, [{'Member', Name, kind(Kind), Mode, Size}
                                  || {Name, Kind, Size, _MTime, Mode, _Uid, _Gid} <- Listed]));
        {error, Reason} ->
            {'Left', reason(Reason)}
    end.

%% Report §11.9: Named, the archive's members as named/2 gives them, or the
%% host's reason for a name too long where one's is longer than ?NAME_LIMIT.
short_named({'Right', Members} = Named) ->
    case lists:any(fun({'Member', Name, _, _, _}) -> byte_size(Name) > ?NAME_LIMIT end, Members) of
        true -> {'Left', reason(enametoolong)};
        false -> Named
    end;
short_named(Left) ->
    Left.

kind(directory) -> 'Directory';
kind(regular) -> 'Regular';
kind(unknown) -> 'Unknown';
kind(_) -> 'Other'.

%% Report §11.9: the names and the bytes of the archive's regular files,
%% Names, which members/1 listed, as `erl_tar` extracts them into memory, in
%% the archive's order, a name given twice given twice; a reason as
%% members/1 answers one. Each file is held whole, and the job asks for its
%% `VERSION` alone, where no member of its name is longer than 4 KiB, and,
%% given `--download`, for its `package.conf`, where none is longer than 1
%% MiB. No other member is extracted, since in memory `erl_tar` faults on a
%% regular file after one whose name begins with `/`, a name §11.9 reads as
%% any other.
-spec files(binary(), [binary()]) -> {'Right', [{binary(), binary()}]} | {'Left', binary()}.
files(Bytes, Names) ->
    Files = [unicode:characters_to_list(Name) || Name <- Names],
    Extract = fun(Archive) -> erl_tar:extract(Archive, [memory, {files, Files}]) end,
    case read(judging, Bytes, Extract) of
        {ok, Extracted} -> named(1, Extracted);
        {error, Reason} -> {'Left', reason(Reason)}
    end.

%% Report §11.9: the archive's regular files Names, which members/1 listed,
%% written by `erl_tar` under the directory Dir, each at its name there, in
%% the archive's order, a name given twice written twice, each in pieces as
%% the archive is read; Io.Error for the host's reason, a file it could not
%% write among them, in `erl_tar`'s words. `erl_tar` gives each file its
%% member's mode and time, a set-user-ID bit among it, so Dir is one no
%% other user may reach until the job has set each file's mode.
-spec extracted(binary(), [binary()], {'Path', binary()}) -> {'Right', 'Unit'} | {'Left', term()}.
extracted(Bytes, Names, {'Path', Dir}) ->
    Options = [{cwd, filename:absname(unicode:characters_to_list(Dir))},
               {files, [unicode:characters_to_list(Name) || Name <- Names]}],
    case read(writing, Bytes, fun(Archive) -> erl_tar:extract(Archive, Options) end) of
        ok -> {'Right', 'Unit'};
        {error, Reason} when is_atom(Reason) ->
            {'Left', ern_io:host_error(Reason, fun erl_tar:format_error/1)};
        {error, Reason} -> {'Left', {'Other', reason(Reason)}}
    end.

%% Report §11.9: what Read answers of the archive Bytes, a tar archive
%% compressed by gzip, read as `erl_tar` reads one it is given whole with
%% `compressed` (open1/4): inflated where the whole of it inflates, and
%% else as it stands. Read is given a reader that inflates the archive a
%% piece at a time as `erl_tar` reads on, so that no more of it is held than
%% the piece `erl_tar` asks for; what `erl_tar` leaves unread is inflated
%% after it and let go, to learn whether the whole inflates.
read(Purpose, Bytes, Read) ->
    Stream = zlib:open(),
    try
        ok = zlib:inflateInit(Stream, 31, cut),
        Answer = answer(Read, more(#inflating{stream = Stream, purpose = Purpose}, Bytes)),
        case inflates_whole(get(?INFLATING)) of
            true -> Answer;
            false -> answer(Read, #inflating{pending = Bytes, ended = true, purpose = Purpose})
        end
    after
        erase(?INFLATING),
        zlib:close(Stream)
    end.

%% What Read answers of the archive Inflating holds, given a reader of it
%% (erl_tar:init/3), and where `erl_tar` raises, a value of a pax record it
%% cannot take among the reasons, that as its refusal.
answer(Read, Inflating) ->
    put(?INFLATING, Inflating),
    {ok, Reader} = erl_tar:init(?INFLATING, read, fun inflating/2),
    try
        Read(Reader)
    catch
        error:Raised -> {error, raised(Raised)}
    end.

%% Report §11.9: each call `erl_tar` makes of read/3's reader, answered as
%% the host's file of the inflated archive answers it (file:read/2,
%% file:position/2), a position past its end among them, after which a read
%% is at its end. `erl_tar` asks where the reader stands and for a position
%% after it, which the reader reaches by reading on, and for none before it
%% (skip_file/1, skip_unread/1), which is refused. A stream that breaks
%% answers an error, and so does a read that takes the archive's pax records
%% and long names past ?ANNOUNCED_LIMIT, and `erl_tar` reads no further.
inflating(position, {?INFLATING, {cur, 0}}) ->
    {ok, (get(?INFLATING))#inflating.at};
inflating(position, {?INFLATING, To}) when is_integer(To) ->
    case get(?INFLATING) of
        #inflating{at = At} when To < At ->
            {error, einval};
        #inflating{at = At} = Inflating ->
            case passed(Inflating, To - At) of
                #inflating{broken = true} = Passed ->
                    put(?INFLATING, Passed),
                    {error, eio};
                Passed ->
                    put(?INFLATING, Passed#inflating{next = header}),
                    {ok, To}
            end
    end;
inflating(position, {?INFLATING, _}) ->
    {error, einval};
inflating(read2, {?INFLATING, Count}) ->
    case counted(get(?INFLATING), Count) of
        #inflating{announced = Announced} when Announced > ?ANNOUNCED_LIMIT ->
            {error, efbig};
        Inflating ->
            {Answer, Left} = given_next(holding(Inflating, Count), Count),
            put(?INFLATING, Left),
            Answer
    end;
inflating(close, ?INFLATING) ->
    ok.

%% Report §11.9: Inflating with the Count bytes `erl_tar` reads next counted
%% where they are pax records or a long name, which it reads in one read, as
%% many as their header announces.
counted(#inflating{next = Next, announced = Announced} = Inflating, Count)
  when Next =:= records; Next =:= name ->
    Inflating#inflating{announced = Announced + Count};
counted(Inflating, _Count) ->
    Inflating.

%% What a read of Count bytes is answered of Inflating, which holds them or
%% all that is left (holding/2), and what is left after it.
given_next(#inflating{broken = true} = Inflating, _Count) ->
    {{error, eio}, Inflating};
given_next(#inflating{pending = <<>>} = Inflating, Count) when Count > 0 ->
    {eof, Inflating};
given_next(#inflating{pending = Pending, at = At, purpose = Purpose} = Inflating, Count) ->
    Given = min(Count, byte_size(Pending)),
    <<Bytes:Given/binary, Rest/binary>> = Pending,
    Left = Inflating#inflating{pending = Rest, at = At + Given},
    {Read, After} = case Purpose of
                        judging -> judged(Bytes, Left);
                        writing -> {Bytes, Left}
                    end,
    {{ok, Read}, After}.

%% Report §11.9: Bytes, the next `erl_tar` is given of an archive read to be
%% judged, and Inflating, what is left of it, with what `erl_tar` reads
%% after them. A header is known by its place alone, since pax records, a
%% name and a `VERSION` may be as long as one and hold any bytes. After a
%% header `erl_tar` reads what it announces in one read, or passes over it,
%% and then the next header.
judged(<<Block:512/binary>>, #inflating{next = header} = Inflating) ->
    header_judged(Block, Inflating);
judged(Records, #inflating{next = records, is_sparse_next = IsSparse} = Inflating) ->
    {Records, Inflating#inflating{next = header,
                                  is_sparse_next = IsSparse orelse is_sparse_by(Records)}};
judged(Bytes, Inflating) ->
    {Bytes, Inflating#inflating{next = header}}.

%% The header Block as `erl_tar` is given it, and Inflating, what is left
%% after it. Pax records, `x`, and a long name, `L` or `K`, come before
%% their member's header, and one of no byte is not read.
%%
%% A sparse file's header, GNU tar's own or one whose pax records say so, is
%% given as a named pipe's. So the host lists the member by its name as
%% neither a directory nor a regular file, and reads nothing of it: as a
%% sparse file it would hold the whole of the file in memory, its holes with
%% it (skip_file/1). An archive that is written was judged before and holds
%% none.
header_judged(<<_:124/binary, Size:12/binary, _:20/binary, Type, _/binary>> = Block, Inflating)
  when Type =:= $x; Type =:= $L; Type =:= $K ->
    Next = case {is_zero(Size), Type} of
               {true, _} -> header;
               {false, $x} -> records;
               {false, _} -> name
           end,
    {Block, Inflating#inflating{next = Next}};
header_judged(<<_:156/binary, Type, _/binary>> = Block,
              #inflating{is_sparse_next = IsSparse} = Inflating) ->
    Left = Inflating#inflating{next = contents, is_sparse_next = false},
    case Type of
        $S -> {as_pipe(Block), without_map(binary:at(Block, 482), Left)};
        _ when IsSparse -> {as_pipe(Block), Left};
        _ -> {Block, Left}
    end.

%% Whether a header's Size, octal digits among spaces and zero bytes, is 0,
%% as `erl_tar` reads one (parse_numeric/1), which refuses one it writes in
%% any other form.
is_zero(Size) ->
    lists:all(fun(Byte) -> lists:member(Byte, [$0, $\s, 0]) end, binary_to_list(Size)).

%% The header Block with a named pipe's type, `6`, and its checksum changed
%% by as much as its type. `erl_tar` compares it with the block's own sum,
%% of its bytes unsigned or signed (do_get_format/2), and so refuses the
%% header where the checksum that Block holds is not its sum. A checksum
%% that holds no octal number is left as it is, which it refuses too.
as_pipe(<<Before:148/binary, Sum:8/binary, Type, After/binary>> = Block) ->
    Digits = [Byte || <<Byte>> <= Sum, Byte =/= $\s, Byte =/= 0],
    try list_to_integer([$0 | Digits], 8) + $6 - Type of
        Changed ->
            Written = iolist_to_binary(io_lib:format("~8.8.0B", [Changed])),
            <<Before/binary, Written/binary, $6, After/binary>>
    catch
        error:badarg -> Block
    end.

%% Inflating without the blocks that carry on the map of a sparse file's
%% header, which stand between the header and the file's bytes and which the
%% header's size does not count, as Extended says, 1 where one follows
%% (parse_sparse_map/3).
without_map(1, Inflating) ->
    case holding(Inflating, 512) of
        #inflating{pending = <<Block:512/binary, Rest/binary>>} = Held ->
            without_map(binary:at(Block, 504), Held#inflating{pending = Rest});
        Held ->
            Held
    end;
without_map(_, Inflating) ->
    Inflating.

%% Whether Records, pax records split as `erl_tar` splits them
%% (parse_pax_record/1), say that the member after them is a sparse file: a
%% record of the name `GNU.sparse.`, which pax's sparse files carry, whose
%% member the host takes for a regular file that holds the map and what
%% stands between the holes.
is_sparse_by(Records) ->
    lists:any(fun(Record) ->
                  case binary:split(Record, <<" ">>, [trim_all]) of
                      [_, <<"GNU.sparse.", _/binary>>] -> true;
                      _ -> false
                  end
              end, binary:split(Records, <<"\n">>, [global])).

%% Inflating holding Count bytes of the inflated archive not yet given, or
%% all that is left of it where it ends first.
holding(#inflating{pending = Pending, ended = Ended} = Inflating, Count)
  when byte_size(Pending) >= Count; Ended ->
    Inflating;
holding(Inflating, Count) ->
    holding(more(Inflating, []), Count).

%% Inflating with Count bytes of the inflated archive passed over, each
%% piece let go as it is passed, its place past the end where it ends first.
passed(#inflating{pending = Pending, at = At} = Inflating, Count)
  when byte_size(Pending) >= Count ->
    <<_:Count/binary, Rest/binary>> = Pending,
    Inflating#inflating{pending = Rest, at = At + Count};
passed(#inflating{ended = true, at = At} = Inflating, Count) ->
    Inflating#inflating{pending = <<>>, at = At + Count};
passed(#inflating{pending = Pending, at = At} = Inflating, Count) ->
    Size = byte_size(Pending),
    passed(more(Inflating#inflating{pending = <<>>, at = At + Size}, []), Count - Size).

%% Inflating with the next piece the stream gives after what it holds,
%% Input the bytes the stream is given first, its end where the stream has
%% given all it will, and broken where it breaks (zlib:safeInflate/2).
more(#inflating{stream = Stream, pending = Pending} = Inflating, Input) ->
    try zlib:safeInflate(Stream, Input) of
        {continue, Piece} ->
            Inflating#inflating{pending = <<Pending/binary, (iolist_to_binary(Piece))/binary>>};
        {finished, Piece} ->
            Inflating#inflating{pending = <<Pending/binary, (iolist_to_binary(Piece))/binary>>,
                                ended = true};
        {need_dictionary, _, _} ->
            Inflating#inflating{ended = true, broken = true}
    catch
        error:_ -> Inflating#inflating{ended = true, broken = true}
    end.

%% Whether the whole of the archive inflates, as erl_tar's open1/4 asks:
%% what `erl_tar` left unread inflated and let go, and the stream ended
%% where its gzip says it ends (zlib:inflateEnd/1).
inflates_whole(#inflating{broken = true}) ->
    false;
inflates_whole(#inflating{ended = false} = Inflating) ->
    inflates_whole(more(Inflating#inflating{pending = <<>>}, []));
inflates_whole(#inflating{stream = Stream}) ->
    try zlib:inflateEnd(Stream) of
        ok -> true
    catch
        error:_ -> false
    end.

%% Items, each a tuple whose element at Position is a name as `erl_tar`
%% gives one, with each name as UTF-8; where the host could not decode a
%% name it gives what it decoded and the rest, and the answer is the reason
%% a header's name gives.
named(Position, Items) ->
    case lists:any(fun(Item) -> is_tuple(element(Position, Item)) end, Items) of
        true ->
            {'Left', reason({bad_header, invalid_string})};
        false ->
            {'Right', [setelement(Position, Item,
                                  unicode:characters_to_binary(element(Position, Item)))
                       || Item <- Items]}
    end.

%% The reason the host gives for an archive it cannot read or write, in one
%% line: `erl_tar`'s words, and where it raised (raised/1), what it raised,
%% cut short, since that may hold the archive's own bytes.
reason({raised, Raised}) ->
    unicode:characters_to_binary(io_lib:format("~0tP", [Raised, 10]));
reason(Reason) ->
    unicode:characters_to_binary(erl_tar:format_error(Reason)).

%% The reason of an archive where `erl_tar` raised Raised: the host's where
%% a call of its own answered one or refused its argument, and else what
%% was raised.
raised({badmatch, {error, Reason}}) -> Reason;
raised(badarg) -> badarg;
raised(Raised) -> {raised, Raised}.

%% Report §11.9, §11: the job's lock on the file at Path, held by the
%% calling process, which the job's own is, until it ends
%% (ern_os:job_locked/1); a name that reaches no regular file, which is not
%% opened, in §11's words, and any other failure in the host's, a link at
%% Path among them, which is refused and not followed.
-spec hold({'Path', binary()}) -> {'Right', 'Unit'} | {'Left', binary()}.
hold({'Path', Path}) ->
    case ern_os:job_locked(Path) of
        locked -> {'Right', 'Unit'};
        unopened -> {'Left', <<"is no regular file">>};
        {failed, Text} -> {'Left', unicode:characters_to_binary(Text)}
    end.

%% Report §11.9, §11.2: whether the `.beam` File names a module the host
%% finds before a package's: one of the host's own, preloaded or of an
%% application its installation holds, or of the toolchain's own Erlang or
%% a library's shim, each a module on the host's code path, which the run
%% has given the libraries' directories (ern_code:load_runtime/0). No atom
%% is made of the name.
-spec is_found_first(binary()) -> boolean().
is_found_first(File) ->
    Name = unicode:characters_to_list(File),
    lists:member(filename:rootname(Name), [atom_to_list(Module) || Module <- erlang:pre_loaded()])
        orelse code:where_is_file(Name) =/= non_existing.

%% Report §11.9: what the package's directory Package under `lib` holds of
%% its `VERSION` (ern_package:version_held/1), as `Ernest.Unpack.Rules.Held`.
-spec held_version({'Path', binary()}) -> held().
held_version({'Path', Package}) ->
    held(ern_package:version_held(unicode:characters_to_list(Package))).

%% Report §11.9: what an archive's `VERSION`, Bytes, holds, as
%% `Ernest.Unpack.Rules.Held`: one not of its form or the version it holds
%% (ern_package:version_of/1).
-spec version_of(binary()) -> held().
version_of(Bytes) ->
    held(ern_package:version_of(Bytes)).

%% Report §11.9: a `VERSION` read, its version as its numbers and as it is
%% written, `Version(numbers = "0.3.0", written = "0.3.0-dev")`.
held(absent) -> 'NoVersion';
held(not_of_form) -> 'NotOfForm';
held({version, Numbers, Written}) ->
    {'Version', list_to_binary(Numbers), list_to_binary(Written)}.
