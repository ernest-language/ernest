%% Report §11.1, §11.4, EEP 48: the documentation chunk "Docs" of a compiled
%% module, which `ern doc`, the shell's `:doc` and the host's own tools
%% read: how it is built from a checked module, and how it is read back.
-module(ern_docs).

-export([chunk_name/0, read/1, blocks/2, build/4, member_form/4, member_heading/3,
         written_params/1, typed_items/3, type_lines/2]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").

-spec chunk_name() -> binary().
chunk_name() ->
    <<"Docs">>.

%% A compiled module's documentation, each entry under its name as the
%% program writes it, the host's names that function_atom/1 marks without
%% their `$`. A chunk of another format or of another shape, from another
%% version of the compiler, reads as an error, and so does a module without
%% the chunk.
-spec read(binary()) -> {ok, tuple()} | {error, string()}.
read(Beam) ->
    case ern_chunk:read(Beam, chunk_name()) of
        {ok, Chunk} ->
            %% data alone, since a `.erc` may come from anywhere (ern_chunk)
            case ern_chunk:term(Chunk) of
                {ok, Docs} -> of_shape(Docs);
                error -> another_version()
            end;
        _ ->
            {error, "the module has no documentation chunk"}
    end.

%% Report §11.1: the documentation Docs where each part a job reads is as
%% build/4 writes it, since a `.erc` may come from anywhere: of its kind,
%% each text and each name in it one a source can hold (§2.1), since `ern
%% doc` and `:doc` write them to a terminal as they are, and each doc block
%% with its lines' numbers, one for each line of its text, which
%% `Code.docBlocks` pairs (E.28).
of_shape(Docs) ->
    case is_documentation(Docs) of
        true -> {ok, setelement(7, Docs, [as_written(Entry) || Entry <- element(7, Docs)])};
        false -> another_version()
    end.

as_written({{function, 'module_info$', Arity}, _, _, _, _} = Entry) ->
    setelement(1, Entry, {function, module_info, Arity});
as_written({{function, 'record_info$', Arity}, _, _, _, _} = Entry) ->
    setelement(1, Entry, {function, record_info, Arity});
as_written(Entry) ->
    Entry.

another_version() ->
    {error, "the documentation chunk is of another compiler version"}.

is_documentation({docs_v1, _, ernest, _, ModuleDoc, #{} = ModuleMeta, Entries}) ->
    is_doc(ModuleDoc) andalso are_lines_numbered(ModuleDoc, ModuleMeta)
        andalso is_list_of(fun is_entry/1, Entries);
is_documentation(_) ->
    false.

is_entry({{Kind, Name, Arity}, _, Signature, Doc, Meta}) ->
    lists:member(Kind, [type, function]) andalso is_name(Name) andalso is_integer(Arity)
        andalso is_list_of(fun is_text/1, Signature) andalso is_doc(Doc) andalso is_meta(Meta)
        andalso are_lines_numbered(Doc, Meta);
is_entry(_) ->
    false.

is_meta(#{} = Meta) ->
    is_list_of(fun is_name/1, maps:get(params, Meta, []))
        andalso is_list_of(fun is_item/1, maps:get(items, Meta, []))
        andalso is_member(maps:get(member, Meta, none));
is_meta(_) ->
    false.

%% Report §2.2, §11.1: whether the metadata beside a doc numbers each line
%% of its text, one number for each, or none for documentation that stands
%% in no doc block, a derived member's (§3.5); it holds no numbers where
%% there is no doc.
are_lines_numbered(#{<<"en">> := Text}, #{lines := Lines}) ->
    is_list_of(fun(Line) -> is_integer(Line) andalso Line > 0 end, Lines)
        andalso (Lines =:= [] orelse length(Lines) =:= length(text_lines(Text)));
are_lines_numbered(#{<<"en">> := _}, _) ->
    false;
are_lines_numbered(_, Meta) ->
    not is_map_key(lines, Meta).

%% Report §2.2: a doc block's lines, its text parted at its line feeds.
text_lines(Text) ->
    binary:split(Text, <<"\n">>, [global]).

is_member(#{type := Type, name := Name, heading := Heading}) ->
    is_name(Type) andalso is_name(Name) andalso is_text(Heading);
is_member(Member) ->
    Member =:= none.

is_item(#{kind := constructor, name := Name, doc := Doc, fields := Fields} = Item) ->
    is_name(Name) andalso is_text_or_none(Doc) andalso are_item_lines_numbered(Doc, Item)
        andalso is_list_of(fun is_field/1, Fields);
is_item(_) ->
    false.

is_field(#{name := Name, type := Type, doc := Doc} = Field) ->
    is_name(Name) andalso is_text(Type) andalso is_text_or_none(Doc)
        andalso are_item_lines_numbered(Doc, Field);
is_field(_) ->
    false.

%% A constructor's or a field's doc, its text or none, with its lines'
%% numbers, as are_lines_numbered/2 has a declaration's.
are_item_lines_numbered(none, Item) -> are_lines_numbered(none, Item);
are_item_lines_numbered(Text, Item) -> are_lines_numbered(#{<<"en">> => Text}, Item).

is_doc(#{<<"en">> := Text}) -> is_text(Text);
is_doc(Doc) -> Doc =:= none.

is_text_or_none(Text) -> Text =:= none orelse is_text(Text).

is_name(Name) -> is_atom(Name) andalso is_text(atom_to_binary(Name)).

is_text(Text) when is_binary(Text) ->
    case unicode:characters_to_list(Text) of
        Chars when is_list(Chars) -> not lists:any(fun ern_literal:is_in_no_source/1, Chars);
        _ -> false
    end;
is_text(_) ->
    false.

%% Report §2.2, Appendix E.28: the doc blocks that Docs, a module's
%% documentation as read/1 gives it, records of the module at Namespace,
%% in the source's order: each by what it documents, the module's block by
%% its namespace, a declaration's and a constructor's by their qualified
%% names, a member's its type's name and its own, and a named field's by
%% its constructor's qualified name and its own; and each line by its
%% number and its text. Documentation that stands in no doc block, a
%% derived member's, is none.
-spec blocks([atom()], tuple()) -> [{string(), [{pos_integer(), binary()}]}].
blocks(Namespace, {docs_v1, _, ernest, _, ModuleDoc, ModuleMeta, Entries}) ->
    Prefix = ern_namespace:text(Namespace),
    block(Prefix, ModuleDoc, ModuleMeta)
        ++ lists:append([entry_blocks(Prefix, Entry) || Entry <- Entries]).

entry_blocks(Prefix, {{_, Name, _}, _, _, Doc, Meta}) ->
    block(Prefix ++ "." ++ atom_to_list(Name), Doc, Meta)
        ++ lists:append([item_blocks(Prefix, Item) || Item <- maps:get(items, Meta, [])]).

item_blocks(Prefix, #{name := Name, doc := Doc, fields := Fields} = Item) ->
    Constructor = Prefix ++ "." ++ atom_to_list(Name),
    block(Constructor, item_text(Doc), Item)
        ++ lists:append([block(Constructor ++ "." ++ atom_to_list(FieldName),
                               item_text(FieldDoc), Field)
                         || #{name := FieldName, doc := FieldDoc} = Field <- Fields]).

block(Name, #{<<"en">> := Text}, #{lines := [_ | _] = Lines}) ->
    [{Name, lists:zip(Lines, text_lines(Text))}];
block(_Name, _Doc, _Meta) ->
    [].

item_text(none) -> none;
item_text(Text) -> #{<<"en">> => Text}.

%% Whether List is a proper list, each element of which Is holds of.
is_list_of(Is, [Element | Rest]) -> Is(Element) andalso is_list_of(Is, Rest);
is_list_of(_, Rest) -> Rest =:= [].

%% Report §11.1, EEP 48: the module's documentation, read by `ern doc`
%% (§11.4) and by the host's own tools. One entry per declaration §11.4
%% renders, in source order: its signature as the page shows it, a
%% member's its form (member_form/4), its doc block verbatim, and, for a
%% type, its constructors and their fields in the metadata, an abstract
%% type's marked private, for a function its parameters' names, and for a
%% member its type as its first operand has it, its name and its heading
%% (member_heading/3), so a reader of the chunk needs no markdown.
%% SourceName is the source file's name.
%%
%% Beside each doc, the module's, an entry's, a constructor's and a
%% field's, its metadata holds `lines`, the line in the source each line of
%% its text stands on (§2.2, Appendix E.28). EEP 48 leaves the metadata to
%% the chunk's writer, so the host's tools read the chunk as before. A
%% derived member's documentation stands in no doc block, and its `lines`
%% are none.
-spec build([atom()], [tuple()], ern_typecheck:env(), binary()) -> tuple().
build(Namespace, Declarations, Env, SourceName) ->
    {ModuleDoc, ModuleMeta} =
        case [{Text, Lines} || #module_doc{text = Text, lines = Lines} <- Declarations] of
            [{Text, Lines} | _] -> {#{<<"en">> => Text}, #{source => SourceName, lines => Lines}};
            [] -> {none, #{source => SourceName}}
        end,
    {docs_v1, erl_anno:new(0), ernest, <<"text/markdown">>, ModuleDoc, ModuleMeta,
     [doc_entry(Declaration, Namespace, Env)
      || Declaration <- Declarations, documented(Declaration)]}.

doc_entry(Declaration, Namespace, Env) ->
    {Line, _, _} = ern_diagnostic:span(ern_ast:span(Declaration)),
    {Key, Declared} = doc_key(Declaration, Env),
    Described = doc_meta(Declaration, Declared, Namespace, Env),
    Meta = case doc_exported(Declaration) of
               true -> Described;
               false -> Described#{private => true}
           end,
    {Doc, Lined} = case ern_ast:doc(Declaration) of
                       {undefined, _} -> {none, Meta};
                       {Text, Lines} -> {#{<<"en">> => Text}, Meta#{lines => Lines}}
                   end,
    {Key, erl_anno:new(Line),
     doc_signature(Declaration, Declared, Namespace, Env), Doc, Lined}.

%% A type declaration is a type entry; everything else is a function entry,
%% under its Ernest name, its qualified name as the checker keys it past
%% the module's namespace, a member's its type's name and its own joined by
%% `.`, `Int.compare` for `fn Int.compare` in int.ern too (Appendix H); and
%% the arity of its unit's function, a requirement's members after its
%% parameters (report §4.9); with the member the checker takes the
%% declaration for, its type's qualified name and its own, or none. The
%% unit names its functions by their position (§11.1); the documentation
%% names them as the program does. The names the host gives every module,
%% `module_info` and `record_info`, get a `$`, as no Ernest name can spell,
%% so that the host's own documentation tools, which read the chunk, do
%% not take one for the host's function.
doc_key(#type_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#abstract_declaration{declaration = #type_declaration{name = Name, params = Params}}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#foreign_type_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#alias_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#fn_declaration{params = Params, requirement = Requirement} = Declaration, Env) ->
    function_key(Declaration, length(Params) + length(Requirement), Env);
doc_key(#foreign_fn_declaration{params = Params, scheme = #scheme{requirement = Requirement}}
            = Declaration, Env) ->
    function_key(Declaration, length(Params) + length(Requirement), Env);
doc_key(#let_declaration{} = Declaration, Env) ->
    function_key(Declaration, 0, Env).

function_key(Declaration, Arity, Env) ->
    {QualifiedName, Declared} = ern_typecheck:declared_member(Declaration, Env),
    {{function, function_atom(lists:last(QualifiedName)), Arity}, Declared}.

function_atom(module_info) -> 'module_info$';
function_atom(record_info) -> 'record_info$';
function_atom(Name) -> Name.

doc_signature(#fn_declaration{params = Params, scheme = Scheme}, {_, Member}, _, Env) ->
    member_signature(Member, Params, Scheme, Env);
doc_signature(#foreign_fn_declaration{params = Params, scheme = Scheme}, {_, Member}, _,
              Env) ->
    member_signature(Member, Params, Scheme, Env);
doc_signature(Declaration, none, Namespace, Env) ->
    signature(Declaration, Namespace, Env).

member_signature(Member, Params, Scheme, Env) ->
    {_, Form} = member_form(Member, ern_typecheck:param_names(Params), Scheme,
                            ern_typecheck:type_state(Env)),
    [unicode:characters_to_binary(Form)].

%% Report §11.4: a member's form, as a program writes it at its type, from
%% its scheme and its parameters' names (ern_typecheck:param_names/1): the
%% member applied to the names, then its result type and its requirement,
%% `compare(left, right) : Ordering needs a.compare`, `left + right : Int`,
%% `-int : Int`; and its type as its first parameter has it, `Stack(a)`,
%% which `:browse` names its members under (§11.2). The types are printed
%% under TypeState, each part of the scheme on its own, its variables named
%% as the declaration names them.
-spec member_form(atom(), [atom()], #scheme{}, ern_types:type_state()) -> {string(), string()}.
member_form(Member, Params, #scheme{type = {tfn, [First | _], _, Result}} = Scheme, TypeState) ->
    Type = ern_types:format_scheme(Scheme#scheme{type = First, requirement = []}, TypeState),
    Applied = applied(Member, [atom_to_list(Param) || Param <- Params]),
    {Type, lists:flatten([Applied, " : ", ern_types:format_scheme(Scheme#scheme{type = Result},
                                                                  TypeState)])}.

%% Report §11.4, §11.2: a member's heading, the form a program writes at
%% its type with each operand written as its type, its variables named as
%% the declaration names them, `Int + Int`, `compare(List(a), List(a))`,
%% `-Int`, each name printed under TypeState: a page's as a caller writes
%% it, from the root, `Geo.Vec(Int) + Geo.Vec(Int)`, and `:doc`'s as the
%% session writes it.
-spec member_heading(atom(), #scheme{}, ern_types:type_state()) -> string().
member_heading(Member, #scheme{type = {tfn, Operands, _, _}} = Scheme, TypeState) ->
    Texts = [ern_types:format_scheme(Scheme#scheme{type = Operand, requirement = []}, TypeState)
             || Operand <- Operands],
    lists:flatten(applied(Member, Texts)).

%% Report §11.4: the member Member applied to the texts of its operands, as
%% a program writes it at its type: `compare(left, right)`, `-int`, `left +
%% right`.
applied(compare, [Left, Right]) -> ["compare(", Left, ", ", Right, ")"];
applied(negate, [Operand]) -> ["-", Operand];
applied(Operator, [Left, Right]) -> [Left, " ", atom_to_list(Operator), " ", Right].

%% Report §11.4, §11.2: a function's parameters' names as its page writes
%% them beside their types, for ern_types:format_call/4, one written as a
%% pattern with no `as` as `_`, `_ : Plan`, where format_call/4 writes a
%% `_` as its type alone; the page's head, `:browse`, `:doc` and
%% `Shift-Tab`'s signature write a function's parameters so.
-spec written_params([atom()]) -> [atom() | {written, string()}].
written_params(Names) ->
    [case Named of
         '_' -> {written, "_"};
         _ -> Named
     end || Named <- Names].

%% The parameter list as the module writes it, for the shell's completion,
%% and a type's documented parts, for a reader that renders them itself;
%% `private` marks a declaration the module does not export (report §11.4),
%% and the constructors of an abstract type, which its module keeps
%% (§4.4), whose doc blocks `ern test` runs the examples of (§11.2) and a
%% page leaves out.
doc_meta(#fn_declaration{params = Params, scheme = Scheme}, Declared, _, Env) ->
    member_meta(ern_typecheck:param_names(Params), Declared, Scheme, Env);
doc_meta(#foreign_fn_declaration{params = Params, scheme = Scheme}, Declared, _, Env) ->
    member_meta(ern_typecheck:param_names(Params), Declared, Scheme, Env);
doc_meta(#type_declaration{name = Name, constructors = Constructors}, none, Namespace, Env) ->
    typed_items(#{items => [constructor_item(Constructor) || Constructor <- Constructors]},
                ern_typecheck:declared_info(Namespace ++ [Name], Env),
                ern_typecheck:type_state(Env));
doc_meta(#abstract_declaration{declaration = Declaration}, none, Namespace, Env) ->
    #{items := Items} = doc_meta(Declaration, none, Namespace, Env),
    #{items => [Item#{private => true} || Item <- Items]};
doc_meta(_, none, _, _) -> #{}.

%% A function's parameters' names, and a member's type's name, which a page
%% groups the members by, its name, which orders them, and its heading as a
%% caller writes it, from the root (report §11.4).
member_meta(Names, none, _, _) ->
    #{params => Names};
member_meta(Names, {TypeQualifiedName, Member}, Scheme, Env) ->
    Heading = member_heading(Member, Scheme,
                             ern_types:from_root(none, ern_typecheck:type_state(Env))),
    #{params => Names,
      member => #{type => lists:last(TypeQualifiedName), name => Member,
                  heading => unicode:characters_to_binary(Heading)}}.

constructor_item(#constructor{doc = Doc, doc_lines = Lines, name = Name, fields = Fields}) ->
    item_doc(Doc, Lines,
             #{kind => constructor, name => Name,
               fields => [item_doc(FieldDoc, FieldLines, #{name => FieldName})
                          || #field{doc = FieldDoc, doc_lines = FieldLines, name = FieldName}
                                 <- named_fields(Fields)]}).

%% Report §11.4, §11.2: Meta, a documentation entry's metadata, with each
%% field of its constructors' items at its type, each name printed under
%% TypeState, from TypeInfo, what the check or an interface holds of the
%% type.
-spec typed_items(map(), #type_info{} | #alias_info{}, ern_types:type_state()) -> map().
typed_items(#{items := Items} = Meta, #type_info{constructors = Constructors} = TypeInfo,
            TypeState) ->
    Types = maps:from_list([{{Name, FieldName}, text(Type)}
                            || #constructor_info{name = Name, fields = {named, FieldNames}}
                                   = Constructor <- Constructors,
                               {FieldName, Type}
                                   <- lists:zip(FieldNames,
                                                field_types(Constructor, TypeInfo, TypeState))]),
    Meta#{items => [Item#{fields => [Field#{type => maps:get({Name, FieldName}, Types)}
                                     || #{name := FieldName} = Field <- Fields]}
                    || #{name := Name, fields := Fields} = Item <- Items]};
typed_items(Meta, _Info, _TypeState) ->
    Meta.

%% A constructor's or a field's item with its doc, or none, and its lines'
%% numbers beside a doc.
item_doc(undefined, _, Item) -> Item#{doc => none};
item_doc(Doc, Lines, Item) -> Item#{doc => Doc, lines => Lines}.

named_fields({named, Fields}) -> Fields;
named_fields(_) -> [].

text(IoList) -> unicode:characters_to_binary(IoList).

%% Report §11.4: every exported declaration, and every declaration with a
%% doc block; a `use` is none (§4.2).
documented(#module_doc{}) -> false;
documented(#use{}) -> false;
documented(Declaration) ->
    {Doc, _} = ern_ast:doc(Declaration),
    doc_exported(Declaration) orelse Doc =/= undefined.

doc_exported(#type_declaration{export = Export}) -> Export;
doc_exported(#abstract_declaration{export = Export}) -> Export;
doc_exported(#fn_declaration{export = Export}) -> Export;
doc_exported(#let_declaration{export = Export}) -> Export;
doc_exported(#foreign_type_declaration{export = Export}) -> Export;
doc_exported(#alias_declaration{export = Export}) -> Export;
doc_exported(#foreign_fn_declaration{export = Export}) -> Export.

%% The declaration as its page shows it (report §11.4), its lines: a
%% function's head, each parameter named beside its type, and a `let`'s
%% type, from their schemes, with the restrictions and the requirement every
%% printed type shows (§11.5, §9.4); and a type's or an alias's declaration
%% (type_lines/2).
signature(#fn_declaration{name = Name, params = Params, scheme = Scheme}, Namespace, Env) ->
    head(Namespace, Name, Params, Scheme, Env);
signature(#let_declaration{name = Name, scheme = Scheme}, Namespace, Env) ->
    [text([ern_namespace:text(Namespace ++ [Name]), " : ",
           ern_types:format_scheme(Scheme, ern_typecheck:type_state(Env))])];
signature(#foreign_fn_declaration{name = Name, params = Params, scheme = Scheme}, Namespace,
          Env) ->
    head(Namespace, Name, Params, Scheme, Env);
signature(#abstract_declaration{declaration = Declaration}, Namespace, Env) ->
    signature(Declaration, Namespace, Env);
signature(Declaration, Namespace, Env) ->
    {{type, Name, _}, none} = doc_key(Declaration, Env),
    type_lines(ern_typecheck:declared_info(Namespace ++ [Name], Env),
               ern_typecheck:type_state(Env)).

%% Report §11.4: a function's head, `List.take(list : List(a), count : Int)
%% : List(a)`, each parameter named beside its type (written_params/1).
head(Namespace, Name, Params, Scheme, Env) ->
    Names = written_params(ern_typecheck:param_names(Params)),
    {Head, Marked, Rest} = ern_types:format_call(Scheme, Names, length(Names),
                                                 ern_typecheck:type_state(Env)),
    [text([ern_namespace:text(Namespace ++ [Name]), Head, Marked, Rest])].

%% Report §11.4, §11.2: the lines of a type's or an alias's declaration as
%% its page writes it, from what the check or an interface holds of it:
%% whole, its `derives` among it, its own name plain, each type it names
%% printed under TypeState, an alias as its expansion (§3.12). An abstract
%% type's is without its constructors; a type with no constructor ends after
%% its parameters (§3.5); and a foreign type's parameter that requires
%% equality is written `k=` (§4.7).
-spec type_lines(#type_info{} | #alias_info{}, ern_types:type_state()) ->
          [unicode:unicode_binary()].
type_lines(#alias_info{qualified_name = QualifiedName, params = Params, param_names = ParamNames,
                       body = Body}, TypeState) ->
    %% the alias applied, in which each parameter of the body occurs again,
    %% so that none prints as an effect that occurs once
    Applied = {tfn, [Body], none, {tcon, QualifiedName, Params}},
    [BodyText] = ern_types:format_params(declared_scheme(#scheme{type = Applied}, Params,
                                                         ParamNames), [], TypeState),
    laid_out(["type alias ", head_text(QualifiedName, ParamNames), " = ", BodyText]);
type_lines(#type_info{qualified_name = QualifiedName, param_names = ParamNames, abstract = true,
                      derives = Derives}, _TypeState) ->
    [text(["abstract type ", head_text(QualifiedName, ParamNames), derives_text(Derives)])];
type_lines(#type_info{qualified_name = QualifiedName, param_names = ParamNames, foreign = true,
                      equality = Equality}, _TypeState) ->
    Marked = case Equality of
                 [] -> ParamNames;
                 _ -> [case IsMarked of
                           true -> list_to_atom(atom_to_list(Param) ++ "=");
                           false -> Param
                       end || {Param, IsMarked} <- lists:zip(ParamNames, Equality)]
             end,
    [text(["foreign type ", head_text(QualifiedName, Marked)])];
type_lines(#type_info{qualified_name = QualifiedName, param_names = ParamNames,
                      constructors = Constructors, derives = Derives} = TypeInfo, TypeState) ->
    laid_out(["type ", head_text(QualifiedName, ParamNames),
              [[" = ", lists:join(" | ", [constructor_text(Constructor, TypeInfo, TypeState)
                                          || Constructor <- Constructors])]
               || Constructors =/= []],
              derives_text(Derives)]).

%% Report §11.6: the lines of a declaration as `ern format` lays it out; one
%% that names a type as no source writes it, a previous version's at the
%% prompt (§11.2), stays on its line.
laid_out(Source) ->
    Text = text(Source),
    case ern_format:format(Text) of
        {ok, Laid} -> binary:split(string:trim(Laid, trailing, "\n"), <<"\n">>, [global]);
        {error, _} -> [Text]
    end.

%% A type's own name, plain, and its parameters.
head_text(QualifiedName, []) ->
    atom_to_list(lists:last(QualifiedName));
head_text(QualifiedName, ParamNames) ->
    [head_text(QualifiedName, []), "(",
     lists:join(", ", [atom_to_list(Param) || Param <- ParamNames]), ")"].

derives_text(undefined) -> "";
derives_text(Derives) -> [" derives ", atom_to_list(Derives)].

constructor_text(#constructor_info{name = Name, fields = none}, _TypeInfo, _TypeState) ->
    atom_to_list(Name);
constructor_text(#constructor_info{name = Name, fields = Fields} = Constructor, TypeInfo,
                 TypeState) ->
    Types = field_types(Constructor, TypeInfo, TypeState),
    Shown = case Fields of
                positional -> Types;
                {named, Names} -> [[atom_to_list(Field), " : ", Type]
                                   || {Field, Type} <- lists:zip(Names, Types)]
            end,
    [atom_to_list(Name), "(", lists:join(", ", Shown), ")"].

%% The text of each field's type of a constructor of the type TypeInfo.
field_types(#constructor_info{scheme = Scheme},
            #type_info{params = Params, param_names = ParamNames}, TypeState) ->
    ern_types:format_params(declared_scheme(Scheme, Params, ParamNames), [], TypeState).

%% Scheme over a declaration's parameters alone, each under the name the
%% declaration writes, and without the restrictions the check inferred,
%% which a declaration does not write.
declared_scheme(Scheme, Params, ParamNames) ->
    Ids = [Id || {tvar, Id} <- Params],
    Scheme#scheme{quantified = [{Id, []} || Id <- Ids],
                  names = maps:from_list(lists:zip(Ids, ParamNames))}.

