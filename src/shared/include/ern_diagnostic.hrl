%% A diagnostic, report §11.5: what every stage reports and ern_diagnostic renders.
-ifndef(ERN_DIAGNOSTIC_HRL).
-define(ERN_DIAGNOSTIC_HRL, true).

-record(diagnostic, {span, code :: ern_error_code:code(), message, labels = [], help,
                     incomplete = false,
                     expected = undefined, within = undefined, unknown_namespace = undefined,
                     unknown_qualified_name = undefined, unknown_kind = undefined,
                     written_through = undefined, written_forms = #{}, unknown_name = undefined,
                     nearest_help = undefined, near_name_help = undefined,
                     uncompared = undefined, lowercase_module = undefined,
                     found_nowhere = undefined, is_further = false, unequal = undefined,
                     misplaced_use = false, use_targets = [], target_name = undefined,
                     number_mismatch = none}).
%% span: ern_diagnostic:span(), the primary span.
%% code: ern_error_code:code(), the error code, one of Appendix I's, the
%%   quoted atom spelled as the appendix spells it, `'no-equality'`, which
%%   the first line writes in brackets after the place
%%   (ern_error_code:all/0); every diagnostic is made with one, which
%%   ern_error_code_tests holds.
%% message: string(), the first line's text after the error code.
%% labels: [{ern_diagnostic:span(), string()}], the secondary spans the message
%%   depends on, each with its label.
%% help: string() | undefined, the one line naming the fix.
%% incomplete: true where more input could finish what was read; the shell
%%   takes another line for it, but where the input's last token is a `.`
%%   (report §11.2), and completion reads what may stand where it stopped.
%% expected: what the parser wanted where it stopped, for completion to know
%%   what may stand at the cursor (§11.2): `expression`, `typename`,
%%   `use_target`, a type name of a `use`'s target, `pattern`,
%%   `declaration`, or an #expected_field{}; `undefined` for every other
%%   failure.
%% within: the innermost call or constructor the input stops inside, an
%%   #enclosing{}, for `Shift-Tab` (§11.2); `undefined` outside both.
%% unknown_namespace: the namespace of a qualified name that names nothing
%%   in scope, or that a `use`'s target names and that is none, for the
%%   helps that answer one: the module that hides a library's
%%   (ern_build:library_hidden/2), the refusal of a first segment found
%%   nowhere (ern_build:found_nowhere/3), and at the shell the `:load` that
%%   would put it in scope (§11.2) and the `:browse` that lists the
%%   namespace's names (ern_shell's load_hinted/2 and browse_hinted/2);
%%   `undefined` for every other failure.
%% unknown_qualified_name: the qualified name that names nothing, its
%%   namespace unknown_namespace, a fill's namespace whole; `undefined` for
%%   every other failure, the refusal of a `use`'s target among them.
%% unknown_kind: "name", "type" or "constructor", what the qualified name that
%%   names nothing was looked for as, for the helps that write it through
%%   another module that exports it (§4.2, §11.5, ern_build:exported_through/3);
%%   `any` where it was looked for as no one kind, a name given to the shell's
%%   `:doc`, which a module exports where it exports anything by it (§11.2,
%%   ern_shell:name_help/4); `undefined` for every other failure.
%% written_through: [atom(), ...], the target of the `use` that the
%%   qualified name that names nothing is written through, its first segment
%%   as the source writes it the `use`'s last, for the help of a name that a
%%   `use` hides (§4.2, ern_resolve:out_of_reach/3); `undefined` for a name
%%   written through no `use` and for every other failure.
%% written_forms: #{[atom(), ...] => [atom(), ...]}, of the qualified name that
%%   names nothing, the whole names its last segment has where code there
%%   writes it otherwise than after its module's shortest form, each with the
%%   form it takes (§11.5's *shortest resolving form*): the module's own
%%   declaration, exported or not, and a type a `use` reaches. A declaration of
%%   the module's own that no form reaches there has none.
%% unknown_name: an unqualified name that names nothing, a block `let`'s own
%%   name in its initializer among them (§5), for a doc example's help to
%%   write a name its module exports qualified (ern_examples:qualifying/2);
%%   `undefined` for every other failure.
%% nearest_help: string() | undefined, the help that names the conversion an
%%   unknown qualified name `Int.parse` was meant as, or else the nearest
%%   name of its kind that its namespace exports, or the names that begin
%%   with it (§11.5), which is the help where none of §4.2's or the shell's
%%   `:load` stands (ern_build:nearest_hinted/1); `undefined` where none is.
%% near_name_help: string() | undefined, of nearest_help the help that names
%%   the nearest name, where one is near and no conversion stands in its
%%   place, which begins the help of a name unknown under a `use`'s target
%%   in place of its first clause (report §4.2, ern_resolve:out_of_reach/3);
%%   `undefined` where none is.
%% uncompared: {Namespace, Name, Underivable}, another module's type Name,
%%   of the module Namespace, that a refusal needs an order of and that has
%%   none, and whether it derives nothing, a foreign type or a type with no
%%   constructor, whose help names where to give it one where the job or the
%%   session compiles the module's source (§11.5,
%%   ern_build:compare_hinted/2); `undefined` for every other failure.
%% lowercase_module: {Segment, Field}, an unknown name before a field's
%%   selection with its first letter in uppercase, as text, which makes no
%%   name, where the check was given no module it names, for the help that
%%   writes a module at the root's, and Field under it where the module
%%   exports that (§11.5, ern_build:lowercase_hinted/4); `undefined` for every
%%   other failure.
%% found_nowhere: atom(), the first segment of a qualified name refused as a
%%   module found nowhere that is refused once, where no namespace is near
%%   (ern_build:found_nowhere/3) and where the help is a command that mends
%%   every use (ern_build:source_root_hinted/4, ern_build:package_hinted/4),
%%   by a module or an input at the prompt at its first use (§11.5,
%%   ern_build:refused_once/1);
%%   `undefined` for every other failure.
%% is_further: true for a qualified name whose first segment names no
%%   namespace the check was given, in a definition that another error
%%   refused, which the build and the prompt report where they find the
%%   segment nowhere, at every use (§11.5, ern_build:refused_once/1).
%% unequal: {Namespace, Name}, another module's abstract type Name, of the
%%   module Namespace, that derives neither `equality` nor `compare` and
%%   whose declaration may end in `derives equality`, which a refusal of
%%   `==`, of the equality constraint or of a `derives equality` over a field
%%   meets, whose help names the declaration to end where the job or the
%%   session compiles the module's source, or where the session declared it
%%   (§11.5, ern_build:equality_hinted/2); `undefined` for every other
%%   failure.
%% misplaced_use: true where the parser refuses a `use` after its module's
%%   first declaration or as a statement of a block, with the help that says
%%   where a `use` stands (§11.5), for a doc example inside its module to
%%   give §11.2's help in its place (ern_examples:diagnosed/3); false for
%%   every other failure.
%% use_targets: [[atom(), ...]], the targets of the `use`s the help writes, in
%%   its order and as it writes them (ern_diagnostic:use_help/1), for the shell
%%   to write a `:load` first where the session has not loaded the module
%%   (§11.5, ern_diagnostic:load_first/2); `[]` for every other failure, a
%%   help that names a declaration under the module among them.
%% target_name: [atom(), ...], the whole name that a `use` refused for naming
%%   a type, an alias or a constructor has as its target, or that a `use`
%%   gives an unknown type written unqualified, for the shell to answer
%%   with the `:load` of the module that stands there or declares it
%%   (§11.2, ern_shell:unloaded/2); `undefined` for every other failure.
%% number_mismatch: of a mismatch whose types part at an Int and a Float, in
%%   either order, `convertible` where the help writes the Int as the Float,
%%   `moved` where it moves a lambda's last parameter first, and
%%   `inconvertible` for any other, `%` on a Float among them. The
%%   checker infers the definition of each again to find the integer
%%   literal that is the cause, which it holds here meanwhile (§11.5,
%%   ern_typecheck:literals_named/3); `none` for every other failure.

%% Where a constructor's field's name stands, kind `field`; or where its
%% first argument would stand and could be a field's name or a value,
%% `field_or_value`, or a field's name or a pattern, `field_or_pattern`.
%% namespace is the one the constructor is written with (report §4.2),
%% and constructor_name the name it is written with.
-record(expected_field, {kind, namespace, constructor_name, segments = []}).
%% segments: in a record update, the segments of a path typed before the
%% cursor, whose last the fields completed are the type's reached (§5.6)

%% A call or a constructor the input stops inside, by the namespace and
%% the name written. argument: for a call, the index of the argument at the
%% cursor; for a constructor, that index, `{field, F}` in a named field's
%% value, or `none` where a field's name stands.
-record(enclosing, {namespace, name, argument}).

-endif.
