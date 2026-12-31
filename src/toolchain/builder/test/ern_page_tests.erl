%% Report §11.4: the renderer of the documentation a compiled module
%% carries. `ern doc` writes the whole page, which ern_cli_tests covers;
%% this is the one declaration the shell's `:doc` prints (§11.2).
-module(ern_page_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.4, §11.2: one declaration's entry, its heading, its signature,
%% and its text, and none where the module declares no such name
declaration_test() ->
    Beam = beam(),
    {ok, Page} = ern_page:declaration(Beam, <<"trim">>, entry),
    Text = unicode:characters_to_binary(Page),
    ?assertMatch({0, _}, binary:match(Text, <<"## String.trim">>)),
    %% report §11.4: a function's declaration, its parameters named
    ?assertMatch({_, _}, binary:match(Text, <<"String.trim(text : String) : String">>)),
    ?assertEqual(none, ern_page:declaration(Beam, <<"nosuchname">>, entry)).

%% report §11.4, §3.5: a type with no constructor's code block is its
%% declaration whole, with its parameters and without; and the prelude's
%% page writes a built-in type as §9.1 and §9.2 list it, `Int`,
%% `Address(m)` and `Map(k=, v)`, and its declared Never whole
no_constructor_page_test() ->
    Source = "/// A tag.\nexport type Meters\n\n/// Two tags.\nexport type Void(a, b)\n",
    Beam = compiled(['M'], Source),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Meters">>, <<"```ernest\ntype Meters\n```">>},
                              {<<"Void">>, <<"```ernest\ntype Void(a, b)\n```">>}]],
    Prelude = unicode:characters_to_binary(ern_page:prelude_page()),
    [?assertMatch({_, _}, binary:match(Prelude, Block))
     || Block <- [<<"```ernest\nInt\n```">>, <<"```ernest\nAddress(m)\n```">>,
                  <<"```ernest\nMap(k=, v)\n```">>, <<"```ernest\ntype Never\n```">>]],
    ?assertEqual(nomatch, binary:match(Prelude, <<"type Int">>)).

%% report §11.4, §2.4: a function, a binding and a field named by a word
%% read by its position have their entries as any other name has, the
%% words at their places in each signature
words_read_by_position_page_test() ->
    Source = "/// An event.\nexport type Event = Event(alias : String)\n\n"
             "/// Its alias.\nexport fn alias(needs : Event) : String = needs.alias\n\n"
             "/// Applies.\nexport fn receiving(f : (Int) -> Int receiving m, derives : Int) : Int"
             " receiving m = f(derives)\n\n"
             "/// A value.\nexport let needs = 3\n",
    Beam = compiled(['M'], Source),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Event">>, <<"type Event = Event(alias : String)">>},
                              {<<"alias">>, <<"M.alias(needs : Event) : String">>},
                              {<<"receiving">>,
                               <<"M.receiving(f : (Int) -> Int receiving m, derives : Int) : Int"
                                 " receiving m">>},
                              {<<"needs">>, <<"M.needs : Int">>}]].

%% report §11.4, §3.12: an alias's code block is the alias whole, an alias
%% its body names written as its expansion
alias_page_test() ->
    Source = "/// A pair.\nexport type alias Pair(a) = #(a, a)\n\n"
             "/// Pairs.\nexport type alias Pairs = List(Pair(Int))\n",
    Beam = compiled(['M'], Source),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Page), Block))
     end || {Name, Block} <- [{<<"Pair">>, <<"```ernest\ntype alias Pair(a) = #(a, a)\n```">>},
                              {<<"Pairs">>,
                               <<"```ernest\ntype alias Pairs = List(#(Int, Int))\n```">>}]].

%% report §11.4, §4.2, §11.5: under a `use`, a type's and an alias's
%% declaration and a field's type write each name as a diagnostic of the
%% module does, another module's type whole and a prelude type the `use`
%% hides as `Prelude.List`, as a function's signature does. A regression
%% test: a type that the source writes as the `use`'s last segment was
%% written so, `Vec`
type_under_a_use_page_test() ->
    Interfaces = [begin
                      {ok, #{interface := Given}} = ern_interface:read(compiled(Namespace, Text)),
                      Given
                  end || {Namespace, Text} <-
                             [{['Geo'], "export type Vec = Vec(Int)\n"},
                              {['Geo', 'Vec'], "export type Unit = Unit(Int)\n"},
                              {['Shop'], "export type List = List(Int)\n"},
                              {['Shop', 'List'], "export let one : Int = 1\n"}]],
    {ok, Parsed} =
        ern_parser:parse_string("use Geo.Vec\nuse Shop.List\n\n"
                                "/// A shape.\n"
                                "export type Shape = Shape(\n    /// Where.\n    at : Vec,\n"
                                "    unit : Vec.Unit)\n  | Line(Prelude.List(Vec))\n\n"
                                "/// Shapes.\nexport type alias Shapes = Map(Vec, Shape)\n\n"
                                "/// Moves.\nexport fn move(from : Vec) : Vec = from\n"),
    {ok, Typed, Interface, Env} = ern_typecheck:check(['M'], Parsed, Interfaces),
    {ok, _, Beam} = ern_compile:compile(['M'], Typed, Interface, Env),
    [begin
         {ok, Page} = ern_page:declaration(Beam, Name, entry),
         ?assertMatch({_, {_, _}}, {Text, binary:match(unicode:characters_to_binary(Page), Text)})
     end || {Name, Text} <-
                [{<<"Shape">>, <<"type Shape = Shape(at : Geo.Vec, unit : Geo.Vec.Unit)"
                                 " | Line(Prelude.List(Geo.Vec))\n">>},
                 {<<"Shape">>, <<"at : Geo.Vec`">>},
                 {<<"Shapes">>, <<"type alias Shapes = Map(Geo.Vec, Shape)\n">>},
                 {<<"move">>, <<"M.move(from : Geo.Vec) : Geo.Vec\n">>}]].

%% Appendix E.0 shape rule 6, report §11.4: a doc block's `since` line is
%% its whole last line, and a sentence that ends in "since" and a number
%% is text. A regression test: "The seconds elapsed since 1970" was read
%% as a `since` line, rendered *Since 1970.*, and cut
since_line_test() ->
    Source = "/// The seconds elapsed since 1970\n"
             "export fn elapsed() : Int = 0\n\n"
             "/// The minutes.\n///\n/// since 0.3.0\n"
             "export fn minutes() : Int = 0\n",
    Beam = compiled(['M'], Source),
    {ok, Elapsed} = ern_page:declaration(Beam, <<"elapsed">>, entry),
    ElapsedText = unicode:characters_to_binary(Elapsed),
    ?assertMatch({_, _}, binary:match(ElapsedText, <<"The seconds elapsed since 1970">>)),
    ?assertEqual(nomatch, binary:match(ElapsedText, <<"*Since">>)),
    {ok, Minutes} = ern_page:declaration(Beam, <<"minutes">>, entry),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Minutes),
                                      <<"*Since m 0.3.0.*">>)).

%% report §11.4: a package's module writes each `since` line, the module's
%% and a declaration's own, with the package's name before the version, the
%% first segment of the module's path, in the page, in its head and in one
%% declaration as `:doc` shows them (§11.2), and in the manual page. A
%% regression test: a package's release was written as Ernest's is,
%% *Since 0.1.0.*
package_since_test() ->
    Source = "//! Requests.\n//!\n//! since 0.1.0\n\n"
             "/// Gets.\n///\n/// since 0.2.0\nexport fn get() : Int = 1\n",
    Beam = compiled(['Http'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "http.ern")),
    [?assertMatch({_, _}, binary:match(Page, Line))
     || Line <- [<<"# Ernest module Http\n\n*Since http 0.1.0.*\n\nRequests.">>,
                 <<"```\n\n*Since http 0.2.0.*\n\nGets.">>]],
    ?assertEqual(nomatch, binary:match(Page, <<"*Since 0.">>)),
    {ok, Head} = ern_page:module_head(Beam),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Head),
                                      <<"*Since http 0.1.0.*">>)),
    {ok, Get} = ern_page:declaration(Beam, <<"get">>, entry),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Get),
                                      <<"*Since http 0.2.0.*">>)),
    Manual = manual(Beam),
    [?assertMatch({_, _}, binary:match(Manual, Line))
     || Line <- [<<"\\fISince http 0.1.0.\\fR">>, <<"\\fISince http 0.2.0.\\fR">>]].

%% report §11.4: a manual page's footer names the module's package, as its
%% `since` lines name it, and the version its package's `VERSION` holds,
%% and the toolchain's version text where the job read no version or the
%% module stands at a namespace no package's name may take; a named
%% package's names that package whatever the module's namespace. Written
%% with the code, which named Ernest's release on every page
package_footer_test() ->
    Http = compiled(['Http'], "//! Requests.\n\nexport fn get() : Int = 1\n"),
    Ernest = iolist_to_binary(["\"Ernest ", ern_helpers:roff_escaped(ern_release:version_text()),
                               "\" \"Ernest Manual\""]),
    ?assertMatch({_, _}, binary:match(manual(Http, {own_package, "0.7.0"}),
                                      <<".TH \"Ernest.Http\" \"3ern\" \"\" \"http 0.7.0\" "
                                        "\"Ernest Manual\"\n">>)),
    ?assertMatch({_, _}, binary:match(manual(Http, none), Ernest)),
    Taken = compiled(['Markdown'], "//! Taken.\n\nexport fn one() : Int = 1\n"),
    ?assertMatch({_, _}, binary:match(manual(Taken, {own_package, "0.7.0"}), Ernest)),
    ?assertMatch({_, _}, binary:match(manual(Taken, {package, "leaf", "1.2.0"}),
                                      <<"\"leaf 1.2.0\" \"Ernest Manual\"\n">>)).

%% report §11.4, §2.2: a module's page holds its doc block, its `//!` lines,
%% and a declaration's section the text of its `///` lines, whatever blank
%% lines and comments stand among them, which add nothing to the text
page_of_doc_blocks_test() ->
    Source = "// A header.\n\n//! Requests.\n\n// a note\n//! More.\n\n"
             "/// Gets.\n\n/// Once.\nexport fn get() : Int = 1\n",
    Beam = compiled(['Http'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "http.ern")),
    [?assertMatch({_, _}, binary:match(Page, Text))
     || Text <- [<<"# Ernest module Http\n\nRequests.\nMore.\n">>, <<"\n\nGets.\nOnce.\n">>]],
    {ok, Head} = ern_page:module_head(Beam),
    ?assertMatch({_, _}, binary:match(unicode:characters_to_binary(Head),
                                      <<"Requests.\nMore.">>)).

%% report §11.4, §11.9: a module under a package's top writes the package's
%% name, the first segment of its path, `net` of `Net.Http`
package_since_under_test() ->
    Source = "//! Requests.\n//!\n//! since 0.1.0\n\nexport fn get() : Int = 1\n",
    Beam = compiled(['Net', 'Http'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "net/http.ern")),
    ?assertMatch({_, _}, binary:match(Page, <<"# Ernest module Net.Http\n\n"
                                              "*Since net 0.1.0.*\n\n">>)).

%% report §11.4, Appendix G: a module of the standard library's, and one of
%% a library of the toolchain's own, writes its `since` line as Ernest's
%% release, with no package's name
own_since_test() ->
    [Markdown] = [filename:join(Library, "markdown.erc")
                  || Library <- ern_tree:libraries(), filename:basename(Library) =:= "markdown"],
    [begin
         {ok, Beam} = file:read_file(File),
         Page = unicode:characters_to_binary(ern_page:page(Beam, "own.ern")),
         ?assertMatch({_, _}, binary:match(Page, Title)),
         ?assertEqual(nomatch, binary:match(Page, Named))
     end || {File, Title, Named} <- [{filename:join(ern_prelude:stdlib_directory(), "list.erc"),
                                      <<"# Ernest module List\n\n*Since 0.1.0.*\n\n">>,
                                      <<"*Since list">>},
                                     {Markdown, <<"# Ernest module Markdown\n\n*Since 0.">>,
                                      <<"*Since markdown">>}]].

%% report §11.4, §4.5: a member is headed by the form a program writes at
%% its type, each operand written as its type as a caller writes it, from
%% the root, and its code block's line is the form with its parameters
%% named without their types, its result and its requirement after them;
%% the members follow the module's other declarations, each type's
%% together, the types in the order of their first members, a type's
%% `compare` first, then its infix operators by their text, then its
%% `negate`; and `:doc` shows a member alone in the same form. Written with
%% the layout, and the heading with the form
member_page_test() ->
    Source = "export type Stack(a) = Stack(items : List(a))\n\n"
             "export fn Stack.<>(stack : Stack(a), other : Stack(a)) : Stack(a) =\n"
             "    Stack(items = stack.items <> other.items)\n\n"
             "/// Orders stacks.\n"
             "export fn Stack.compare(left : Stack(a), right : Stack(a)) : Ordering"
             " needs a.compare =\n"
             "    compare(left.items, right.items)\n\n"
             "export type Point = Point(x : Int)\n\n"
             "export fn Point.negate(point : Point) : Point = Point(x = -point.x)\n\n"
             "export fn Point.compare(left : Point, right : Point) : Ordering =\n"
             "    compare(left.x, right.x)\n\n"
             "export fn size(stack : Stack(a)) : Int = List.size(stack.items)\n",
    Beam = compiled(['M'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "m.ern")),
    ?assertEqual([<<"## M.Stack">>, <<"## M.Point">>, <<"## M.size">>,
                  <<"## compare(M.Stack(a), M.Stack(a))">>, <<"## M.Stack(a) <> M.Stack(a)">>,
                  <<"## compare(M.Point, M.Point)">>, <<"## -M.Point">>], headings(Page)),
    [?assertMatch({_, _}, binary:match(Page, Form))
     || Form <- [<<"## compare(M.Stack(a), M.Stack(a))\n\n```ernest\ncompare(left, right) :"
                   " Ordering needs a.compare\n```\n\nOrders stacks.">>,
                 <<"```ernest\nstack <> other : Stack(a)\n```">>,
                 <<"```ernest\ncompare(left, right) : Ordering\n```">>,
                 <<"```ernest\n-point : Point\n```">>,
                 <<"```ernest\nM.size(stack : Stack(a)) : Int\n```">>]],
    {ok, Alone} = ern_page:declaration(Beam, <<"Point.negate">>, entry),
    ?assertEqual(<<"## -M.Point\n\n```ernest\n-point : Point\n```\n\n">>,
                 unicode:characters_to_binary(Alone)).

%% report §11.4, §11.2: a function that has the name of one the host gives
%% every module is headed by its name, on its module's page and alone, as
%% `:doc` writes it. A regression test: it was headed `M.module_info$`
host_named_function_test() ->
    Beam = compiled(['M'], "/// Info.\nexport fn module_info() : Int = 1\n"),
    ?assertEqual([<<"## M.module_info">>],
                 headings(unicode:characters_to_binary(ern_page:page(Beam, "m.ern")))),
    {ok, Alone} = ern_page:declaration(Beam, <<"module_info">>, entry),
    ?assertEqual(<<"## M.module_info\n\n```ernest\nM.module_info() : Int\n```\n\nInfo.\n\n">>,
                 unicode:characters_to_binary(Alone)).

%% report §11.4: a member of a type at an instance of it, a `+` that
%% `geo.ern` declares on `Vec(Int)`, is headed by its operands' own type,
%% the module's name before it, and its code block's line keeps the
%% module's names. Written with the heading
member_at_instance_test() ->
    Source = "export type Vec(a) = Vec(x : a, y : a)\n\n"
             "export fn Vec.+(left : Vec(Int), right : Vec(Int)) : Vec(Int) =\n"
             "    Vec(x = left.x + right.x, y = left.y + right.y)\n",
    Beam = compiled(['Geo'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "geo.ern")),
    ?assertEqual([<<"## Geo.Vec">>, <<"## Geo.Vec(Int) + Geo.Vec(Int)">>], headings(Page)),
    ?assertMatch({_, _}, binary:match(Page, <<"## Geo.Vec(Int) + Geo.Vec(Int)\n\n```ernest\n"
                                              "left + right : Vec(Int)\n```">>)).

%% report §11.4, §4.8: a prelude type's module declares the type's members
%% under the type's name, `Int.compare` and `Int.+`, and its page heads
%% each by its form at the type, the prelude's type written plain, and
%% lists them after its functions in their order, each in its form; the
%% documentation keys each by the type's name and its own, `Int.compare`,
%% as every module keys a member (Appendix H). Written with the layout
prelude_type_members_test() ->
    {ok, Beam} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "int.erc")),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "int.ern")),
    Headings = headings(Page),
    ?assertEqual([<<"## compare(Int, Int)">>, <<"## Int % Int">>, <<"## Int * Int">>,
                  <<"## Int + Int">>, <<"## Int - Int">>, <<"## Int / Int">>, <<"## -Int">>],
                 lists:nthtail(length(Headings) - 7, Headings)),
    [?assertMatch({_, _}, binary:match(Page, Form))
     || Form <- [<<"```ernest\ncompare(left, right) : Ordering\n```">>,
                 <<"```ernest\nleft + right : Int\n```">>,
                 <<"```ernest\ndividend / divisor : Int\n```">>,
                 <<"```ernest\n-int : Int\n```">>]],
    {ok, {docs_v1, _, _, _, _, _, Entries}} = ern_docs:read(Beam),
    Keys = [Key || {{function, Key, _}, _, _, _, _} <- Entries],
    ?assert(lists:member('Int.compare', Keys)),
    ?assert(lists:member('Int.+', Keys)),
    ?assertNot(lists:member(compare, Keys)).

%% report §11.4: a constructor's or a field's doc block is whole within its
%% item, each line after its first at the item's content column, a blank
%% line empty, so that a list, a code block and a second paragraph stay in
%% the item, in the page and in the manual page under the item's `.RS`;
%% and a doc block of one line writes its item as before. A regression
%% test: they were written at the item's margin, a list as items of the
%% constructors' list and the rest at the page's top
item_blocks_test() ->
    Source = "/// A shape.\nexport type Shape =\n"
             "    /// A circle.\n    ///\n    /// - one item\n    /// - another item\n"
             "    Circle(Int)\n"
             "    /// A square.\n    ///\n    /// ```ernest\n    /// Shape.Square(2)\n"
             "    /// ```\n"
             "  | Square(Int)\n\n"
             "/// A point.\nexport type Point = Point(\n"
             "    /// Across.\n    ///\n    /// Second paragraph.\n    x : Int,\n"
             "    /// Down.\n    y : Int)\n",
    Beam = compiled(['M'], Source),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "m.ern")),
    [?assertMatch({_, _}, binary:match(Page, Item))
     || Item <- [<<"- `Circle`: A circle.\n\n  - one item\n  - another item\n">>,
                 <<"- `Square`: A square.\n\n  ```ernest\n  Shape.Square(2)\n  ```\n">>,
                 <<"- `Point`\n  - `x : Int`: Across.\n\n    Second paragraph.\n"
                   "  - `y : Int`: Down.\n">>]],
    Manual = manual(Beam),
    [?assertMatch({_, _}, binary:match(Manual, Item))
     || Item <- [<<"\\fBCircle\\fR: A circle.\n.RS 2\n.IP \\(bu 2\none item\n"
                   ".IP \\(bu 2\nanother item\n.RE\n.IP \\(bu 2\n\\fBSquare\\fR">>,
                 <<"\\fBSquare\\fR: A square.\n.RS 2\n.PP\n.RS 4\n.nf\nShape.Square(2)\n"
                   ".fi\n.RE\n.RE\n">>,
                 <<"\\fBx : Int\\fR: Across.\n.RS 2\n.PP\nSecond paragraph.\n.RE\n"
                   ".IP \\(bu 2\n\\fBy : Int\\fR: Down.\n.RE\n">>]].

%% report §11.4: a type's constructors and fields stand before the first
%% heading of its doc block, in the page, in the manual page and in what
%% `:doc` prints, a `#` line of a code block no heading; first where the
%% block begins with a heading, and last where it has none; and a
%% constructor's fields so in its own doc block. A regression test: they
%% stood after the block, under its last heading
items_before_heading_test() ->
    Source = "/// A shape.\n///\n/// ```\n/// # no heading\n/// ```\n///\n"
             "/// ### Examples\n///\n/// ```ernest\n/// M.Dot\n/// ```\n///\n"
             "/// ### See also\n///\n/// `M.Point`.\n///\n/// since 0.1.0\n"
             "export type Shape =\n    /// A dot.\n    Dot\n\n"
             "/// ### Examples\n///\n/// None.\n"
             "export type Point = Point(\n    /// Across.\n    x : Int)\n\n"
             "/// A line.\nexport type Line =\n    /// A dash.\n    Dash\n\n"
             "/// A mark.\nexport type Mark =\n"
             "    /// A ring.\n    ///\n    /// ### Notes\n    ///\n    /// Round.\n"
             "    Ring(\n        /// Its radius.\n        r : Int)\n"
             "    /// ### Notes\n    ///\n    /// Thin.\n"
             "  | Bar(\n        /// Its width.\n        w : Int)\n",
    Beam = compiled(['Geo'], Source),
    {ok, Shape} = ern_page:declaration(Beam, <<"Shape">>, entry),
    ?assertEqual(<<"## Geo.Shape\n\n```ernest\ntype Shape = Dot\n```\n\n*Since geo 0.1.0.*\n\n"
                   "A shape.\n\n```\n# no heading\n```\n\n- `Dot`: A dot.\n\n"
                   "### Examples\n\n```ernest\nM.Dot\n```\n\n### See also\n\n`M.Point`.\n\n">>,
                 unicode:characters_to_binary(Shape)),
    Page = unicode:characters_to_binary(ern_page:page(Beam, "geo.ern")),
    [?assertMatch({_, _}, binary:match(Page, Text))
     || Text <- [unicode:characters_to_binary(Shape),
                 <<"```\n\n- `Point`\n  - `x : Int`: Across.\n\n### Examples\n\nNone.\n\n">>,
                 <<"```\n\nA line.\n\n- `Dash`: A dash.\n\n">>,
                 <<"A mark.\n\n- `Ring`: A ring.\n  - `r : Int`: Its radius.\n\n  ### Notes\n\n"
                   "  Round.\n- `Bar`\n  - `w : Int`: Its width.\n\n  ### Notes\n\n  Thin.\n\n">>]],
    ?assertMatch({match, _}, re:run(manual(Beam), "A dot\\..*Examples.*See also.*Across\\."
                                                  ".*Examples.*A line\\..*A dash\\.",
                                    [dotall])).

%% report §11.4, §11.6: a function's head longer than the 69 characters a
%% manual page has for one stands there with a parameter to a line, parted
%% at no comma of a parameter's own type, and with its result on a line of
%% its own where the last parameter's leaves no room, as `ern format` lays
%% out a head; one of 69 stands on one line, and so do a binding's name
%% and type however long, and every head of the page in CommonMark. A
%% regression test: each was one line
long_signature_test() ->
    Long = "export fn overlap(first : Int, second : (Int, Bool) -> #(Int, String),"
           " third : Int) : Int =\n    first\n\n",
    Result = "export fn paired(first : List(#(Int, String, String)), second : Int)"
             " : Either(String, List(#(Int, String, String))) =\n    Right(first)\n\n",
    One = "export fn one(first : Int, second : Int, third : Int, f : Bool) : Int =\n"
          "    first\n\n",
    Binding = "export let held : (Int, Int, Int, Int) -> #(Int, Int, Int, Int, String, String) =\n"
              "    fn(a, b, c, d) = #(a, b, c, d, \"\", \"\")\n",
    Beam = compiled(['Geo'], [Long, Result, One, Binding]),
    OneLine = "Geo.one(first : Int, second : Int, third : Int, f : Bool) : Int",
    HeldLine = "Geo.held : (Int, Int, Int, Int) -> #(Int, Int, Int, Int, String, String)",
    Manual = manual(Beam),
    [?assertMatch({_, _}, binary:match(Manual, iolist_to_binary([".nf\n", Lines, "\n.fi\n"])))
     || Lines <- ["Geo.overlap(first : Int,\n"
                  "            second : (Int, Bool) \\-> #(Int, String),\n"
                  "            third : Int) : Int",
                  "Geo.paired(first : List(#(Int, String, String)),\n"
                  "           second : Int)\n"
                  "    : Either(String, List(#(Int, String, String)))",
                  OneLine,
                  string:replace(HeldLine, "->", "\\->")]],
    Page = unicode:characters_to_binary(ern_page:page(Beam, "geo.ern")),
    [?assertMatch({_, _}, binary:match(Page, iolist_to_binary(["```ernest\n", Line, "\n```"])))
     || Line <- ["Geo.overlap(first : Int, second : (Int, Bool) -> #(Int, String), third : Int)"
                 " : Int", OneLine, HeldLine]].

%% Report §11.4: a module's manual page, made in a run as `ern doc --man`
%% makes it, libs/markdown's bindings evaluated first, its footer what
%% Footer names (ern_page:footer()), or with none the toolchain's version
%% text.
manual(Beam) ->
    manual(Beam, none).

manual(Beam, Footer) ->
    Self = self(),
    Options = ern_helpers:quiet(#{init => fun() -> ern_rt:init_modules(['ern@markdown']) end}),
    ok = ern_rt:run_main(fun() -> Self ! {manual, ern_page:manual(Beam, "m.ern", Footer)} end,
                         <<"main">>, Options),
    unicode:characters_to_binary(ern_waits:wait(manual)).

%% The module at Namespace compiled from Source.
compiled(Namespace, Source) ->
    {ok, Typed, Interface, Env} = ern_typecheck:check_string(Namespace, Source),
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env),
    Beam.

%% A page's headings of level two, in order.
headings(Page) ->
    [Line || Line <- binary:split(Page, <<"\n">>, [global]),
             binary:match(Line, <<"## ">>) =:= {0, 3}].

beam() ->
    {ok, Beam} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "string.erc")),
    Beam.
