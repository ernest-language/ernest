%% Report §4.2: a qualified name's first segment is the last segment of one
%% of its module's `use`s, or else names a namespace at the root, and the
%% segments after it descend from the namespace found. A `use`'s target is
%% written whole, from the root, and is not looked up among the `use`s.
%%
%% The build and the shell rewrite a module's names here, once it is parsed
%% and before its dependencies are found and it is checked, so that every
%% later stage reads each name whole. The rewrite reads the module's `use`s
%% alone, and no tree: whether a namespace it writes holds a module is
%% asked where the name is refused as unknown. What else reads the `use`s
%% stands here too: the shortest form of a name, which the code a diagnostic
%% and the shell write takes (§11.5), the refusal of a `use` (refused_use/3),
%% and the help of a name unknown under a `use` that hides a module at the
%% root (out_of_reach/3).
-module(ern_resolve).

-export([resolved/1, resolved/2, uses/1, whole/2, shortest/2, reaching/2, code_form/2,
         without_unreached/1, named_by_segment/3, out_of_reach/3, through/2, refused_use/3,
         toolchain_named/3, name_span/2]).

-export_type([is_namespace/0, uses/0, named/0, writer/0, elsewhere/0]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Report §4.2: whether a namespace, by its whole name, holds a module, at
%% its path or under its directory.
-type is_namespace() :: fun(([atom(), ...]) -> boolean()).

%% Report §4.2: each `use`'s last segment with its target, the first
%% `use`'s where two give one segment.
-type uses() :: #{atom() => [atom(), ...]}.

%% Report §4.2: what a `use`'s target names, as the checker finds it in the
%% tree and the interfaces it was given (refused_use/3).
-type named() :: fun(([atom(), ...], ern_diagnostic:position() | ern_diagnostic:span()) ->
                         namespace | type | alias | constructor | none
                         | ern_diagnostic:diagnostic()).

%% Report §4.2, §11.2: whose `use`s a name is read under, which the help of
%% a name a `use` hides names: a module's, an input's at the shell's
%% prompt, or the shell's session's; and `input_and_session` where an
%% input's stands over one of its session's of the same last segment.
-type writer() :: module | input | session | input_and_session.

%% Report §4.2: what else the last segment of a `use`'s target could mean,
%% for the help of a name unknown under the target: a namespace at the
%% root, which the `use` hides; or, where none stands there, another module
%% of that last segment that exports the name, with the name through it.
-type elsewhere() :: at_root | {through, [atom(), ...], [atom(), ...]} | none.

%% Report §11.5: what stands before a namespace that no form reaches where
%% code_form/2 answers it, the control U+0000, which no source holds (§2.1)
%% and no name a diagnostic writes, so that without_unreached/1 finds it.
-define(UNREACHED, '\0').

%% Report §4.2: Parsed with each qualified name's namespace whole, its
%% `written` the namespace as the source writes it.
-spec resolved([tuple()]) -> [tuple()].
resolved(Parsed) ->
    resolved(Parsed, #{}).

%% Report §11.2's **Scope**: the same, the names read under Given too, the
%% shell's session's `use`s, which Parsed's own replace where they give the
%% same last segment.
-spec resolved([tuple()], uses()) -> [tuple()].
resolved(Parsed, Given) ->
    rewritten(Parsed, maps:merge(Given, uses(Parsed))).

%% Report §4.2: the `use`s among Declarations.
-spec uses([tuple()]) -> uses().
uses(Declarations) ->
    maps:from_list(lists:reverse([{lists:last(Target), Target}
                                  || #use{target = Target} <- Declarations])).

%% Report §4.2: the whole namespace that Written, a qualified name's
%% namespace as a source writes it, names under Uses.
-spec whole([atom()], uses()) -> [atom()].
whole([First | Rest] = Written, Uses) ->
    case Uses of
        #{First := Target} -> Target ++ Rest;
        #{} -> Written
    end;
whole([], _Uses) ->
    [].

%% Report §11.5: the shortest form that names Namespace under Uses, which
%% the code a diagnostic and the shell write takes: from the last segment
%% back, the first that a `use` gives to the segments up to it, with those
%% after it, and the whole namespace where none is. A namespace that no form
%% reaches, its first segment a `use`'s, is whole too, as a diagnostic
%% prints it.
-spec shortest([atom(), ...], uses()) -> [atom(), ...].
shortest(Namespace, Uses) ->
    shortest(lists:reverse(Namespace), [], Uses).

shortest([], Whole, _Uses) ->
    Whole;
shortest([Segment | Before] = Reversed, After, Uses) ->
    Target = lists:reverse(Reversed),
    case Uses of
        #{Segment := Target} -> [Segment | After];
        #{} -> shortest(Before, [Segment | After], Uses)
    end.

%% Report §4.2, §11.5: the shortest form that names Namespace under Uses, for
%% a help that writes a name through it; none where no form reaches it.
-spec reaching([atom(), ...], uses()) -> {ok, [atom(), ...]} | none.
reaching(Namespace, Uses) ->
    Form = shortest(Namespace, Uses),
    case whole(Form, Uses) of
        Namespace -> {ok, Form};
        _ -> none
    end.

%% Report §11.5: Namespace as the code a diagnostic writes names it under
%% Uses, in its shortest resolving form. One that no form reaches is whole
%% and marked, and the diagnostic is reported without_unreached/1.
-spec code_form([atom(), ...], uses()) -> [atom(), ...].
code_form(Namespace, Uses) ->
    case reaching(Namespace, Uses) of
        {ok, Form} -> Form;
        none -> [?UNREACHED | Namespace]
    end.

%% Report §11.5: Diagnostic, whose code names its namespaces as code_form/2
%% answers them, without each help whose code holds a name that no form
%% reaches; its message and its labels print such a name whole.
-spec without_unreached(ern_diagnostic:diagnostic()) -> ern_diagnostic:diagnostic().
without_unreached(#diagnostic{message = Message, labels = Labels, help = Help,
                              nearest_help = NearestHelp,
                              near_name_help = NearNameHelp} = Diagnostic) ->
    Diagnostic#diagnostic{message = printed_whole(Message),
                          labels = [{Span, printed_whole(Text)} || {Span, Text} <- Labels],
                          help = reached_help(Help), nearest_help = reached_help(NearestHelp),
                          near_name_help = reached_help(NearNameHelp)}.

reached_help(undefined) ->
    undefined;
reached_help(Help) ->
    case string:find(Help, atom_to_list(?UNREACHED)) of
        nomatch -> Help;
        _ -> undefined
    end.

printed_whole(Text) ->
    lists:flatten(string:replace(Text, atom_to_list(?UNREACHED) ++ ".", "", all)).

%% Report §4.2, §11.5: the namespace a name, Segment, names read as a
%% qualified name's first segment: the target of the `use` it is the last
%% segment of, else the root's where IsNamespace says that it holds a
%% module; none where neither is. An unknown type's help reads it.
-spec named_by_segment(atom(), uses(), is_namespace()) -> [atom(), ...] | none.
named_by_segment(Segment, Uses, IsNamespace) ->
    case Uses of
        #{Segment := Target} ->
            Target;
        #{} ->
            case IsNamespace([Segment]) of
                true -> [Segment];
                false -> none
            end
    end.

%%
%% The rewrite
%%

%% Each qualified node with its namespace whole (whole/2).
rewritten(#e_var{written = [_ | _] = Written} = Var, Uses) ->
    Var#e_var{namespace = whole(Written, Uses)};
rewritten(#e_constructor{written = Written, base = Base, args = Args} = Constructor, Uses) ->
    Constructor#e_constructor{namespace = whole(Written, Uses), base = rewritten_base(Base, Uses),
                              args = rewritten(Args, Uses)};
rewritten(#p_constructor{written = Written, args = Args} = Pattern, Uses) ->
    Pattern#p_constructor{namespace = whole(Written, Uses), args = rewritten(Args, Uses)};
rewritten(#t_named{written = Written, args = Args} = Type, Uses) ->
    Type#t_named{namespace = whole(Written, Uses), args = rewritten(Args, Uses)};
rewritten(Node, Uses) when is_tuple(Node), is_atom(element(1, Node)) ->
    [Tag | Children] = tuple_to_list(Node),
    list_to_tuple([Tag | rewritten(Children, Uses)]);
rewritten(Nodes, Uses) when is_list(Nodes) ->
    [rewritten(Child, Uses) || Child <- Nodes];
rewritten(Other, _Uses) ->
    Other.

%% Report §5.6: the name after `..` is a fill's namespace where it is a
%% qualified name of type names alone, which the parser reads as a
%% constructor, its last segment the name; any other base is an expression.
rewritten_base(#e_constructor{written = Written, name = Name, args = none,
                              base = undefined} = Fill, Uses) ->
    Fill#e_constructor{namespace = lists:droplast(whole(Written ++ [Name], Uses))};
rewritten_base(Base, Uses) ->
    rewritten(Base, Uses).

%%
%% The help of a name that a `use` hides
%%

%% Report §4.2, §11.5: Diagnostic, a name unknown under the target of the
%% `use` it is written through, its `written_through`, with the help that
%% names the target and what Elsewhere finds for it: the module of the
%% `use`'s last segment that it hides at the root, or the name through
%% another module that exports it. The help is begun by the nearest name's
%% in place of its first clause where the target exports a name near the
%% one written. A name written whole or through no `use` is as it is, since
%% no `use` hides what it means.
%%
%% Report §11.2: the `use` of a target is Writer's, a module's, an input's,
%% or the shell's session's, whose hidden module `:forget` reaches again,
%% where a module and an input drop the `use`. An input whose `use` stands
%% over the session's of that segment does both.
-spec out_of_reach(ern_diagnostic:diagnostic(), fun(([atom(), ...]) -> elsewhere()),
                   fun(([atom(), ...]) -> writer())) -> ern_diagnostic:diagnostic().
out_of_reach(#diagnostic{written_through = [_ | _] = Target, help = undefined,
                         near_name_help = NearName} = Diagnostic, Elsewhere, Writer) ->
    Name = atom_to_list(lists:last(Target)),
    {Whose, Reach} = case Writer(Target) of
                         module ->
                             {"this module's", "drop the `use` to reach"};
                         input ->
                             {"this input's", "drop the `use` to reach"};
                         session ->
                             {"the session's", ":forget " ++ Name ++ " reaches"};
                         input_and_session ->
                             {"this input's",
                              "drop the `use`, and :forget " ++ Name ++ ", to reach"}
                     end,
    Head = case NearName of
               undefined -> Name ++ " here is " ++ ern_namespace:text(Target) ++ ", which "
                                ++ Whose ++ " `use` names";
               _ -> NearName
           end,
    case Elsewhere(Target) of
        at_root -> Diagnostic#diagnostic{help = Head ++ "; " ++ Reach ++ " the root's " ++ Name};
        {through, Module, Code} -> Diagnostic#diagnostic{help = Head ++ "; "
                                                                ++ through(Module, Code)};
        none -> Diagnostic
    end;
out_of_reach(Diagnostic, _Elsewhere, _Writer) ->
    Diagnostic.

%% Report §4.2, §11.5: the clause of a help that writes a name, Code, through
%% the module Module that exports it.
-spec through([atom(), ...], [atom(), ...]) -> string().
through(Module, Code) ->
    "write `" ++ ern_namespace:text(Code) ++ "` to reach " ++ ern_namespace:text(Module).

%%
%% The `use`s a module writes
%%

%% Report §4.2, §11.5: the refusal of the first of Declarations' `use`s, in
%% source order, that §4.2 refuses, at its target, or none: a target that
%% names no namespace, as Named finds what it names, refused as a first
%% segment found nowhere is, or as the type, the alias or the constructor it
%% names, which no `use` names, or as a private name where Named answers so,
%% its help writing the `use` too; a target of one segment, which shortens
%% nothing, and where another `use` gives the segment the second of the
%% two; and a `use` of the last segment an earlier one gives, the earlier
%% labeled.
%%
%% Each help writes code in its shortest resolving form under the module's
%% `use`s and SessionUses, an input's session's at the prompt. The `use`s
%% are grouped by their last segments once, so that each is checked in time
%% that does not grow with their count.
-spec refused_use([tuple()], {[atom()], uses()}, named()) -> none | ern_diagnostic:diagnostic().
refused_use(Declarations, {OwnNamespace, SessionUses}, Named) ->
    UseNodes = [Use || #use{} = Use <- Declarations],
    Scope = #{namespace => OwnNamespace, uses => maps:merge(SessionUses, uses(UseNodes)),
              session_uses => SessionUses,
              declared => sets:from_list(lists:flatmap(fun declared_names/1, Declarations)),
              by_segment => maps:groups_from_list(fun(#use{target = Target}) ->
                                                          lists:last(Target)
                                                  end, UseNodes)},
    first_refused(UseNodes, Scope, Named).

%% The names of the module's own types and aliases, and of its constructors,
%% which are names of another kind (§4.2).
declared_names(#abstract_declaration{declaration = Declaration}) ->
    declared_names(Declaration);
declared_names(#type_declaration{name = Name, constructors = Constructors}) ->
    [{type, Name} | [{constructor, Constructor}
                     || #constructor{name = Constructor} <- Constructors]];
declared_names(#foreign_type_declaration{name = Name}) ->
    [{type, Name}];
declared_names(#alias_declaration{name = Name}) ->
    [{type, Name}];
declared_names(_) ->
    [].

%% The first refused of the `use`s UseNodes. Scope is what a `use` is read
%% with: the module's namespace and the names it declares, the `use`s in
%% force and the session's among them, and the module's own `use`s by their
%% last segments.
first_refused([], _Scope, _Named) ->
    none;
first_refused([#use{target_span = Span, target = ['Ernest' | _] = Target} | _],
              #{namespace := OwnNamespace}, _Named)
  when OwnNamespace =:= []; hd(OwnNamespace) =/= 'Ernest' ->
    toolchain_named(Span, "module", Target);
first_refused([#use{target_span = Span, target = Target} = Use | Rest],
              #{uses := Uses, session_uses := SessionUses, by_segment := BySegment} = Scope,
              Named) ->
    case {Named(Target, Span), maps:get(lists:last(Target), BySegment)} of
        {namespace, [Use]} when tl(Target) =:= [] ->
            shortens_nothing(Span, Target, SessionUses);
        {namespace, [Use, Later | _]} when tl(Target) =:= [] ->
            given_twice(Use, Later, Uses);
        {namespace, [Use | _]} ->
            first_refused(Rest, Scope, Named);
        {namespace, [First | _]} ->
            given_twice(First, Use, Uses);
        {none, _} ->
            #diagnostic{span = Span, code = 'unknown-module',
                        message = "no module " ++ ern_namespace:text(Target)
                                  ++ " under the source root or on the load path",
                        help = through_use(Target, Uses,
                                           fun(Whole) -> Named(Whole, Span) =:= namespace end),
                        unknown_namespace = Target};
        {#diagnostic{help = Export} = Refused, _} ->
            Refused#diagnostic{help = Export ++ exported_help(Target, Scope),
                               target_name = Target};
        {Kind, _} ->
            names_declaration(Span, Target, Kind, Scope)
    end.

%% Report §11.5: a `use` whose target shortens nothing, with the help that
%% writes the target's one segment, or, at the prompt, where a `use` of the
%% session gives the segment to another module, the one that names that
%% `use` and its `:forget`.
shortens_nothing(Span, [Segment], SessionUses) ->
    Name = atom_to_list(Segment),
    Help = case SessionUses of
               #{Segment := Target} when Target =/= [Segment] ->
                   "`" ++ Name ++ "` names " ++ ern_namespace:text(Target)
                       ++ ", by the session's `use`; `:forget " ++ Name ++ "` ends that `use`";
               _ ->
                   "`" ++ Name ++ "` names it already"
           end,
    #diagnostic{span = Span, code = 'use-shortens-nothing',
                message = "a `use` of " ++ Name ++ " shortens nothing", help = Help}.

%% Report §11.5: the help of a target that names no namespace, whose first
%% segment is another `use`'s last, which writes the target whole, that
%% `use`'s target in its first segment's place, where so written it names a
%% namespace, as IsNamed answers; none for any other, so that the help
%% writes no `use` that is refused itself.
through_use([_, _ | _] = Target, Uses, IsNamed) ->
    Whole = whole(Target, Uses),
    case Whole =/= Target andalso IsNamed(Whole) of
        true -> "write `use " ++ ern_namespace:text(Whole) ++ "`";
        false -> undefined
    end;
through_use(_Target, _Uses, _IsNamed) ->
    undefined.

%% Report §4.2: a name under `Ernest`, the toolchain's own, which no
%% program names, refused before it is looked for, What it would name and
%% its whole name in the message, which says why: a `use`'s target among
%% them, which names no module of a program's.
-spec toolchain_named(ern_diagnostic:position() | ern_diagnostic:span(), string(),
                      [atom(), ...]) -> ern_diagnostic:diagnostic().
toolchain_named(Span, What, QualifiedName) ->
    #diagnostic{span = ern_diagnostic:span(Span), code = 'toolchain-namespace',
                message = "unknown " ++ What ++ " " ++ ern_namespace:text(QualifiedName)
                          ++ ": a name under Ernest is the toolchain's own, and no program's"}.

%% Report §11.5: a target that names a type, an alias or a constructor, by
%% its whole name, the module's own by its plain name, with the help that
%% writes the name that names it where the `use` stands
%% (declaration_help/3).
names_declaration(Span, Target, Kind, #{namespace := OwnNamespace} = Scope) ->
    Named = case lists:droplast(Target) of
                OwnNamespace -> [lists:last(Target)];
                _ -> Target
            end,
    Article = case Kind of
                  alias -> "an ";
                  _ -> "a "
              end,
    #diagnostic{span = Span, code = 'use-of-declaration',
                message = ern_namespace:text(Named) ++ " is " ++ Article ++ atom_to_list(Kind)
                          ++ ", which no `use` names",
                help = declaration_help(Target, Kind, Scope), target_name = Target}.

%% Report §11.5: the help of a target that names a declaration: the name
%% that names it where the `use` stands (declaration_named/3), with the
%% `use` that name needs; undefined where none names it.
declaration_help(Target, Kind, Scope) ->
    case declaration_named(Target, Kind, Scope) of
        {plain, Name} -> "`" ++ Name ++ "` names it without a `use`";
        {given, Name} -> "`" ++ Name ++ "` names it";
        {use, Module, Name} -> "write `use " ++ Module ++ "`, and `" ++ Name ++ "` then names it";
        none -> undefined
    end.

%% Report §11.5: what the help of a target that names what its module keeps
%% private says after the export it writes: the `use` of that module, and
%% the name that then names the declaration, or the name alone where it
%% needs no `use` or has one.
exported_help(Target, Scope) ->
    case declaration_named(Target, type, Scope) of
        {use, Module, Name} -> ", and `use " ++ Module ++ "` then names it `" ++ Name ++ "`";
        none -> "";
        {_, Name} -> ", and `" ++ Name ++ "` then names it"
    end.

%% Report §11.5: how a declaration of the kind Kind, by its whole name, is
%% named where a `use` of that name stands, under the writer's other `use`s,
%% each name as text: `{plain, Name}` without a `use`, the module's own and
%% the prelude's plain, `Prelude.` before the prelude's where the module
%% declares one of that name and kind, and another's where the `use` of its
%% module would shorten nothing; `{given, Name}` where a `use` gives it,
%% `Box.Key`; `{use, Module, Name}` with the `use` of its module and the
%% name it then gives; and none where another `use` hides that name's first
%% segment.
declaration_named(Target, Kind, #{namespace := OwnNamespace, uses := Uses,
                                  declared := Declared}) ->
    Name = lists:last(Target),
    Declaration = case Kind of
                      constructor -> {constructor, Name};
                      _ -> {type, Name}
                  end,
    case lists:droplast(Target) of
        OwnNamespace ->
            {plain, atom_to_list(Name)};
        [] ->
            {plain, atom_to_list(Name)};
        ['Prelude'] ->
            case sets:is_element(Declaration, Declared) of
                true -> {plain, "Prelude." ++ atom_to_list(Name)};
                false -> {plain, atom_to_list(Name)}
            end;
        Declaring ->
            %% the `use`s but the one refused, which gives the name it names
            Others = case Uses of
                         #{Name := Target} -> maps:remove(Name, Uses);
                         _ -> Uses
                     end,
            qualified_named(Declaring, Name, Others)
    end.

qualified_named(Declaring, Name, Uses) ->
    [First | _] = Form = shortest(Declaring, Uses),
    Last = lists:last(Declaring),
    case is_map_key(First, Uses) andalso whole(Form, Uses) =:= Declaring of
        true -> {given, ern_namespace:text(Form ++ [Name])};
        false when is_map_key(Last, Uses) -> none;
        false when tl(Declaring) =:= [] -> {plain, ern_namespace:text([Last, Name])};
        false -> {use, ern_namespace:text(Declaring), ern_namespace:text([Last, Name])}
    end.

%% Report §4.2, §11.5: a second `use` of one last segment, reported at
%% Second's target, First's labeled; one target twice has no help, and two
%% have the one that tells them apart (told_apart/3).
given_twice(#use{target_span = FirstSpan, target = First},
            #use{target_span = Span, target = Second}, Uses) ->
    Labels = [{ern_diagnostic:span(FirstSpan), "first written here"}],
    case First =:= Second of
        true ->
            #diagnostic{span = Span, code = 'duplicate-use',
                        message = ern_namespace:text(Second) ++ " has two `use`s",
                        labels = Labels};
        false ->
            #diagnostic{span = Span, code = 'duplicate-use',
                        message = "the `use`s of " ++ ern_namespace:text(First) ++ " and "
                                  ++ ern_namespace:text(Second) ++ " both give the name "
                                  ++ atom_to_list(lists:last(Second)),
                        labels = Labels, help = told_apart(First, Second, Uses)}
    end.

%% Report §11.5: the help that names each of two targets of one last
%% segment by the fewest of its last segments, two or more, that tell it
%% from the other, and by its whole name, in its shortest resolving form,
%% where fewer do not, with each `use` those names need: the `use` of the
%% namespace a name's first segment then names. The module's other `use`s
%% stand, so that a name whose first segment one of them gives to another
%% namespace is passed over; undefined where no name of a target is left.
told_apart(First, Second, Uses) ->
    Count = common_suffix(lists:reverse(First), lists:reverse(Second)) + 1,
    Others = maps:remove(lists:last(First), Uses),
    maybe
        {FirstName, FirstNeeds} ?= told_by(First, Count, Others),
        WithFirst = maps:merge(Others, uses_of(FirstNeeds)),
        {SecondName, SecondNeeds} ?= told_by(Second, Count, WithFirst),
        First ?= whole(FirstName, maps:merge(WithFirst, uses_of(SecondNeeds))),
        Names = ["name them `", ern_namespace:text(FirstName), "` and `",
                 ern_namespace:text(SecondName), "`"],
        case FirstNeeds ++ SecondNeeds of
            [] ->
                lists:flatten(Names);
            Needed ->
                lists:flatten(["write ", lists:join(" and ",
                                                    ["`use " ++ ern_namespace:text(Above) ++ "`"
                                                     || Above <- Needed]),
                               ", and ", Names])
        end
    else
        _ -> undefined
    end.

common_suffix([Segment | First], [Segment | Second]) -> 1 + common_suffix(First, Second);
common_suffix(_First, _Second) -> 0.

%% A target named by the fewest of its last segments, Count or more, that
%% name it under Uses, with the targets of the `use`s that name needs, one
%% or none; and by its whole name, in its shortest resolving form, where
%% fewer do not. None where another `use` hides that one too.
told_by(Target, Count, Uses) when Count >= length(Target) ->
    case reaching(Target, Uses) of
        {ok, Form} -> {Form, []};
        none -> none
    end;
told_by(Target, Count, Uses) ->
    Before = length(Target) - Count,
    Above = lists:sublist(Target, Before + 1),
    [Segment | _] = Name = lists:nthtail(Before, Target),
    case Uses of
        #{Segment := Above} -> {Name, []};
        #{Segment := _} -> told_by(Target, Count + 1, Uses);
        #{} -> {Name, [Above]}
    end.

uses_of(Targets) ->
    #{lists:last(Target) => Target || Target <- Targets}.

%% The span of a name as the source writes it, Written, from where its
%% node begins (report §11.5).
-spec name_span(ern_diagnostic:position() | ern_diagnostic:span(), [atom()]) ->
          ern_diagnostic:span().
name_span(Span, Written) ->
    {Line, Column, _} = ern_diagnostic:span(Span),
    {Line, Column, {Line, Column + length(ern_namespace:text(Written))}}.
