%% The interface chunk "ErnI" of a compiled module, report §11.1: its name,
%% its format, how it is written and read, and the hash a dependent
%% records. The emitter writes it, and the compiler, the shell, the page
%% writer and the prelude's reading of the standard library read it, all
%% through here, so that the format has one owner.
-module(ern_interface).

-export([chunk_name/0, encode/2, read/1, recorded_build/1, written/1, identities/1, hash/1]).

-export_type([chunk/0]).

-include_lib("checker/include/ern_types.hrl").

-define(CHUNK, <<"ErnI">>).
-define(FORMAT, 17).

-type chunk() :: #{format := pos_integer(), interface := #interface{}, source_hash := binary(),
                   deps := [{[atom()], binary()}], references => [{[atom()], binary()}],
                   compiler => binary(), stdlib => binary() | none,
                   source_path => binary(), targets => [[atom(), ...]],
                   builds_functions => boolean()}.

-spec chunk_name() -> binary().
chunk_name() ->
    ?CHUNK.

%% The chunk's bytes: the build's facts beside the interface, normalized,
%% and the format they are written in, a map's keys in their own order, so
%% that one build's bytes are the next's.
-spec encode(map(), #interface{}) -> binary().
encode(Facts, Interface) ->
    term_to_binary(Facts#{format => ?FORMAT, interface => normalized(Interface, keep)},
                   [deterministic]).

%% A chunk of another format, from another version of the compiler, reads
%% as an error, which makes the module stale (report §11.1) and which a
%% run refuses in §11.2's words, naming the build it records
%% (recorded_build/1), as it refuses a form another build of `ern` wrote in
%% this format (ern_cli).
-spec read(binary()) -> {ok, chunk()} | {error, string()}.
read(Beam) ->
    case ern_chunk:read(Beam, ?CHUNK) of
        {ok, Chunk} ->
            %% data alone, since a `.erc` may come from anywhere (ern_chunk),
            %% and a chunk of another format, or an interface that is not of
            %% the kinds a build writes (is_of_kind/1) or holds a name no
            %% source holds (ern_chunk:term/1), is another build's
            try
                {ok, #{format := ?FORMAT, interface := Written} = Read} = ern_chunk:term(Chunk),
                true = is_of_kind(Written),
                {ok, Read#{interface => interface(Written)}}
            catch _:_ ->
                {error, "compiled by another build of ern"}
            end;
        _ ->
            {error, "not a compiled module"}
    end.

%% Report §11.2: the build of `ern` a chunk of this format or of another
%% records, which a run names where it refuses the form; none where it
%% records none, and error where Beam holds no chunk, as read/1 says. The
%% chunk is read as data alone, and nothing of it is trusted but a binary
%% in a map's `compiler` field, so its names are not checked: a chunk that
%% read/1 refuses for one still names its build. No release has compressed
%% the chunk (ern_chunk:uncompressed/1).
-spec recorded_build(binary()) -> {ok, binary() | none} | error.
recorded_build(Beam) ->
    case ern_chunk:read(Beam, ?CHUNK) of
        {ok, Chunk} ->
            case ern_chunk:uncompressed(Chunk) of
                {ok, #{compiler := Build}} when is_binary(Build) -> {ok, Build};
                _ -> {ok, none}
            end;
        _ ->
            error
    end.

%% Report §11.1: an interface as its chunk holds it and a read gives it
%% back, its variables numbered as the chunk numbers them, which is what
%% a dependent is checked against whether the build reads it from the
%% `.erc` or has it from the module's check (ern_build).
-spec written(#interface{}) -> #interface{}.
written(Interface) ->
    interface(normalized(Interface, keep)).

interface({interface, Namespace, Types, Values, Lets, PrivateTypes, BackEnd, PrivateValues,
           Params, Aliases, PrivateNames}) ->
    #interface{namespace = Namespace, types = maps:from_list(Types),
               values = maps:from_list(Values), lets = Lets,
               private_types = maps:from_list(PrivateTypes),
               back_end = maps:from_list(BackEnd),
               private_values = maps:from_list(PrivateValues),
               params = maps:from_list(Params), aliases = maps:from_list(Aliases),
               private_names = maps:from_list(PrivateNames)}.

%% Report §11.1: whether an interface as its chunk holds it, normalized/2's,
%% is of the kinds a build writes in every part: each name an atom, and
%% each other value as include/ern_types.hrl says it, since what reads an
%% interface reads it as it stands. A part that is no list where one stands
%% raises, which read/1 takes as false.
is_of_kind({interface, Namespace, Types, Values, Lets, PrivateTypes, BackEnd, PrivateValues,
            Params, Aliases, PrivateNames}) ->
    ern_namespace:is_name(Namespace)
        andalso is_table(fun is_type_info/1, Types)
        andalso is_table(fun is_scheme/1, Values)
        andalso lists:all(fun ern_namespace:is_name/1, Lets)
        andalso is_table(fun is_type_info/1, PrivateTypes)
        andalso is_table(fun is_back_end/1, BackEnd)
        andalso is_table(fun is_private_value/1, PrivateValues)
        andalso is_table(fun are_atoms/1, Params)
        andalso is_table(fun is_alias_info/1, Aliases)
        andalso lists:all(fun is_private_name/1, PrivateNames);
is_of_kind(_) ->
    false.

%% Whether Pairs are each a qualified name and a value that Is holds of.
is_table(Is, Pairs) ->
    lists:all(fun({QualifiedName, Value}) ->
                  ern_namespace:is_name(QualifiedName) andalso Is(Value)
              end, Pairs).

is_type_info(#type_info{qualified_name = QualifiedName, params = Params, param_names = ParamNames,
                        constructors = Constructors, abstract = IsAbstract, foreign = IsForeign,
                        equality = Equality, derives = Derives}) ->
    ern_namespace:is_name(QualifiedName) andalso are_variables(Params)
        andalso are_atoms(ParamNames) andalso lists:all(fun is_constructor/1, Constructors)
        andalso is_boolean(IsAbstract) andalso is_boolean(IsForeign)
        andalso lists:all(fun is_boolean/1, Equality) andalso is_atom(Derives);
is_type_info(_) ->
    false.

is_alias_info(#alias_info{qualified_name = QualifiedName, params = Params,
                          param_names = ParamNames, body = Body}) ->
    ern_namespace:is_name(QualifiedName) andalso are_variables(Params)
        andalso are_atoms(ParamNames) andalso is_type(Body);
is_alias_info(_) ->
    false.

%% A constructor's scheme is over its fields, and the exhaustiveness check
%% makes a pattern for each that its arity counts.
is_constructor(#constructor_info{name = Name, qualified_name = QualifiedName,
                                 type_qualified_name = TypeName, fields = Fields,
                                 tag_arity = TagArity, scheme = #scheme{type = Type} = Scheme}) ->
    FieldCount = case Type of
                     {tfn, FieldTypes, _, _} -> length(FieldTypes);
                     _ -> 0
                 end,
    AreFields = case Fields of
                    none -> TagArity =:= 0;
                    positional -> TagArity =:= 1;
                    {named, Names} -> are_atoms(Names) andalso length(Names) =:= TagArity
                end,
    is_atom(Name) andalso ern_namespace:is_name(QualifiedName)
        andalso ern_namespace:is_name(TypeName) andalso AreFields
        andalso TagArity =:= FieldCount andalso is_scheme(Scheme);
is_constructor(_) ->
    false.

is_scheme(#scheme{quantified = Quantified, type = Type, names = Names,
                  requirement = Requirement}) ->
    lists:all(fun({Id, Restrictions}) -> is_integer(Id) andalso are_atoms(Restrictions) end,
              Quantified)
        andalso is_type(Type)
        andalso lists:all(fun({Id, Name}) -> is_integer(Id) andalso is_atom(Name) end,
                          maps:to_list(Names) ++ Requirement);
is_scheme(_) ->
    false.

is_type({tvar, Id}) -> is_integer(Id);
is_type({tcon, QualifiedName, Args}) ->
    ern_namespace:is_name(QualifiedName) andalso lists:all(fun is_type/1, Args);
is_type({ttuple, Elements}) -> lists:all(fun is_type/1, Elements);
is_type({tfn, Params, Effect, Result}) ->
    lists:all(fun is_type/1, Params) andalso (Effect =:= none orelse is_type(Effect))
        andalso is_type(Result);
is_type(_) -> false.

is_back_end(#back_end{identity = Identity, reach = {Bindings, Foreign}, position = Position,
                      term = Term, shim = Shim}) ->
    (is_hash(Identity) orelse Identity =:= foreign orelse Identity =:= undefined)
        andalso is_table(fun is_hash/1, Bindings)
        andalso lists:all(fun ern_namespace:is_name/1, Foreign)
        andalso (is_integer(Position) orelse Position =:= undefined)
        andalso case Term of
                    {term, _} -> true;
                    _ -> Term =:= none
                end
        andalso case Shim of
                    {Module, Function} -> is_atom(Module) andalso is_atom(Function);
                    _ -> Shim =:= none
                end;
is_back_end(_) ->
    false.

is_hash(Hash) -> is_binary(Hash) andalso byte_size(Hash) =:= 32.

is_private_value({Kind, Namespace}) -> is_atom(Kind) andalso ern_namespace:is_name(Namespace);
is_private_value(_) -> false.

is_private_name({{type, QualifiedName}, Kind}) ->
    ern_namespace:is_name(QualifiedName) andalso is_atom(Kind);
is_private_name({{constructor, QualifiedName}, TypeName}) ->
    ern_namespace:is_name(QualifiedName) andalso ern_namespace:is_name(TypeName);
is_private_name(_) ->
    false.

are_variables(Params) ->
    lists:all(fun({tvar, Id}) -> is_integer(Id) end, Params).

are_atoms(Names) ->
    lists:all(fun is_atom/1, Names).

%% Report §11.1, Appendix H: the hash of each of an interface's definitions,
%% `foreign` for a foreign declaration, by qualified name.
-spec identities(#interface{}) -> #{[atom()] => binary() | foreign}.
identities(#interface{back_end = BackEnd}) ->
    #{QualifiedName => Identity
      || QualifiedName := #back_end{identity = Identity} <- BackEnd, Identity =/= undefined}.

%% The hash a dependent records, which leaves the definitions' hashes out,
%% and their reaches, which follow from them: a change to a dependency's
%% bodies recompiles a dependent only where it changes a hash the
%% dependent's forms reference, which the build compares (report §11.1).
%% It holds the number of each value a dependent may name, since a
%% dependent's code calls the function of that number, and the numbers of
%% the module's private functions, which no dependent calls, it leaves out;
%% the value of each binding compiled to its value, which a dependent's
%% code holds (§11.1); and the host's function each exported foreign
%% declaration of the standard library's names, which a dependent's code
%% calls (§11.1).
%%
%% It leaves out the module's private functions and bindings, the names of
%% its private types and aliases, and its parameters' names, which a
%% dependent names only in a refusal (§11.5), so that a change to them
%% recompiles no dependent. An exported alias's body is in it, since a
%% dependent's types are its expansion (§3.12).
-spec hash(#interface{}) -> binary().
hash(#interface{values = Values, back_end = BackEnd} = Interface) ->
    Called = fun(QualifiedName, Position) ->
                     case is_map_key(QualifiedName, Values) of
                         true -> Position;
                         false -> undefined
                     end
             end,
    Held = #{QualifiedName => Kept
             || QualifiedName := #back_end{position = Position} = Facts <- BackEnd,
                Kept <- [Facts#back_end{identity = undefined, reach = {[], []},
                                        position = Called(QualifiedName, Position)}],
                Kept =/= #back_end{}},
    Bodiless = Interface#interface{back_end = Held, private_values = #{}, params = #{},
                                   private_names = #{}},
    crypto:hash(sha256, term_to_binary(normalized(Bodiless, strip))).

%% Quantified variables renumbered and maps as sorted lists, so that equal
%% interfaces have equal bytes (report §11.1). VariableNames, keep or
%% strip: the hash leaves the variables' names out, since a renamed
%% annotation changes no dependent.
normalized(#interface{namespace = Namespace, types = Types, values = Values, lets = Lets,
                      private_types = PrivateTypes, back_end = BackEnd,
                      private_values = PrivateValues, params = Params, aliases = Aliases,
                      private_names = PrivateNames},
           VariableNames) ->
    {interface, Namespace,
     lists:sort([{QualifiedName, normalized_type(TypeInfo, VariableNames)}
                 || {QualifiedName, TypeInfo} <- maps:to_list(Types)]),
     lists:sort([{QualifiedName, normalized_scheme(Scheme, #{}, VariableNames)}
                 || {QualifiedName, Scheme} <- maps:to_list(Values)]),
     lists:sort(Lets),
     %% report §11.1: a change to a private type an exported declaration
     %% names changes how a dependent describes a value of it, so it is in
     %% the hash
     lists:sort([{QualifiedName, normalized_type(TypeInfo, VariableNames)}
                 || {QualifiedName, TypeInfo} <- maps:to_list(PrivateTypes)]),
     lists:sort(maps:to_list(BackEnd)),
     lists:sort(maps:to_list(PrivateValues)),
     lists:sort(maps:to_list(Params)),
     lists:sort([{QualifiedName, normalized_alias(AliasInfo, VariableNames)}
                 || {QualifiedName, AliasInfo} <- maps:to_list(Aliases)]),
     lists:sort(maps:to_list(PrivateNames))}.

%% Report §3.12: an alias's parameters numbered by place, and its body over
%% the same numbers, the names its declaration writes left out of the hash.
normalized_alias(#alias_info{params = Params, param_names = ParamNames, body = Body} = AliasInfo,
                 VariableNames) ->
    Numbers = maps:from_list([{Id, Number} || {Number, {tvar, Id}} <- lists:enumerate(Params)]),
    AliasInfo#alias_info{params = [{tvar, maps:get(Id, Numbers)} || {tvar, Id} <- Params],
                         param_names = case VariableNames of
                                           keep -> ParamNames;
                                           strip -> []
                                       end,
                         body = renumber(Body, Numbers)}.

%% A type's parameters numbered by place, and its constructors' schemes
%% over the same numbers; the names its declaration writes are left out of
%% the hash, as a value's variables' are.
normalized_type(#type_info{params = Params, param_names = ParamNames,
                           constructors = Constructors} = TypeInfo, VariableNames) ->
    Numbers = maps:from_list([{Id, Number} || {Number, {tvar, Id}} <- lists:enumerate(Params)]),
    TypeInfo#type_info{
      params = [{tvar, maps:get(Id, Numbers)} || {tvar, Id} <- Params],
      param_names = case VariableNames of
                        keep -> ParamNames;
                        strip -> []
                    end,
      constructors = [Constructor#constructor_info{
                        scheme = normalized_scheme(Scheme, Numbers, VariableNames)}
                      || #constructor_info{scheme = Scheme} = Constructor <- Constructors]}.

%% Given: the numbers some quantified variables have already, a type's
%% parameters; the rest are numbered after them in the order quantified.
normalized_scheme(#scheme{quantified = Quantified, type = Type, names = Names,
                          requirement = Requirement}, Given, VariableNames) ->
    Rest = [Id || {Id, _} <- Quantified, not is_map_key(Id, Given)],
    Numbers = maps:merge(Given, maps:from_list([{Id, maps:size(Given) + Number}
                                                || {Number, Id} <- lists:enumerate(Rest)])),
    #scheme{quantified = [{maps:get(Id, Numbers), Restrictions}
                          || {Id, Restrictions} <- Quantified],
            type = renumber(Type, Numbers),
            %% report §4.9, §11.1: a declaration's requirement is in its
            %% interface, over the scheme's own variables
            requirement = [{maps:get(Id, Numbers), Member} || {Id, Member} <- Requirement],
            names = case VariableNames of
                        keep -> maps:from_list([{maps:get(Id, Numbers), Name}
                                                || {Id, Name} <- maps:to_list(Names)]);
                        strip -> #{}
                    end}.

renumber({tvar, Id}, Numbers) ->
    {tvar, maps:get(Id, Numbers, Id)};
renumber({tcon, QualifiedName, Args}, Numbers) ->
    {tcon, QualifiedName, [renumber(Arg, Numbers) || Arg <- Args]};
renumber({ttuple, Elements}, Numbers) ->
    {ttuple, [renumber(Element, Numbers) || Element <- Elements]};
renumber({tfn, Params, Effect, Result}, Numbers) ->
    {tfn, [renumber(Param, Numbers) || Param <- Params], renumber(Effect, Numbers),
     renumber(Result, Numbers)};
renumber(Type, _) ->
    Type.
