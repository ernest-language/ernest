%% The site's client in a browser, `make test-browser` (docs/design/site.md,
%% *The live shell*): a headless Chrome, driven over its
%% DevTools protocol, reads the fixture's pages, which OTP's httpd serves,
%% and its panel's session runs on a stub of the server's client at
%% /shell/client.js, fixtures/site/client.js, which has the interface of
%% ernest-httpd's design's *The client* and no socket behind it. The stub
%% keeps what the page asked of each session, which the test reads in the
%% page, and tells the page what the test sets: the attach, the warning, the
%% output and each end. It answers no input as a shell does, and a real
%% shell behind the server's client is a server's to show by hand before a
%% release.
%%
%% The homepage's measures are made on the repository's own site, which a
%% second httpd serves, since the page's height is its claims', which Why
%% gives and the fixture's tree does not hold.
%%
%% The run needs Chrome, which development.md names among what the tests
%% need; where none is found it says so and stops (run/0). It is no part of
%% make test or make test-full. Every test here was written after the code,
%% a regression test, but the homepage's first screen, the placing of a
%% block's tools and the homepage on a narrower page, each written before
%% the code it holds.
-module(ern_browser_tests).

-include_lib("eunit/include/eunit.hrl").

-export([run/0]).

-define(SITE_BASE, "build/browser").
-define(STUB, "fixtures/site/client.js").

%% What the browsers are, by the names their programs go by.
-define(CHROMES, ["google-chrome", "google-chrome-stable", "chromium", "chromium-browser"]).

%% make test-browser: the tests, where a Chrome is found, and otherwise
%% the reason they cannot run, with the status 2.
-spec run() -> no_return().
run() ->
    case chrome() of
        false ->
            io:format("make test-browser: no Chrome found (~s); the test of the site's client"
                      " runs in one~n", [string:join(?CHROMES, ", ")]),
            halt(2);
        _ ->
            halt(case eunit:test(?MODULE, [verbose]) of ok -> 0; _ -> 1 end)
    end.

chrome() ->
    case [Found || Name <- ?CHROMES, Found <- [os:find_executable(Name)], Found =/= false] of
        [Path | _] -> Path;
        [] -> false
    end.

%%
%% The tests
%%

%% docs/design/site.md *The live shell*, *A page kept under the panel* and
%% *The homepage*: each check below, in one browser over the fixture's pages
%% and the repository's own homepage.
client_test_() ->
    {setup, fun started/0, fun stopped/1,
     fun(World) ->
         [{timeout, 120, {Name, fun() -> Check(World) end}} || {Name, Check} <- checks()]
     end}.

checks() ->
    [{"the panel and a session", fun session/1},
     {"Paste, Load and a transcript's Paste", fun pastes/1},
     {"the example's Try it", fun example/1},
     {"the homepage's first screen", fun first_screen/1},
     {"a block's tools placed by its first line", fun tools_placed/1},
     {"the homepage on a narrower page", fun narrower/1},
     {"the header on one line", fun header/1},
     {"a list of modules", fun modules/1},
     {"a package's Copy", fun entry/1},
     {"the navigation that keeps the panel", fun navigation/1},
     {"a reload finds the scroll", fun reloaded/1},
     {"a back to an anchor that loads whole", fun whole_back/1},
     {"a page that does not answer in time", fun slow_page/1},
     {"the reader's place kept as the layout changes", fun place_kept/1},
     {"a page's top kept as the layout changes", fun top_kept/1},
     {"the focus given back below the page's top", fun focus_given_back/1},
     {"the layout a Paste in a narrow window opens", fun kept_layout/1},
     {"the layout where the browser keeps nothing", fun unkept_layout/1},
     {"an address whose fragment is no percent-encoding", fun unencoded/1},
     {"a page still on its way", fun on_its_way/1},
     {"a scroll that ends while a page is fetched", fun scrolled_on_the_way/1},
     {"back to the top a page was put in place at", fun back_to_top/1},
     {"a whole load and a joined session", fun joined/1},
     {"Hide, the handle and F6", fun keyboard/1},
     {"Stop, Start and Restart", fun ends/1},
     {"a stop the client never answers", fun silent_stop/1},
     {"a Stop after a Restart", fun stop_after_restart/1},
     {"a Paste while a session stops", fun paste_while_stopping/1},
     {"pastes after an end", fun dropped_pastes/1},
     {"pastes after a terminal that does not load", fun unloaded_pastes/1},
     {"the handle's drag", fun dragged/1},
     {"the sidebar beside the panel below", fun sidebar_below/1},
     {"a page printed with the panel open", fun printed/1},
     {"the warning and an expiry's notice", fun expiry/1},
     {"a paste larger than the client takes", fun large_paste/1},
     {"the other ends", fun closes/1},
     {"a paste waits for the first output", fun waiting/1},
     {"a terminal or a client that does not load", fun unloaded/1},
     {"two starts while the terminal loads", fun started_twice/1},
     {"a terminal whose stylesheet loads last", fun styled/1},
     {"the shell's page and a phone", fun pages/1},
     {"the homepage on a phone", fun home_on_phone/1},
     {"a module's page on a phone", fun module_page/1},
     {"the contents list on a phone and beside its page", fun contents_list/1},
     {"every page on a phone", fun phone/1},
     {"no exception left by a check", fun none_thrown/1}].

%% docs/design/site.md *The live shell*: no panel opens until
%% the visitor asks; the header's beside button opens it, pressed, and puts
%% the focus in the terminal; the bar names no state before a session, and
%% Start starts one at the panel's size, connecting, the attach new
%% answered by nothing of the page's, then running; the terminal fills the
%% panel with no scrollbar of its own.
session(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    ?assert(eval(Page, "document.querySelector('.shell-panel').hidden")),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    ?assert(eval(Page, "document.body.classList.contains('panel-beside') && document"
                       ".querySelector('.panel-toggle .beside').getAttribute('aria-pressed')"
                       " === 'true'")),
    ?assertEqual(<<>>, eval(Page, state())),
    ?assertEqual(<<"status">>, eval(Page, "document.querySelector('.panel-state').role")),
    Session = start(Page),
    [Rows, Columns] = eval(Page, stubbed(Session) ++ ".size"),
    ?assert(Rows > 0 andalso Columns > 0),
    until(Page, state() ++ " === 'running'"),
    until(Page, rows() ++ ".includes('session 1')"),
    ?assertEqual(<<>>, eval(Page, stubbed(Session) ++ ".keys")),
    ?assert(eval(Page, "document.activeElement.classList.contains('xterm-helper-textarea')")),
    ?assertEqual([0, 0], eval(Page, overflow(".panel-screen"))),
    stop(Page, Session).

%% docs/design/site.md *The live shell*: a block's Paste
%% sends it as one input, bracketed as the shell asked the terminal, and
%% nothing after it; a Load the same, then Enter and `main()`, typed and
%% not entered; a transcript's input its own Paste, its prompt left out; and
%% a long input's Paste stands at the block's visible right edge.
pastes(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    click_tool(Page, "pre.code[data-shell=\"paste\"]", "Paste into the shell"),
    Pasted = keys(Page, Session, <<"\e[201~">>),
    ?assertEqual(<<"\e[200~fn double(value : Int) : Int =\r    value * 2\e[201~">>, Pasted),
    click_tool(Page, "pre.code[data-shell=\"load\"]", "Load into the shell"),
    ?assertEqual(<<"\e[200~export fn main() : Unit =\r    Io.println(\"hello, world\")\e[201~"
                   "\rmain()">>, keys(Page, Session, <<"\rmain()">>)),
    eval(Page, "document.querySelector('pre.transcript[data-shell=\"paste\"] .line-paste')"
               ".click()"),
    ?assertEqual(<<"\e[200~1 + 2\e[201~">>, keys(Page, Session, <<"\e[201~">>)),
    Edge = eval(Page, "(() => { const button = [...document.querySelectorAll('.line-paste')]"
                      ".at(-1); const pre = button.closest('pre'); const at = button"
                      ".getBoundingClientRect(), box = pre.getBoundingClientRect(); return"
                      " [pre.scrollWidth > pre.clientWidth, at.right <= box.right + 0.5,"
                      " at.left >= box.left]; })()"),
    ?assertEqual([true, true, true], Edge),
    stop(Page, Session).

%% docs/design/site.md *The homepage*: the example's button, Try it, under
%% the opening's text, puts the example's code into the shell, opening the
%% panel and starting a session, and its label never changes.
example(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/", {1440, 900}),
    Code = eval(Page, "document.querySelector('.home-use pre.code').textContent"),
    eval(Page, "document.querySelector('.opening .run button').click()"),
    Session = connected(Page, 0),
    ?assert(eval(Page, "document.body.classList.contains('panel-beside')")),
    ?assertEqual(bracketed(Code), keys(Page, Session, <<"\e[201~">>)),
    ?assertEqual(<<"Try it">>, eval(Page, "document.querySelector('.opening .run button')"
                                          ".textContent")),
    stop(Page, Session).

%% A block's text as a Paste sends it, one input, bracketed.
bracketed(Code) ->
    Typed = binary:replace(string:trim(Code, trailing), <<"\n">>, <<"\r">>, [global]),
    <<"\e[200~", Typed/binary, "\e[201~">>.

%% docs/design/site.md *The homepage*: the repository's own
%% homepage at three sizes of the page, each the page's own after the
%% browser's and the system's bars. At 1366 by 650 its first screen holds
%% the heading, the opening, Try it and the four claims; at 1536 by 730
%% the refusal's message, under the session's third input, as well; and at
%% 1920 by 950 both blocks whole and the tour's sentence as well. A part is
%% held by its lower edge.
first_screen(#{page := Page, repository := Url}) ->
    Sizes = [{{1366, 650}, ["#intro-title", ".opening .lead + .lead", ".opening .run button",
                            ".claims ol"]},
             {{1536, 730}, [".session-column :nth-child(3 of .input) + .tok-output"]},
             {{1920, 950}, [".counter-column .block", ".session-column .block", ".next"]}],
    lists:foldl(fun({Size, Parts}, Held) ->
                        fresh(Page, Url ++ "/", Size),
                        drawn(Page),
                        Shown = Held ++ Parts,
                        ?assertEqual({Size, []}, {Size, below_first_screen(Page, Shown)}),
                        Shown
                end, [], Sizes).

%% docs/design/site.md *The live shell*: a block's tools are always shown,
%% over its upper right corner where its first line leaves them room, and
%% on a row of their own above it where it does not, so that the first line
%% is never under them; and they move when the block's width changes. The
%% counter's block, on the fixture's homepage, is wide enough for its first
%% line beside its Copy at the page's full width, and not at a phone's.
tools_placed(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/", {1440, 900}),
    drawn(Page),
    Counter = "document.querySelector('.counter-column .block')",
    ?assertEqual([false, true, true], eval(Page, placing(Counter))),
    resized(Page, {400, 844}),
    until(Page, Counter ++ ".classList.contains('tools-above')"),
    ?assertEqual([true, true, true], eval(Page, placing(Counter))),
    resized(Page, {1440, 900}),
    until(Page, "!" ++ Counter ++ ".classList.contains('tools-above')"),
    ?assertEqual([false, true, true], eval(Page, placing(Counter))).

%% A block's tools as they stand: whether they are on the row above; that
%% they stand where that says, above the code's box or inside it at its
%% corner; and that its first line is not under them, which on the row
%% above is that the line reaches past the room their buttons take.
placing(Block) ->
    "(() => { const block = " ++ Block ++ "; const pre = block.querySelector('pre');"
    " const tools = block.querySelector('.block-tools'); const box ="
    " pre.getBoundingClientRect(); const at = tools.getBoundingClientRect();"
    " const room = tools.lastElementChild.getBoundingClientRect().right -"
    " tools.firstElementChild.getBoundingClientRect().left; const walker ="
    " document.createTreeWalker(pre, NodeFilter.SHOW_TEXT); const line ="
    " document.createRange(); line.selectNodeContents(pre); while (walker.nextNode()) {"
    " const newline = walker.currentNode.data.indexOf('\\n'); if (newline >= 0) {"
    " line.setEnd(walker.currentNode, newline); break; } } const end ="
    " line.getBoundingClientRect().right; const above ="
    " block.classList.contains('tools-above'); return [above, above ? at.bottom <= box.top :"
    " at.top >= box.top && at.right <= box.right, above ? end > box.right - room :"
    " end <= at.left]; })()".

%% docs/design/site.md *The homepage*: on a page of 960 by 950, narrower
%% than the page's full width, the repository's homepage stands Try it over
%% the example and the example's parts one under the other, the counter,
%% the session and the tour's sentence, with a gap between each two; neither
%% block scrolls sideways; and Try it is on the first screen.
narrower(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/", {960, 950}),
    drawn(Page),
    Parts = [".opening .run button", ".counter-column .block", ".session-column .block",
             ".next"],
    Edges = eval(Page, selectors(Parts) ++ ".map((part) => { const box ="
                       " document.querySelector(part).getBoundingClientRect(); return [box.top,"
                       " box.bottom]; })"),
    ?assertEqual([], touching(Parts, Edges)),
    ?assertEqual([0, 0], [lists:nth(2, eval(Page, overflow(Block)))
                          || Block <- [".counter-column pre", ".session-column pre"]]),
    ?assertEqual([], below_first_screen(Page, [".opening .run button"])).

%% docs/design/site.md *The homepage*: on a phone the session's lines wrap
%% where they are longer than its block, the refusal's among them, so that
%% the block does not scroll sideways; and Try it opens the shell's page,
%% where the example's code arrives.
home_on_phone(#{cdp := Cdp, url := Url}) ->
    Phone = page(Cdp, {390, 844}, true),
    fresh(Phone, Url ++ "/", {390, 844}),
    ?assertEqual(0, lists:nth(2, eval(Phone, overflow(".session-column pre")))),
    Code = eval(Phone, "document.querySelector('.home-use pre.code').textContent"),
    eval(Phone, "document.querySelector('.opening .run button').click()"),
    arrived(Phone, "location.pathname === '/shell/' && document.readyState === 'complete'"),
    Session = connected(Phone, 0),
    ?assertEqual(bracketed(Code), keys(Phone, Session, <<"\e[201~">>)),
    stop(Phone, Session).

%% The parts, by their selectors, whose lower edge stands below the first
%% screen, each with that edge in pixels from the page's top.
below_first_screen(Page, Parts) ->
    eval(Page, selectors(Parts) ++ ".map((part) => [part, document.querySelector(part)"
               ".getBoundingClientRect().bottom + document.scrollingElement.scrollTop])"
               ".filter(([, edge]) => edge > innerHeight)").

%% The parts, each with the one after it, where the one after begins no
%% lower than the lower edge of the one before, by their edges, each its top
%% and its bottom.
touching([Upper, Lower | Parts], [[_, Bottom], [Top, _] = Edge | Edges]) ->
    [{Upper, Lower} || Top =< Bottom] ++ touching([Lower | Parts], [Edge | Edges]);
touching(_, _) ->
    [].

%% The selectors as a list in the page's script.
selectors(Parts) ->
    "[" ++ string:join(["'" ++ Part ++ "'" || Part <- Parts], ", ") ++ "]".

%% docs/design/site.md *Every page*: from the page's full width down to the
%% menu's fold, 760 pixels, the header's links and the panel's buttons after
%% them stand on one line, none over another, and the page scrolls sideways
%% at no width, with the panel closed and with it open, beside and, where
%% beside has no room, below. The widths are the page's full width, the
%% last with both buttons and the first with one, the last of the wider
%% gaps and the first of the closer ones, and the last before the fold. The
%% measure is of this machine's font, and does not cover a wider one.
header(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/packages/", {1440, 900}),
    Measure = "(() => { const boxes = [...document.querySelectorAll('.brand, .site-nav a,"
              " .panel-toggle button')].map((each) => each.getBoundingClientRect())"
              ".filter((box) => box.width > 0); const middles = new Set(boxes.map((box) =>"
              " Math.round((box.top + box.bottom) / 2))); return [boxes.length, middles.size,"
              " boxes.slice(1).every((box, index) => box.left > boxes[index].right),"
              " document.documentElement.scrollWidth <= innerWidth]; })()",
    Measured = fun(Width) ->
                   resized(Page, {Width, 900}),
                   drawn(Page),
                   {Width, eval(Page, Measure)}
               end,
    %% the brand, nine links and the buttons shown
    Fits = [{Width, [10 + Buttons, 1, true, true]}
            || {Width, Buttons} <- [{1168, 2}, {1000, 2}, {999, 1}, {900, 1}, {899, 1},
                                    {761, 1}]],
    Widths = [Width || {Width, _} <- Fits],
    ?assertEqual(Fits, [Measured(Width) || Width <- Widths]),
    resized(Page, {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    ?assert(eval(Page, "document.body.classList.contains('panel-beside')")),
    ?assertEqual(Fits, [Measured(Width) || Width <- Widths]),
    ?assert(eval(Page, "document.body.classList.contains('panel-below')")).

%% docs/design/site.md *The other pages*: in a list of modules a name
%% breaks after a dot and never inside a segment. From 56.25em, 900 pixels,
%% each purpose begins at one place, right of every name; under it a
%% purpose begins below its name. The fixture's names are short, so its
%% line of a name with a dot is put in twice more under longer names: one
%% the column widens for, and one longer than the column's 17.5rem, the
%% only one that breaks.
modules(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/packages/ernest-epx/", {1366, 900}),
    eval(Page, "[...document.querySelectorAll('.modules li')].filter((line) =>"
               " line.querySelector('wbr')).forEach((line) => { for (const last of"
               " ['Aegis128L', 'SecretstreamXchacha20poly1305']) { const longer ="
               " line.cloneNode(true); (" ++ renamed() ++ ")(longer.querySelector('code'),"
               " ['Libsodium.', last]); line.after(longer); } })"),
    ?assertEqual(4, eval(Page, "document.querySelectorAll('.modules li').length")),
    Measure = "(() => { const lines = [...document.querySelectorAll('.modules li')].map("
              "(line) => { const name = (" ++ named() ++ ")(line.querySelector('code'));"
              " const purpose = document.createRange(); purpose.selectNodeContents("
              "line.querySelector('span')); return { ...name, purpose:"
              " purpose.getClientRects()[0] }; }); const names = (kept) =>"
              " lines.filter(kept).map((line) => line.text); const starts = lines.map((line) =>"
              " line.purpose.left); const right = Math.max(...lines.map((line) => line.right));"
              " return [names((line) => line.cut), names((line) => line.broken),"
              " new Set(starts).size === 1 && starts[0] > right,"
              " lines.every((line) => line.purpose.top >= line.bottom)]; })()",
    Measured = fun(Width) ->
                   resized(Page, {Width, 900}),
                   drawn(Page),
                   {Width, eval(Page, Measure)}
               end,
    %% the names cut inside a segment, the names over several lines, whether
    %% the purposes stand in a column of their own, and whether each is below
    Beside = [[], [<<"Libsodium.SecretstreamXchacha20poly1305">>], true, false],
    Below = [[], [], false, true],
    Expected = [{1366, Beside}, {900, Beside}, {899, Below}, {500, Below}],
    ?assertEqual(Expected, [Measured(Width) || {Width, _} <- Expected]).

%% docs/design/site.md *The other pages*: on a phone a module's name breaks
%% after a dot in its page's title and in its declarations' headings; a
%% segment wider than its line is cut where the line ends; and the page is
%% no wider than the screen under either. The fixture's module's name is
%% put longer in the two places.
module_page(#{cdp := Cdp, url := Url}) ->
    Phone = page(Cdp, {390, 844}, true),
    open(Phone, Url ++ "/packages/ernest-epx/epx/gc.html", {390, 844}),
    Places = "['.article h1', 'h2.declaration code']"
             ".map((place) => document.querySelector(place))",
    Measured = fun(Segments) ->
                   eval(Phone, Places ++ ".forEach((name) => (" ++ renamed() ++ ")(name, "
                               ++ Segments ++ "))"),
                   drawn(Phone),
                   eval(Phone, "[document.documentElement.scrollWidth <="
                               " document.documentElement.clientWidth, ..." ++ Places
                               ++ ".map((" ++ named() ++ ")).map((name) =>"
                               " [name.broken, name.cut])]")
               end,
    %% whether the page fits, and whether each name breaks and is cut
    ?assertEqual([true, [true, false], [true, false]],
                 Measured("['Libsodium.', 'KeyEncapsulation.', 'KeyDerivation.',"
                          " 'generateKeyPair']")),
    ?assertEqual([true, [true, true], [true, true]],
                 Measured("['Libsodium.', 'OneTimeAuthentication'.repeat(4) + '.', 'create']")).

%% docs/design/site.md *The look*: on a phone the contents list is folded
%% under its label, so that a page with a long one, the library's `List`,
%% has its title on the first screen, and a tap on the label opens it; on a
%% desktop the list is shown and its label is not, and the script marks the
%% section being read in it, its link in view.
contents_list(#{cdp := Cdp, repository := Url}) ->
    Shown = "['.contents summary', '.contents li a'].map((part) =>"
            " document.querySelector(part).checkVisibility())",
    Phone = page(Cdp, {390, 844}, true),
    open(Phone, Url ++ "/man/stdlib/list.html", {390, 844}),
    ?assertEqual([true, false], eval(Phone, Shown)),
    ?assertEqual([], below_first_screen(Phone, [".article h1"])),
    [X, Y] = eval(Phone, "(() => { const box = document.querySelector('.contents summary')"
                         ".getBoundingClientRect(); return [box.left + 20,"
                         " (box.top + box.bottom) / 2]; })()"),
    tap(Phone, X, Y),
    until(Phone, "document.querySelector('.contents li a').checkVisibility()"),
    Wide = page(Cdp, {1366, 768}, false),
    open(Wide, Url ++ "/man/stdlib/list.html", {1366, 768}),
    ?assertEqual([false, true], eval(Wide, Shown)),
    eval(Wide, "[...document.querySelectorAll('h2.declaration')].at(-1).scrollIntoView()"),
    until(Wide, "(() => { const link = document.querySelector('.contents"
                " [aria-current=\"location\"]'); if (link === null) return false; const at ="
                " link.getBoundingClientRect(); const box = link.closest('details')"
                ".getBoundingClientRect(); return at.height > 0 && at.top >= box.top"
                " && at.bottom <= box.bottom; })()").

%% The page's function that writes a name's element longer, as the generator
%% wrote it: the segments given in place of its own, each but the last with
%% a place to break after it. A name the generator gave no such place is
%% left as it is.
renamed() ->
    "(name, segments) => { const place = name.querySelector('wbr'); if (place !== null) {"
    " name.replaceChildren(...segments.flatMap((segment, index) => index === 0 ? [segment] :"
    " [place.cloneNode(), segment])); } }".

%% The page's function that reads a name's element as it is drawn: its text;
%% whether a segment, a text between two places to break, is over several
%% lines, and whether the name is; and its right and lower edges.
named() ->
    "(name) => { const segments = [...name.childNodes].filter((node) => node.nodeType ==="
    " Node.TEXT_NODE).map((node) => { const range = document.createRange();"
    " range.selectNodeContents(node); return [...range.getClientRects()]; }); const boxes ="
    " segments.flat(); return { text: name.textContent, cut: segments.some((segment) =>"
    " segment.length > 1), broken: new Set(boxes.map((box) => box.top)).size > 1, right:"
    " Math.max(...boxes.map((box) => box.right)), bottom: Math.max(...boxes.map((box) =>"
    " box.bottom)) }; }".

%% docs/design/site.md *The other pages*: the line of a package's release
%% ends in a button that copies the package's entry of package.conf laid out
%% over lines, two spaces a level, here on a page put in place under the
%% open panel; a package with no release named has none. What the script
%% gives the clipboard is read in the clipboard's place, since a headless
%% browser asks nobody for leave to write there.
entry(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click(); window.stayed = true;"
               " navigator.clipboard.writeText = (text) => { window.copied = text; }"),
    eval(Page, "document.querySelector('.site-nav a[href=\"/packages/\"]').click()"),
    until(Page, "document.querySelectorAll('.packages li').length === 2"),
    ?assert(eval(Page, "window.stayed")),
    ?assertEqual([1, 0], eval(Page, "[...document.querySelectorAll('.packages li')].map((line) =>"
                                    " line.querySelectorAll('button').length)")),
    eval(Page, "document.querySelector('.packages [data-entry]"
               " [aria-label=\"Copy the entry for package.conf\"]').click()"),
    ?assertEqual(<<"{\n  \"name\": \"epx\",\n  \"version\": \"0.5.0\",\n"
                   "  \"url\": \"https://github.com/joagre/ernest-epx/releases/download/v0.5.0/"
                   "epx-0.5.0.tar.gz\",\n"
                   "  \"sha256\": \"0c4aaabb3c50767d1126bc0435f41d5f"
                   "c205b9e576fa7b11df206f3dd0081c29\"\n}">>, eval(Page, "window.copied")).

%% docs/design/site.md *The live shell*: while the panel is
%% open a link fetches its page and puts its main in place, the panel, its
%% session and its screen kept; the new page's blocks have their tools, the
%% header marks its room, it starts at its top, the next Tab reaches the
%% skip link and its title is said; back returns to the page and its
%% scroll, and forward to the next page and the scroll the reader left it
%% at; a link to another page's anchor puts it in view, and back and
%% forward find it there again. The window is short, so that the fixture's
%% second page scrolls.
navigation(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 400}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    eval(Page, "window.kept = document.querySelector('.xterm'); document.querySelector('.page')"
               ".scrollTop = 300"),
    Kept = eval(Page, "document.querySelector('.page').scrollTop"),
    ?assert(Kept > 0),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    ?assert(eval(Page, "window.kept === document.querySelector('.xterm') && " ++ state()
                       ++ " === 'running'")),
    ?assert(eval(Page, "document.querySelectorAll('main .block-tools').length > 0")),
    ?assertEqual(<<"Guide">>, eval(Page, "document.querySelector('.site-nav"
                                         " [aria-current=\"page\"]').textContent")),
    ?assertEqual(0, eval(Page, "document.querySelector('.page').scrollTop")),
    key(Page, "Tab", 9),
    ?assertEqual(<<"skip-link">>, eval(Page, "document.activeElement.className")),
    ?assert(eval(Page, "document.querySelector('.announcer').textContent === document.title")),
    Left = scrolled_to_end(Page),
    eval(Page, "history.back()"),
    until(Page, "location.pathname === '/guide/1.html' && document.title.startsWith('1.')"),
    ?assertEqual(Kept, eval(Page, "document.querySelector('.page').scrollTop")),
    ?assert(eval(Page, "window.kept === document.querySelector('.xterm')")),
    eval(Page, "history.forward()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    ?assertEqual(Left, eval(Page, "document.querySelector('.page').scrollTop")),
    eval(Page, "history.back()"),
    until(Page, "location.pathname === '/guide/1.html' && document.title.startsWith('1.')"),
    eval(Page, "document.querySelector('main a[href=\"/guide/2.html#2.1\"]').click()"),
    until(Page, "location.pathname + location.hash === '/guide/2.html#2.1'"),
    ?assert(eval(Page, "(() => { const top = document.getElementById('2.1')"
                       ".getBoundingClientRect().top; return top >= 0 && top < innerHeight; })()")),
    Anchored = eval(Page, "document.querySelector('.page').scrollTop"),
    ?assert(Anchored > 0),
    eval(Page, "history.back()"),
    until(Page, "location.pathname === '/guide/1.html' && document.title.startsWith('1.')"),
    eval(Page, "history.forward()"),
    until(Page, "location.hash === '#2.1' && document.title.startsWith('2.')"),
    ?assertEqual(Anchored, eval(Page, "document.querySelector('.page').scrollTop")),
    ?assertEqual(1, eval(Page, "stub.sessions.length")),
    stop(Page, Session).

%% The page's column scrolled to its end, as a reader scrolls it, once the
%% scroll has ended: where it ended.
scrolled_to_end(Page) ->
    eval(Page, "new Promise((resolve) => { const page = document.querySelector('.page');"
               " page.addEventListener('scrollend', () => resolve(page.scrollTop),"
               " { once: true }); page.scrollTop = page.scrollHeight; })").

%% docs/design/site.md *The live shell*: a reload, or a page loaded whole
%% again, finds the scroll the reader left, as the browser restores it,
%% after pages put in place under the panel and the panel closed; and with
%% the panel open, whose column the browser does not restore, the scroll
%% the history kept for it. A regression test, written after the code: the
%% reload found the page's top.
reloaded(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Scroll = "new Promise((resolve) => { addEventListener('scrollend', () =>"
             " resolve(scrollY), { once: true }); scrollTo(0, 3000); })",
    ?assertEqual(3000, eval(Page, Scroll)),
    reload(Page),
    until(Page, "scrollY === 3000"),
    ?assertEqual(<<"auto">>, eval(Page, "history.scrollRestoration")),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Column = trunc(scrolled_to_end(Page) / 2),
    eval(Page, "new Promise((resolve) => { const page = document.querySelector('.page');"
               " page.addEventListener('scrollend', () => resolve(true), { once: true });"
               " page.scrollTop = " ++ integer_to_list(Column) ++ "; })"),
    reload(Page),
    ?assertEqual(Column, eval(Page, "document.querySelector('.page').scrollTop")).

%% The page loaded again, as the browser's reload does.
reload(Page) ->
    eval(Page, "window.leaving = true"),
    call(Page, <<"Page.reload">>, #{}),
    until(Page, "!window.leaving && document.readyState === 'complete' && typeof panel ==="
                " 'object' && panel.element !== null").

%% docs/design/site.md *Anchors* and *The live shell*: an address from
%% outside the site's links may hold a fragment that is no
%% percent-encoding, as one copied before the site encoded its fragments
%% did, `#Int.%`; back to it under the panel puts its page in place, says
%% its title and throws nothing, the fragment read as the browser reads it.
%% A regression test, written after the code.
unencoded(#{page := Page, url := Url, cdp := Cdp}) ->
    fresh(Page, Url ++ "/guide/2.html", {1440, 900}),
    open(Page, Url ++ "/guide/1.html#100%", {1440, 900}),
    Before = length(exceptions(Cdp)),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    eval(Page, "history.back()"),
    until(Page, "shown === '/guide/1.html' && document.querySelector('.announcer').textContent"
                " === document.title && document.title.startsWith('1.')"),
    ?assertEqual(<<"#100%">>, eval(Page, "location.hash")),
    ?assertEqual([], lists:nthtail(Before, exceptions(Cdp))).

%% docs/design/site.md *The live shell*: back and forward go
%% where the visitor last asked. A move made while a page is on its way
%% fetches its own, even the page that still shows, and the one it replaced
%% is dropped, its failure with it. The fetches are held here, so that the
%% order is the test's.
on_its_way(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    eval(Page, "window.stayed = true; window.held = []; window.real = window.fetch;"
               " window.fetch = (...args) => new Promise((resolve, reject) =>"
               " held.push({ args, resolve, reject }))"),
    eval(Page, "history.back()"),
    until(Page, "location.pathname === '/guide/1.html' && held.length === 1"),
    eval(Page, "history.forward()"),
    until(Page, "location.pathname === '/guide/2.html' && held.length === 2"),
    eval(Page, "held[0].reject(new Error('dropped'))"),
    eval(Page, "real(...held[1].args).then(held[1].resolve)"),
    until(Page, "document.querySelector('main a[href=\"/guide/2.html#2.1\"]') === null"
                " && document.title.startsWith('2.') && shown === '/guide/2.html'"),
    ?assert(eval(Page, "location.pathname === '/guide/2.html' && window.stayed === true")).

%% docs/design/site.md *A page kept under the panel*: the scroll of the
%% page still in view is not kept for the page back is fetching, whose
%% entry the history has moved to already, neither as a scroll ends nor at
%% a link pressed meanwhile: the page opens where the reader left it,
%% loaded whole where its fetch fails and put in place where it does not.
%% The fetches are held here. A regression test, written after the code:
%% the page opened where the other was scrolled to.
scrolled_on_the_way(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/4.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    column_scrolled(Page, 500),
    Next = fun(Number) ->
               eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
               until(Page, "location.pathname === '/guide/" ++ Number ++ ".html'"
                           " && document.title.startsWith('" ++ Number ++ ".')")
           end,
    Back = fun() ->
               eval(Page, "window.stayed = true; window.held = []; window.real = window.fetch;"
                          " window.fetch = (...args) => new Promise((resolve, reject) =>"
                          " held.push({ args, resolve, reject })); history.back()"),
               until(Page, "location.pathname === '/guide/4.html' && held.length === 1"),
               column_scrolled(Page, 900),
               ?assertEqual(500, eval(Page, "history.state.scroll"))
           end,
    Next("5"),
    Back(),
    eval(Page, "held[0].reject(new Error('down'))"),
    arrived(Page, "window.stayed === undefined && document.readyState === 'complete'"
                  " && typeof panel === 'object' && document.title.startsWith('4.')"),
    ?assertEqual(500, eval(Page, "document.querySelector('.page').scrollTop")),
    Next("5"),
    Back(),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click();"
               " window.fetch = real; real(...held[1].args).then(held[1].resolve)"),
    until(Page, "location.pathname === '/guide/6.html' && document.title.startsWith('6.')"),
    eval(Page, "history.back()"),
    until(Page, "location.pathname === '/guide/4.html' && document.title.startsWith('4.')"),
    ?assertEqual(500, eval(Page, "document.querySelector('.page').scrollTop")).

%% The page's column scrolled to a place other than its own, once the
%% scroll has ended and the page's own listener has heard it.
column_scrolled(Page, Top) ->
    ?assertEqual(Top, eval(Page, "new Promise((resolve) => { const page ="
                                 " document.querySelector('.page'); page.addEventListener("
                                 "'scrollend', () => resolve(page.scrollTop), { once: true });"
                                 " page.scrollTop = " ++ integer_to_list(Top) ++ "; })")).

%% docs/design/site.md *A page kept under the panel*: a page put in place at
%% its top keeps that place in the history's entry though no scroll ended
%% there, so that back from an anchor of its own finds the top. A regression
%% test, written after the code it holds.
back_to_top(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/3.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/4.html' && document.title.startsWith('4.')"),
    ?assertEqual(0, eval(Page, "document.querySelector('.page').scrollTop")),
    eval(Page, "location.hash = '#4.2'"),
    until(Page, "document.querySelector('.page').scrollTop > 0"),
    eval(Page, "history.back()"),
    until(Page, "location.hash === '' && document.querySelector('.page').scrollTop === 0").

%% docs/design/site.md *The live shell*, ernest-httpd's design
%% *The client*: a page loaded whole opens the panel as it was kept; a
%% session the client says this browser joined is asked to draw its line
%% again, C-l, and a paste into it is bracketed by the page itself, since
%% its shell asked an earlier terminal.
joined(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    open(Page, Url ++ "/guide/1.html", {1440, 900}),
    ?assert(eval(Page, "document.body.classList.contains('panel-beside') && !document"
                       ".querySelector('.shell-panel').hidden")),
    eval(Page, "window.stubMode = { joined: true }"),
    Session = start(Page),
    ?assertEqual(<<12>>, keys(Page, Session, <<12>>)),
    until(Page, rows() ++ ".includes('again')"),
    click_tool(Page, "pre.code[data-shell=\"paste\"]", "Paste into the shell"),
    ?assertMatch(<<"\e[200~fn double", _/binary>>, keys(Page, Session, <<"\e[201~">>)),
    stop(Page, Session).

%% docs/design/site.md *The live shell*: Hide hides the panel
%% and keeps the session, the header's button marked with a dot and the
%% focus given back to it, and a link keeps the hidden session's page; the
%% handle is a separator the arrow keys move; F6 in the terminal moves the
%% focus to the panel's controls.
keyboard(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    eval(Page, "session.terminal.focus()"),
    key(Page, "F6", 117),
    ?assert(eval(Page, "document.activeElement === panel.start")),
    Before = eval(Page, "document.querySelector('.shell-panel').getBoundingClientRect().width"),
    eval(Page, "document.querySelector('.panel-handle').focus()"),
    key(Page, "ArrowLeft", 37),
    After = eval(Page, "document.querySelector('.shell-panel').getBoundingClientRect().width"),
    ?assert(After > Before),
    eval(Page, "session.terminal.focus()"),
    eval(Page, "document.querySelector('.panel-bar [aria-label=\"Hide the shell\"]').click()"),
    ?assert(eval(Page, "document.querySelector('.shell-panel').hidden && " ++ state()
                       ++ " === 'running'")),
    ?assert(eval(Page, "document.querySelector('.panel-toggle .beside').classList"
                       ".contains('waiting')")),
    ?assertEqual(<<"BUTTON">>, eval(Page, "document.activeElement.tagName")),
    eval(Page, "window.kept = document.querySelector('.xterm');"
               " document.querySelector('.site-nav a[href=\"/tour/\"]').click()"),
    until(Page, "location.pathname === '/tour/'"),
    ?assert(eval(Page, "window.kept === document.querySelector('.xterm')")),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    stop(Page, Session).

%% docs/design/site.md *The live shell*: Stop asks the client
%% to stop, and the session's end `stopped` is marked in the terminal in the
%% bar's word, which then takes no keys; Start after an end begins below the
%% ended screen, and Restart, a stop and a new session, on a clear one.
%% Where the Restart's session is turned away, the Start after it begins
%% below that ended screen; a regression test, since it cleared the screen.
ends(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    First = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    stop(Page, First),
    until(Page, rows() ++ ".endsWith('stopped |')"),
    ?assert(eval(Page, "session.terminal.options.disableStdin")),
    ?assertEqual(<<"Start">>, eval(Page, "panel.start.textContent")),
    Second = start(Page),
    until(Page, state() ++ " === 'running' && " ++ rows() ++ ".includes('stopped')"),
    eval(Page, "panel.start.click()"),
    asked(Page, Second, "stop"),
    Third = connected(Page, Second + 1),
    until(Page, state() ++ " === 'running' && !" ++ rows() ++ ".includes('stopped')"),
    eval(Page, "window.stubMode = { refused: true }; panel.start.click()"),
    Refused = connected(Page, Third + 1),
    until(Page, state() ++ " === 'unavailable'"),
    eval(Page, "window.stubMode = {}"),
    Last = start(Page),
    ?assertEqual(Refused + 1, Last),
    until(Page, state() ++ " === 'running'"),
    drawn(Page),
    ?assert(eval(Page, rows() ++ ".includes('unavailable')")),
    stop(Page, Last).

%% docs/design/site.md *The live shell*: the client's warning
%% is a banner that says the seconds once, and Extend asks the client to
%% extend and takes it down; an expiry closes the panel and gives the page
%% its width, the layout kept as it was, and the notice at the window's
%% bottom says why, in the client's lifetime spoken, with an icon that opens
%% the shell and one that closes it, closed by a click anywhere or by Escape
%% outside the terminal.
expiry(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    told(Page, Session, "told.warning(60000)"),
    until(Page, "!document.querySelector('.panel-warning').hidden"),
    ?assertEqual(<<"alert">>, eval(Page, "document.querySelector('.panel-warning').role")),
    ?assertEqual(<<"The session ends in 60 seconds.Extend">>,
                 eval(Page, "document.querySelector('.panel-warning').textContent")),
    eval(Page, "document.querySelector('.panel-warning button').click()"),
    asked(Page, Session, "extend"),
    ?assert(eval(Page, "document.querySelector('.panel-warning').hidden")),
    told(Page, Session, "end('expired')"),
    until(Page, state() ++ " === 'expired'"),
    ?assert(eval(Page, "document.querySelector('.shell-panel').hidden && !document.body"
                       ".classList.contains('panel-beside')")),
    ?assertEqual(<<"The shell ended after 5 minutes without a key; opening it starts a new one.">>,
                 eval(Page, "document.querySelector('.notice span').textContent")),
    ?assertEqual([<<"Open the shell">>, <<"Close this notice">>],
                 eval(Page, "[...document.querySelectorAll('.notice button')]"
                            ".map((button) => button.getAttribute('aria-label'))")),
    ?assertEqual(<<"beside">>, eval(Page, "localStorage.getItem('ernest.panel')")),
    click(Page, 300, 400),
    ?assertEqual(0, eval(Page, "document.querySelector('.notice').childElementCount")),
    eval(Page, "panel.notice.append('x')"),
    key(Page, "Escape", 27),
    ?assertEqual(0, eval(Page, "document.querySelector('.notice').childElementCount")).

%% docs/design/site.md *The live shell*, *A Paste*: a paste of more bytes
%% than the client's limit is not sent, the notice says so with one icon,
%% which closes it, and the session goes on: the warning stays, and the next
%% paste is sent.
large_paste(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    told(Page, Session, "told.warning(60000)"),
    until(Page, "!document.querySelector('.panel-warning').hidden"),
    eval(Page, "session.terminal.paste('x'.repeat(65536))"),
    ?assertEqual(<<"The paste was not sent: it is larger than 65,536 bytes.">>,
                 eval(Page, "document.querySelector('.notice span').textContent")),
    ?assertEqual([<<"Close this notice">>],
                 eval(Page, "[...document.querySelectorAll('.notice button')]"
                            ".map((button) => button.getAttribute('aria-label'))")),
    ?assertNot(eval(Page, "document.querySelector('.panel-warning').hidden")),
    ?assertEqual(<<>>, eval(Page, stubbed(Session) ++ ".keys")),
    eval(Page, "document.querySelector('.notice button').click()"),
    ?assertEqual(0, eval(Page, "document.querySelector('.notice').childElementCount")),
    eval(Page, "session.terminal.paste('y')"),
    ?assertEqual(bracketed(<<"y">>), keys(Page, Session, <<"\e[201~">>)),
    ?assert(eval(Page, "document.querySelector('.panel-warning').hidden")),
    stop(Page, Session).

%% docs/design/site.md *The live shell*, ernest-httpd's design
%% *The client*: a session taken over is `taken over` and one unavailable
%% `unavailable`, each shown in the panel, and a lost one is `disconnected`.
closes(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    lists:foreach(fun({Reason, Word}) ->
                      Session = start(Page),
                      until(Page, state() ++ " === 'running'"),
                      told(Page, Session, "end('" ++ Reason ++ "')"),
                      until(Page, state() ++ " === '" ++ Word ++ "'"),
                      until(Page, rows() ++ ".endsWith('" ++ Word ++ " |')"),
                      ?assertNot(eval(Page, "document.querySelector('.shell-panel').hidden"))
                  end, [{"takenOver", "taken over"}, {"unavailable", "unavailable"},
                        {"lost", "disconnected"}]).

%% docs/design/site.md *The live shell*: a paste for a session
%% that is starting waits for the session's first output, as a person
%% waits for the prompt, and goes once it comes.
waiting(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "window.stubMode = { held: true }"),
    click_tool(Page, "pre.code[data-shell=\"paste\"]", "Paste into the shell"),
    Session = connected(Page, 0),
    until(Page, state() ++ " === 'running'"),
    ?assertEqual(<<>>, eval(Page, stubbed(Session) ++ ".keys")),
    told(Page, Session, "prompt()"),
    ?assertMatch(<<"\e[200~fn double", _/binary>>, keys(Page, Session, <<"\e[201~">>)),
    stop(Page, Session).

%% docs/design/site.md *The live shell*: a terminal whose script
%% does not load is `disconnected`, the page's own word, and the next Start
%% loads it again; and so is a client the server does not answer, here one
%% moved aside. The check at the end of the run reads that no exception was
%% left. The terminal's failure is made in the page, so that it comes when
%% asked.
unloaded(#{page := Page, url := Url, site := Site}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    unloading(Page),
    eval(Page, "panel.start.click()"),
    until(Page, state() ++ " === 'disconnected'"),
    eval(Page, "delete document.head.append"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    stop(Page, Session),
    Client = filename:join([Site, "shell", "client.js"]),
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    ok = file:rename(Client, Client ++ ".aside"),
    try
        eval(Page, "panel.start.click()"),
        until(Page, state() ++ " === 'disconnected'")
    after
        ok = file:rename(Client ++ ".aside", Client)
    end,
    Again = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    stop(Page, Again).

%% The page's head made to fail the terminal's script, until its own
%% `append` is deleted.
unloading(Page) ->
    eval(Page, "document.head.append = function (element) { if (element.src?.includes('xterm'))"
               " { setTimeout(() => element.onerror(new Event('error'))); } else"
               " { Element.prototype.append.call(this, element); } }").

%% docs/design/site.md *The live shell*: a second Start made
%% while the terminal still loads starts no second session.
started_twice(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "panel.start.click(); panel.start.click()"),
    Session = connected(Page, 0),
    until(Page, rows() ++ ".includes('session 1')"),
    ?assertEqual(1, eval(Page, "stub.sessions.length")),
    stop(Page, Session).

%% docs/design/site.md *The live shell*: the terminal opens once its
%% stylesheet has loaded, however long after its scripts, and fills its
%% panel from the session's first line. One opened before it was drawn
%% unstyled, its screen and its accessibility tree in the page's flow and
%% taller than the panel. The stylesheet is held in the page, so that it
%% comes last when asked. The shell's page has loaded its client for its
%% numbers, so a terminal that did not wait would be open once the fit
%% addon has run. A regression test, written after the code.
styled(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/shell/", {1440, 900}),
    until(Page, "document.querySelector('[data-limit]').textContent !== 'a while'"),
    eval(Page, "document.head.append = function (element) { if (element.href?.includes"
               "('xterm.css')) { window.heldStyle = element; } else"
               " { Element.prototype.append.call(this, element); } }"),
    eval(Page, "panel.start.click()"),
    until(Page, "window.heldStyle !== undefined && typeof FitAddon === 'object'"),
    ?assert(eval(Page, "document.querySelector('.panel-screen .xterm') === null && "
                       ++ state() ++ " === 'loading'")),
    eval(Page, "delete document.head.append; document.head.append(heldStyle)"),
    Session = connected(Page, 0),
    until(Page, rows() ++ ".includes('session 1')"),
    ?assertEqual([0, 0], eval(Page, overflow(".panel-screen"))),
    stop(Page, Session).

%% docs/design/site.md *The live shell* and *The other pages*:
%% the shell's page says the client's limits in its list, the times spoken
%% and the counts in digits, holds the panel in its frame and scrolls in
%% neither direction, its terminal filling what the page leaves; on a phone
%% no panel is offered, and a Paste opens the shell's page with the input
%% arriving there, which does not scroll sideways.
pages(#{page := Page, url := Url, cdp := Cdp}) ->
    fresh(Page, Url ++ "/shell/", {1440, 900}),
    until(Page, "document.querySelector('[data-limit]').textContent !== 'a while'"),
    ?assertEqual([<<"It ends after 5 minutes without a key. The panel says so a minute before"
                    " and offers Extend.">>,
                  <<"It runs in a container of its own, with no network. The container is"
                    " removed when the session ends.">>,
                  <<"At most 6 sessions run at once, and one address starts at most 10 in an"
                    " hour. Past either limit the shell says it is unavailable.">>],
                 eval(Page, "[...document.querySelectorAll('.shell-notes li')].slice(0, 3)"
                            ".map((item) => item.textContent)")),
    ?assertEqual([0, 0], eval(Page, overflow("document.scrollingElement"))),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    ?assertEqual([0, 0], eval(Page, overflow(".panel-screen"))),
    ?assertEqual([0, 0], eval(Page, overflow("document.scrollingElement"))),
    ?assert(eval(Page, "document.querySelector('.panel-toggle').hidden")),
    stop(Page, Session),
    Phone = page(Cdp, {390, 844}, true),
    fresh(Phone, Url ++ "/guide/1.html", {390, 844}),
    ?assertNot(eval(Phone, "getComputedStyle(document.querySelector('.panel-toggle')).display"
                           " !== 'none'")),
    click_tool(Phone, "pre.code[data-shell=\"paste\"]", "Paste into the shell"),
    arrived(Phone, "location.pathname === '/shell/' && document.readyState === 'complete'"),
    PhoneSession = connected(Phone, 0),
    ?assertMatch(<<"\e[200~fn double", _/binary>>, keys(Phone, PhoneSession, <<"\e[201~">>)),
    ?assertEqual(0, lists:nth(2, eval(Phone, overflow("document.scrollingElement")))),
    stop(Phone, PhoneSession).

%% docs/design/site.md *The look*: no page the site writes scrolls sideways
%% on a phone, at 390 by 844, each read on the repository's own site as
%% make site writes it, the 404 page and the library's pages among them: a
%% block of code scrolls within itself, and a long run of inline code breaks
%% where it would leave its line. A page that does is named with the pixels
%% it is wider by. Each page's script throws nothing as it loads, and a page
%% whose script throws is named with what it threw: an exception stops the
%% steps of the script after it.
phone(#{cdp := Cdp, repository := Url, pages := Pages}) ->
    Phone = page(Cdp, {390, 844}, true),
    Read = [{Path, phone_read(Phone, Cdp, Url ++ "/" ++ Path)}
            || Path <- lists:sort(filelib:wildcard("**/*.html", Pages))],
    ?assertEqual([], [{Path, Width} || {Path, {Width, _}} <- Read, Width > 0]),
    ?assertEqual([], [{Path, Thrown} || {Path, {_, Thrown}} <- Read, Thrown =/= []]).

%% The pixels a page is wider than the phone's, once loaded, and what its
%% script threw meanwhile, each exception's description, the exceptions the
%% run kept before it left out.
phone_read(Phone, Cdp, Url) ->
    Before = length(exceptions(Cdp)),
    open(Phone, Url, {390, 844}),
    Width = lists:nth(2, eval(Phone, overflow("document.scrollingElement"))),
    {Width, [thrown(Exception) || Exception <- lists:nthtail(Before, exceptions(Cdp))]}.

%% docs/design/site.md *The live shell*: no check above left an exception
%% the pages' script threw, each named with what it threw. The run keeps
%% every exception of its pages, and this check runs last.
none_thrown(#{cdp := Cdp}) ->
    ?assertEqual([], [thrown(Exception) || Exception <- exceptions(Cdp)]).

%% An exception as the page's console would say it, or a request that
%% failed as it is kept.
thrown(#{<<"exceptionDetails">> := #{<<"exception">> := #{<<"description">> := Text}}}) ->
    Text;
thrown(#{<<"exceptionDetails">> := #{<<"text">> := Text}}) ->
    Text;
thrown(Other) ->
    Other.

%% docs/design/site.md *A page kept under the panel*: back to an address
%% with an anchor, whose page must load whole, as one that cannot be
%% fetched, loads it whole and not only its scroll, which leaves the page
%% that was put in place under the address. A regression test, written
%% after the code.
whole_back(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/2.html", {1440, 900}),
    open(Page, Url ++ "/guide/1.html#1.1", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    until(Page, "location.pathname === '/guide/2.html' && document.title.startsWith('2.')"),
    eval(Page, "window.stayed = true; window.fetch = () => Promise.reject(new Error('down'))"),
    eval(Page, "history.back()"),
    arrived(Page, "window.stayed === undefined && document.readyState === 'complete'"
                  " && typeof panel === 'object'"),
    ?assertEqual([<<"/guide/1.html#1.1">>, true],
                 eval(Page, "[location.pathname + location.hash,"
                            " document.title.startsWith('1.')]")).

%% docs/design/site.md *A page kept under the panel*: a page fetched in
%% place that has not answered in 5 seconds is loaded whole. The fetch is
%% held here until its time ends.
slow_page(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "window.stayed = true; window.fetch = (url, options) => new Promise((resolve,"
               " reject) => options.signal.addEventListener('abort', () =>"
               " reject(options.signal.reason)))"),
    Asked = erlang:monotonic_time(millisecond),
    eval(Page, "document.querySelector('.page-nav [rel=\"next\"]').click()"),
    arrived(Page, "window.stayed === undefined && document.readyState === 'complete'"
                  " && document.title.startsWith('2.')"),
    ?assert(erlang:monotonic_time(millisecond) - Asked >= 5000),
    ?assertEqual(<<"/guide/2.html">>, eval(Page, "location.pathname")).

%% docs/design/site.md *The panel*: opening the panel, moving it below and
%% hiding it keep the reader's place, the element at the top of the page's
%% view still there, though the page moves between the window and its own
%% narrower column. Read on the repository's guide, whose chapter is long.
%% A regression test, written after the code: each change put the page at
%% its top.
place_kept(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/4.html", {1440, 900}),
    eval(Page, "scrollTo(0, 4000)"),
    eval(Page, "window.read = (" ++ at_view_top() ++ ")()"),
    Held = "(() => { const top = panel.layout === null ? 0 : document.querySelector('.page')"
           ".getBoundingClientRect().top; const box = read.getBoundingClientRect(); return"
           " box.top < top + 40 && box.bottom > top; })()",
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    ?assert(eval(Page, Held)),
    eval(Page, "document.querySelector('.page').scrollTop += 2000;"
               " window.read = (" ++ at_view_top() ++ ")()"),
    eval(Page, "document.querySelector('.panel-toggle button:not(.beside)').click()"),
    ?assert(eval(Page, Held)),
    eval(Page, "document.querySelector('.panel-bar [aria-label=\"Hide the shell\"]').click()"),
    ?assert(eval(Page, "document.querySelector('.shell-panel').hidden")),
    ?assert(eval(Page, Held)).

%% The page's function that finds the first element of the article's text
%% from the top of the page's view down, a little in from its left edge,
%% and not the article itself, which a gap between two paragraphs shows.
at_view_top() ->
    "() => { const top = panel.layout === null ? 0 : document.querySelector('.page')"
    ".getBoundingClientRect().top; const article = document.querySelector('.article');"
    " const left = article.getBoundingClientRect().left + 30; for (let y = top + 1;"
    " y < top + 200; y += 4) { const found = document.elementFromPoint(left, y); if (found"
    " !== article && article.contains(found)) { return found; } } return null; }".

%% docs/design/site.md *The panel*: a page read from its very top is at its
%% top still, its header in view, as the panel opens, moves and closes, in
%% either layout, and as a session that expires closes it. A regression
%% test, written after the code: closing put the header above the window.
top_kept(#{page := Page, url := Url, repository := Repository}) ->
    Header = "(() => { const box = document.querySelector('.site-header')"
             ".getBoundingClientRect(); return [box.top, document.scrollingElement.scrollTop,"
             " panel.layout === null ? 0 : document.querySelector('.page').scrollTop]; })()",
    Beside = "document.querySelector('.panel-toggle .beside').click()",
    Below = "document.querySelector('.panel-toggle button:not(.beside)').click()",
    Hide = "panel.hide.click()",
    lists:foreach(fun({Path, Clicks}) ->
                      fresh(Page, Repository ++ Path, {1440, 900}),
                      ?assertEqual([[0, 0, 0] || _ <- Clicks],
                                   [begin eval(Page, Click), eval(Page, Header) end
                                    || Click <- Clicks])
                  end,
                  [{Path, Clicks} || Path <- ["/", "/guide/4.html"],
                                     Clicks <- [[Beside, Hide], [Below, Hide],
                                                [Beside, Below, Hide]]]),
    lists:foreach(fun(Open) ->
                      fresh(Page, Url ++ "/guide/1.html", {1440, 400}),
                      eval(Page, Open),
                      Session = start(Page),
                      until(Page, rows() ++ ".includes('session 1')"),
                      told(Page, Session, "end('expired')"),
                      until(Page, state() ++ " === 'expired'"),
                      ?assert(eval(Page, "document.querySelector('.shell-panel').hidden")),
                      ?assertEqual([0, 0, 0], eval(Page, Header))
                  end, [Beside, Below]).

%% docs/design/site.md *The panel*: closing the panel gives the focus back
%% to the header's button that opened it, by the keyboard here, and leaves
%% the page where the reader is, though the button stands at the page's top.
%% A regression test, written after the code it holds.
focus_given_back(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/4.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').focus();"
               " document.activeElement.click()"),
    column_scrolled(Page, 4000),
    eval(Page, "window.read = (" ++ at_view_top() ++ ")(); panel.hide.focus();"
               " panel.hide.click()"),
    ?assert(eval(Page, "document.activeElement === panel.buttons.beside")),
    ?assert(eval(Page, "(() => { const box = read.getBoundingClientRect(); return scrollY > 0"
                       " && box.top < 40 && box.bottom > 0; })()")).

%% docs/design/site.md *The panel*: the layout kept is the one the visitor
%% pressed, and a Paste in a window too narrow for beside opens the panel
%% below and keeps beside, which the panel takes again once the window is
%% wide. A regression test, written after the code: the Paste kept below.
kept_layout(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    resized(Page, {950, 900}),
    click_tool(Page, "pre.code[data-shell=\"paste\"]", "Paste into the shell"),
    Session = connected(Page, 0),
    ?assert(eval(Page, "document.body.classList.contains('panel-below')")),
    ?assertEqual(<<"beside">>, eval(Page, "localStorage.getItem('ernest.panel')")),
    resized(Page, {1440, 900}),
    until(Page, "document.body.classList.contains('panel-beside')"),
    stop(Page, Session).

%% docs/design/site.md *The panel*: in a browser whose storage is refused
%% the layout pressed last holds as long as the page stands: a panel put
%% below is below still once the window has been narrowed and widened, and a
%% size set by the arrow keys is the one the handle says. A regression test,
%% written after the code: the panel went beside.
unkept_layout(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "Object.defineProperty(window, 'localStorage', { configurable: true,"
               " get() { throw new DOMException('refused', 'SecurityError'); } }); true"),
    eval(Page, "document.querySelector('.panel-toggle button:not(.beside)').click()"),
    [begin
         resized(Page, {Width, 900}),
         until(Page, "wide.matches === " ++ atom_to_list(Wide)),
         drawn(Page),
         ?assertEqual({Width, <<"below">>}, {Width, eval(Page, "panel.layout")})
     end || {Width, Wide} <- [{950, false}, {1440, true}]],
    eval(Page, "panel.handle.focus()"),
    key(Page, "ArrowUp", 38),
    ?assertEqual(<<"45">>, eval(Page, "panel.handle.getAttribute('aria-valuenow')")).

%% docs/design/site.md *The session's states*: a stop the client never
%% says the end of is let go after 5 seconds, as a lost session,
%% `disconnected`, and the end the client says later is dropped; a Restart
%% whose stop is never answered opens its new session then. The stub's end
%% is held here. A regression test, written after the code: the bar said
%% `running` and Restart opened nothing.
silent_stop(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    First = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    silenced(Page, First),
    Asked = erlang:monotonic_time(millisecond),
    eval(Page, "panel.stop.click()"),
    until(Page, state() ++ " === 'disconnected'"),
    ?assert(erlang:monotonic_time(millisecond) - Asked >= 5000),
    until(Page, rows() ++ ".endsWith('disconnected |')"),
    told(Page, First, "held('stopped')"),
    ?assertEqual(<<"disconnected">>, eval(Page, state())),
    ?assertNot(eval(Page, rows() ++ ".includes('stopped')")),
    Second = start(Page),
    until(Page, state() ++ " === 'running'"),
    silenced(Page, Second),
    eval(Page, "panel.start.click()"),
    asked(Page, Second, "stop"),
    Third = connected(Page, Second + 1),
    until(Page, state() ++ " === 'running'"),
    stop(Page, Third).

%% The stub's end of the session held, so that a stop is not answered until
%% the test calls the session's `held` with the end.
silenced(Page, Index) ->
    told(Page, Index, "held = " ++ stubbed(Index) ++ ".end; "
                      ++ stubbed(Index) ++ ".end = () => {}").

%% docs/design/site.md *The session's states*: a Stop pressed while a
%% Restart waits for the old session's end is the visitor's last word, and
%% no session follows that end. A regression test, written after the code: a
%% second session began.
stop_after_restart(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Session = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    silenced(Page, Session),
    eval(Page, "panel.start.click(); panel.stop.click()"),
    told(Page, Session, "held('stopped')"),
    ?assertEqual(<<"stopped">>, eval(Page, state())),
    until(Page, rows() ++ ".endsWith('stopped |')"),
    ?assertEqual(1, eval(Page, "stub.sessions.length")).

%% docs/design/site.md *A Paste*: a Paste made while a session stops, after
%% a Stop or a Restart, is not sent to that session: the bar says
%% connecting, and the session that follows its end is sent it, below the
%% ended screen after a Stop. A Stop after the Paste takes it back. A
%% regression test, written after the code: the session that stopped was
%% sent the Paste, which was lost, and the bar said running.
paste_while_stopping(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Paste = fun() ->
                click_tool(Page, "pre.code[data-shell=\"paste\"]", "Paste into the shell")
            end,
    First = start(Page),
    until(Page, rows() ++ ".includes('session 1')"),
    silenced(Page, First),
    eval(Page, "panel.stop.click()"),
    Paste(),
    ?assertEqual(<<"connecting">>, eval(Page, state())),
    told(Page, First, "prompt()"),
    drawn(Page),
    ?assertEqual(<<>>, eval(Page, stubbed(First) ++ ".keys")),
    told(Page, First, "held('stopped')"),
    Second = connected(Page, First + 1),
    ?assertMatch(<<"\e[200~fn double", _/binary>>, keys(Page, Second, <<"\e[201~">>)),
    ?assertEqual(<<"running">>, eval(Page, state())),
    until(Page, rows() ++ ".includes('stopped')"),
    silenced(Page, Second),
    eval(Page, "panel.start.click()"),
    Paste(),
    ?assertEqual(<<>>, eval(Page, stubbed(Second) ++ ".keys")),
    told(Page, Second, "held('stopped')"),
    Third = connected(Page, Second + 1),
    ?assertMatch(<<"\e[200~fn double", _/binary>>, keys(Page, Third, <<"\e[201~">>)),
    until(Page, "!" ++ rows() ++ ".includes('stopped')"),
    silenced(Page, Third),
    eval(Page, "panel.stop.click()"),
    Paste(),
    eval(Page, "panel.stop.click()"),
    Paste(),
    told(Page, Third, "held('stopped')"),
    Fourth = connected(Page, Third + 1),
    ?assertEqual(1, length(binary:matches(keys(Page, Fourth, <<"\e[201~">>), <<"\e[200~">>))),
    silenced(Page, Fourth),
    eval(Page, "panel.stop.click()"),
    Paste(),
    eval(Page, "panel.stop.click()"),
    told(Page, Fourth, "held('stopped')"),
    ?assertEqual([<<"stopped">>, 4, 0],
                 eval(Page, "[" ++ state() ++ ", stub.sessions.length, session.pastes.length]")).

%% docs/design/site.md *A Paste*: a session that ends before its first
%% output, turned away as `unavailable`, takes the Paste that waited for it
%% along, so that the next Try it sends the example once. A regression
%% test, written after the code: the next session was sent both, which the
%% shell refuses as a type declared twice.
dropped_pastes(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/", {1440, 900}),
    Code = eval(Page, "document.querySelector('.home-use pre.code').textContent"),
    eval(Page, "window.stubMode = { held: true }"),
    eval(Page, "document.querySelector('.opening .run button').click()"),
    First = connected(Page, 0),
    until(Page, state() ++ " === 'running'"),
    told(Page, First, "end('unavailable')"),
    until(Page, state() ++ " === 'unavailable'"),
    eval(Page, "window.stubMode = {}"),
    eval(Page, "document.querySelector('.opening .run button').click()"),
    Second = connected(Page, First + 1),
    ?assertEqual(bracketed(Code), keys(Page, Second, <<"\e[201~">>)),
    stop(Page, Second).

%% docs/design/site.md *A Paste*: a terminal that does not load takes the
%% Paste that waited for it along, so that the next one is sent once. The
%% failure is made in the page, as `unloaded` makes it. A regression test,
%% written after the code it holds.
unloaded_pastes(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/", {1440, 900}),
    Code = eval(Page, "document.querySelector('.home-use pre.code').textContent"),
    unloading(Page),
    eval(Page, "document.querySelector('.opening .run button').click()"),
    until(Page, state() ++ " === 'disconnected'"),
    eval(Page, "delete document.head.append"),
    eval(Page, "document.querySelector('.opening .run button').click()"),
    Session = connected(Page, 0),
    ?assertEqual(bracketed(Code), keys(Page, Session, <<"\e[201~">>)),
    stop(Page, Session).

%% docs/design/site.md *The panel*: the handle is dragged by the main
%% button, a touch or a pen, and a drag ends however its pointer is let
%% go: a press of the right button moves nothing, and after a touch the
%% browser canceled, the mouse passing over the handle moves nothing. A
%% regression test, written after the code: both moved the panel's edge.
dragged(#{page := Page, url := Url}) ->
    fresh(Page, Url ++ "/guide/1.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    Width = "Math.round(panel.element.getBoundingClientRect().width)",
    [X, Y] = eval(Page, "(() => { const box = panel.handle.getBoundingClientRect(); return"
                        " [Math.round(box.left + box.width / 2), Math.round(box.top +"
                        " box.height / 2)]; })()"),
    Before = eval(Page, Width),
    Mouse = fun(Type, AtX, Button, Buttons) ->
                call(Page, <<"Input.dispatchMouseEvent">>,
                     #{type => Type, x => AtX, y => Y, button => Button, buttons => Buttons,
                       clickCount => 1})
            end,
    Mouse(<<"mousePressed">>, X, <<"right">>, 2),
    Mouse(<<"mouseMoved">>, X - 150, <<"right">>, 2),
    Mouse(<<"mouseReleased">>, X - 150, <<"right">>, 0),
    drawn(Page),
    ?assertEqual(Before, eval(Page, Width)),
    call(Page, <<"Emulation.setTouchEmulationEnabled">>, #{enabled => true, maxTouchPoints => 1}),
    Touch = fun(Type, Points) ->
                call(Page, <<"Input.dispatchTouchEvent">>, #{type => Type, touchPoints => Points})
            end,
    Touch(<<"touchStart">>, [#{x => X, y => Y}]),
    Touch(<<"touchMove">>, [#{x => X - 100, y => Y}]),
    Touch(<<"touchCancel">>, []),
    call(Page, <<"Emulation.setTouchEmulationEnabled">>, #{enabled => false}),
    drawn(Page),
    Dragged = eval(Page, Width),
    ?assert(Dragged > Before),
    Over = eval(Page, "Math.round(panel.handle.getBoundingClientRect().left + 1)"),
    Mouse(<<"mouseMoved">>, Over, <<"none">>, 0),
    Mouse(<<"mouseMoved">>, Over + 5, <<"none">>, 0),
    drawn(Page),
    ?assertEqual(Dragged, eval(Page, Width)).

%% docs/design/site.md *The generation*: with the panel below, the sidebar
%% is no taller than the page's column above the panel, and keeps the
%% section being read in its view there. Read on the repository's report,
%% whose sidebar is long. A regression test, written after the code: the
%% sidebar was the window's height, and its marked link below the column.
sidebar_below(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/report/language.html", {1440, 900}),
    eval(Page, "document.querySelector('.panel-toggle button:not(.beside)').click()"),
    Inside = "(() => { const page = document.querySelector('.page').getBoundingClientRect();"
             " const at = document.querySelector('.contents [aria-current=\"location\"]');"
             " if (at === null) return false; const link = at.getBoundingClientRect(); return"
             " link.top >= page.top && link.bottom <= page.bottom; })()",
    ?assert(eval(Page, "document.querySelector('.contents details').getBoundingClientRect()"
                       ".bottom <= document.querySelector('.page').getBoundingClientRect()"
                       ".bottom")),
    lists:foreach(fun(Section) ->
                      eval(Page, "document.getElementById('" ++ Section ++ "').scrollIntoView()"),
                      until(Page, "document.querySelector('.contents [aria-current=\"location\"]')"
                                  "?.hash === '#" ++ Section ++ "'"),
                      ?assert({Section, eval(Page, Inside)} =:= {Section, true})
                  end, ["5.10", "7.4", "9.3"]).

%% docs/design/site.md *The look*: a page printed with the panel open is
%% printed as with the panel closed, its text alone on as many pages,
%% without the panel, the notice or a line's Paste, and the page's column is
%% as high as what it holds, which prints there and over nothing. Read on
%% the repository's guide, whose chapter is long. A regression test, written
%% after the code: the panel and blank pages were printed.
printed(#{page := Page, repository := Url}) ->
    fresh(Page, Url ++ "/guide/2.html", {1440, 900}),
    Closed = printed_pages(Page),
    eval(Page, "document.querySelector('.panel-toggle .beside').click()"),
    ?assertEqual(Closed, printed_pages(Page)),
    call(Page, <<"Emulation.setEmulatedMedia">>, #{media => <<"print">>}),
    Shown = eval(Page, "['.shell-panel', '.notice', '.line-paste']"
                       ".map((part) => document.querySelector(part).checkVisibility())"),
    Holds = eval(Page, "document.querySelector('.page').getBoundingClientRect().bottom >="
                       " document.querySelector('main').getBoundingClientRect().bottom"),
    call(Page, <<"Emulation.setEmulatedMedia">>, #{media => <<>>}),
    ?assertEqual([false, false, false], Shown),
    ?assert(Holds).

%% The pages the page prints on, each an object of the PDF Chrome makes of
%% it, `/Type /Page` on a line of its own.
printed_pages(Page) ->
    #{<<"data">> := Data} = call(Page, <<"Page.printToPDF">>, #{}),
    length(binary:matches(base64:decode(Data), <<"/Type /Page\n">>)).

%%
%% The world: the site with its stub client, httpd, and Chrome
%%

started() ->
    _ = file:del_dir_r(?SITE_BASE),
    Site = ern_site_tests:fixture_site(?SITE_BASE),
    {ok, _} = file:copy(?STUB, filename:join([Site, "shell", "client.js"])),
    Repository = ern_site_tests:repository_site(?SITE_BASE ++ "/repository"),
    ok = application:ensure_started(inets),
    {Httpd, Port} = served(Site),
    {Own, OwnPort} = served(Repository),
    {Chrome, Endpoint} = chrome_started(),
    Cdp = cdp_started(Endpoint),
    Page = page(Cdp, {1440, 900}, false),
    #{httpd => Httpd, own => Own, chrome => Chrome, cdp => Cdp, page => Page, site => Site,
      pages => Repository,
      url => "http://127.0.0.1:" ++ integer_to_list(Port),
      repository => "http://127.0.0.1:" ++ integer_to_list(OwnPort)}.

%% A site's pages served by an httpd of their own, and its port.
served(Pages) ->
    {ok, Httpd} = inets:start(httpd, [{port, 0}, {server_name, "browser"},
                                      {server_root, ?SITE_BASE},
                                      {document_root, Pages},
                                      {bind_address, {127, 0, 0, 1}},
                                      {directory_index, ["index.html"]},
                                      {modules, [mod_alias, mod_get, mod_head]},
                                      {mime_types, [{"html", "text/html"}, {"css", "text/css"},
                                                    {"js", "text/javascript"},
                                                    {"svg", "image/svg+xml"},
                                                    {"png", "image/png"}]}]),
    [{port, Port}] = httpd:info(Httpd, [port]),
    {Httpd, Port}.

stopped(#{httpd := Httpd, own := Own, chrome := Chrome, cdp := Cdp}) ->
    %% asked, not waited for: the browser may close before it answers
    Cdp ! {call, self(), <<"Browser.close">>, #{}, none},
    chrome_ended(Chrome),
    inets:stop(httpd, Httpd),
    inets:stop(httpd, Own).

%%
%% The stub client's sessions, as the page holds them
%%

%% The stub's session at its index, as the page's script names it.
stubbed(Index) ->
    "stub.sessions[" ++ integer_to_list(Index) ++ "]".

%% A session started at the panel's Start, and its index.
start(Page) ->
    Index = eval(Page, "window.stub?.sessions.length ?? 0"),
    eval(Page, "panel.start.click()"),
    connected(Page, Index).

%% The index, once the page has started a session there.
connected(Page, Index) ->
    until(Page, "window.stub?.sessions.length > " ++ integer_to_list(Index)),
    Index.

%% The keys the page gave the session since they were last read, once they
%% hold the bytes.
keys(Page, Index, Until) ->
    Session = stubbed(Index),
    Text = binary_to_list(iolist_to_binary(json:encode(Until))),
    until(Page, Session ++ ".keys.includes(" ++ Text ++ ")"),
    eval(Page, "(() => { const keys = " ++ Session ++ ".keys; " ++ Session ++ ".keys = '';"
               " return keys; })()").

%% Once the page has asked the session the ask: a resize, an extend or a
%% stop.
asked(Page, Index, Ask) ->
    until(Page, stubbed(Index) ++ ".asked.includes('" ++ Ask ++ "')").

%% What the server would tell the page, told through the stub's session.
told(Page, Index, Call) ->
    eval(Page, stubbed(Index) ++ "." ++ Call).

%% A session stopped by the panel's Stop, its stop asked and its end shown.
stop(Page, Index) ->
    eval(Page, "panel.stop.click()"),
    asked(Page, Index, "stop"),
    until(Page, state() ++ " === 'stopped'").

%%
%% The page's side
%%

%% A page loaded with nothing of the visitor's kept: the panel's layout,
%% its sizes and an input left waiting gone from the browser's storage.
fresh(Page, Url, Size) ->
    open(Page, Url, Size),
    eval(Page, "localStorage.clear()"),
    open(Page, Url, Size).

open(Page, Url, Size) ->
    resized(Page, Size),
    eval(Page, "window.leaving = true"),
    call(Page, <<"Page.navigate">>, #{url => list_to_binary(Url)}),
    until(Page, "!window.leaving && document.readyState === 'complete' && typeof panel ==="
                " 'object' && panel.element !== null").

%% The page given a size where it stands, as a window is resized.
resized(Page, {Width, Height}) ->
    call(Page, <<"Emulation.setDeviceMetricsOverride">>,
         #{width => Width, height => Height, deviceScaleFactor => 1,
           mobile => maps:get(mobile, Page)}).

%% The page drawn twice more, so that what a resize observer had to
%% measure by the next frame it has measured: a frame delivers its
%% observations after its animation frame's callbacks have run.
drawn(Page) ->
    eval(Page, "new Promise((resolve) => requestAnimationFrame(() =>"
               " requestAnimationFrame(() => resolve(true))))").

state() ->
    "document.querySelector('.panel-state').textContent".

%% The terminal's rows as text, each `|` ended, its empty rows left out.
rows() ->
    "([...document.querySelectorAll('.xterm-rows > div')].map((row) => row.textContent"
    ".replace(/\\u00a0/g, ' ').trimEnd()).filter((row) => row !== '').join(' | ') + ' |')".

overflow(Element) ->
    Found = case Element of
                "document." ++ _ -> Element;
                _ -> "document.querySelector('" ++ Element ++ "')"
            end,
    "(() => { const box = " ++ Found ++ "; return [box.scrollHeight - box.clientHeight,"
    " box.scrollWidth - box.clientWidth]; })()".

click_tool(Page, Block, Label) ->
    eval(Page, "document.querySelector('" ++ escaped(Block) ++ "').closest('.block')"
               ".querySelector('[aria-label=\"" ++ Label ++ "\"]').click()").

escaped(Text) ->
    lists:flatten(string:replace(Text, "'", "\\'", all)).

%% The value of an expression in the page, a promise's once it settles.
eval(Page, Expression) ->
    Reply = call(Page, <<"Runtime.evaluate">>,
                 #{expression => list_to_binary(Expression), awaitPromise => true,
                   returnByValue => true}),
    case Reply of
        #{<<"exceptionDetails">> := Details} -> error({page_exception, Expression, Details});
        #{<<"result">> := Result} -> maps:get(<<"value">>, Result, undefined)
    end.

%% A wait in the page itself: the condition read at each frame the
%% browser draws until it holds, within the time for one wait. A page that
%% then still answers was not busy, and the failure says where it stands
%% and what the condition says now: true means the wait stopped looking.
until(Page, Condition) ->
    try
        true = eval(Page, "new Promise((resolve) => { const test = () => { let holds = false;"
                          " try { holds = Boolean(" ++ Condition ++ "); } catch { } if (holds)"
                          " { resolve(true); } else { requestAnimationFrame(test); } }; test(); })")
    catch
        error:{devtools_did_not_answer, _} ->
            error({never_held, Condition,
                   eval(Page, "[location.href, document.title, document.readyState,"
                              " document.visibilityState, (() => { try { return Boolean("
                              ++ Condition ++ "); } catch { return 'throws'; } })()]")})
    end.

%% A wait for a page a navigation brings: one begun in the page that is
%% leaving is refused by DevTools when the next one arrives, and is begun
%% again there.
arrived(Page, Condition) ->
    try
        until(Page, Condition)
    catch
        error:{devtools, <<"Runtime.evaluate">>, _} -> until(Page, Condition)
    end.

key(Page, Key, Code) ->
    Common = #{key => list_to_binary(Key), code => list_to_binary(Key),
               windowsVirtualKeyCode => Code, nativeVirtualKeyCode => Code},
    call(Page, <<"Input.dispatchKeyEvent">>, Common#{type => <<"keyDown">>}),
    call(Page, <<"Input.dispatchKeyEvent">>, Common#{type => <<"keyUp">>}).

tap(Page, X, Y) ->
    call(Page, <<"Input.dispatchTouchEvent">>,
         #{type => <<"touchStart">>, touchPoints => [#{x => X, y => Y}]}),
    call(Page, <<"Input.dispatchTouchEvent">>, #{type => <<"touchEnd">>, touchPoints => []}).

click(Page, X, Y) ->
    [call(Page, <<"Input.dispatchMouseEvent">>,
          #{type => Type, x => X, y => Y, button => <<"left">>, clickCount => 1})
     || Type <- [<<"mouseMoved">>, <<"mousePressed">>, <<"mouseReleased">>]].

%%
%% Chrome over its DevTools protocol
%%

%% Chrome, headless, its profile a directory of the run's own, its
%% DevTools on a port it chooses and says on its standard error. Google's
%% Chrome starts a component extension of its own some seconds in, and the
%% page that has just committed then loses its requests, its script among
%% them, so that none is started: version 157 needs both flags for that.
chrome_started() ->
    Profile = ern_helpers:tmp("ern_chrome_"),
    Port = open_port({spawn_executable, chrome()},
                     [{args, ["--headless=new", "--no-first-run", "--no-default-browser-check",
                              "--disable-gpu", "--remote-debugging-port=0",
                              "--disable-component-extensions-with-background-pages",
                              "--disable-extensions",
                              "--user-data-dir=" ++ Profile, "about:blank"]},
                      stderr_to_stdout, binary, exit_status]),
    {Port, endpoint(Port, <<>>)}.

endpoint(Port, Acc) ->
    receive
        {Port, {data, Bytes}} ->
            Got = <<Acc/binary, Bytes/binary>>,
            case re:run(Got, "DevTools listening on ws://([^/]+)(/[^\\s]+)",
                        [{capture, all_but_first, list}]) of
                {match, [Address, Path]} -> {Address, Path};
                nomatch -> endpoint(Port, Got)
            end;
        {Port, {exit_status, Status}} ->
            error({chrome_ended, Status, Acc})
    after ern_harness:wait_ms() ->
        error({chrome_said_no_endpoint, Acc})
    end.

%% Chrome's end, waited for: Browser.close asked it, and it is killed by
%% its process number where it has not ended within a wait.
chrome_ended(Port) ->
    {os_pid, Pid} = erlang:port_info(Port, os_pid),
    receive
        {Port, {exit_status, _}} -> ok
    after ern_harness:wait_ms() ->
        os:cmd("kill " ++ integer_to_list(Pid))
    end.

%% The DevTools client, a process of its own that holds the socket: a call
%% is answered at its id, and the page's exceptions are kept.
cdp_started({Address, Path}) ->
    [Host, PortText] = string:split(Address, ":"),
    Caller = self(),
    Cdp = spawn_link(fun() ->
                         {ok, Socket} = gen_tcp:connect(Host, list_to_integer(PortText),
                                                        [binary, {active, false}]),
                         Key = base64:encode(crypto:strong_rand_bytes(16)),
                         ok = gen_tcp:send(Socket, ["GET ", Path, " HTTP/1.1\r\nHost: ", Address,
                                                    "\r\nUpgrade: websocket\r\nConnection:"
                                                    " Upgrade\r\nSec-WebSocket-Key: ", Key,
                                                    "\r\nSec-WebSocket-Version: 13\r\n\r\n"]),
                         {_, Rest} = head(Socket, <<>>),
                         Caller ! {cdp_ready, self()},
                         ok = inet:setopts(Socket, [{active, once}]),
                         cdp(Socket, Rest, 1, #{}, [], #{})
                     end),
    receive {cdp_ready, Cdp} -> Cdp
    after ern_harness:wait_ms() -> error(no_devtools)
    end.

%% The head of the upgrade's response and what came after it.
head(Socket, Acc) ->
    case binary:split(Acc, <<"\r\n\r\n">>) of
        [Head, Rest] ->
            {Head, Rest};
        [_] ->
            {ok, Bytes} = gen_tcp:recv(Socket, 0),
            head(Socket, <<Acc/binary, Bytes/binary>>)
    end.

%% The page's exceptions are kept, and each request of the page's that
%% failed and was not canceled by a navigation, by its address, which the
%% requests sent name.
cdp(Socket, Buffer, Next, Waiting, Exceptions, Requests) ->
    case frame(Buffer) of
        {ok, 1, Payload, Rest} ->
            case json:decode(Payload) of
                #{<<"id">> := Id} = Reply ->
                    {From, Left} = maps:take(Id, Waiting),
                    From ! {cdp_reply, Id, Reply},
                    cdp(Socket, Rest, Next, Left, Exceptions, Requests);
                #{<<"method">> := <<"Runtime.exceptionThrown">>, <<"params">> := Params} ->
                    cdp(Socket, Rest, Next, Waiting, [Params | Exceptions], Requests);
                #{<<"method">> := <<"Network.requestWillBeSent">>,
                  <<"params">> := #{<<"requestId">> := Id,
                                    <<"request">> := #{<<"url">> := Url}}} ->
                    cdp(Socket, Rest, Next, Waiting, Exceptions, Requests#{Id => Url});
                #{<<"method">> := <<"Network.loadingFailed">>,
                  <<"params">> := #{<<"requestId">> := Id, <<"errorText">> := Why} = Params} ->
                    Failed = case maps:get(<<"canceled">>, Params, false) of
                                 true -> [];
                                 false -> [{failed, maps:get(Id, Requests, Id), Why}]
                             end,
                    cdp(Socket, Rest, Next, Waiting, Failed ++ Exceptions, Requests);
                _ ->
                    cdp(Socket, Rest, Next, Waiting, Exceptions, Requests)
            end;
        {ok, _, _, Rest} ->
            cdp(Socket, Rest, Next, Waiting, Exceptions, Requests);
        more ->
            receive
                {tcp, Socket, Bytes} ->
                    ok = inet:setopts(Socket, [{active, once}]),
                    cdp(Socket, <<Buffer/binary, Bytes/binary>>, Next, Waiting, Exceptions,
                        Requests);
                {tcp_closed, Socket} ->
                    ok;
                {call, From, Method, Params, Session} ->
                    Message = #{id => Next, method => Method, params => Params},
                    Sent = case Session of
                               none -> Message;
                               _ -> Message#{sessionId => Session}
                           end,
                    ok = gen_tcp:send(Socket, masked(json:encode(Sent))),
                    From ! {cdp_id, self(), Next},
                    cdp(Socket, Buffer, Next + 1, Waiting#{Next => From}, Exceptions, Requests);
                {exceptions, From} ->
                    From ! {exceptions, lists:reverse(Exceptions)},
                    cdp(Socket, Buffer, Next, Waiting, Exceptions, Requests)
            end
    end.

%% A call of the protocol's, on the browser or on a page's session: its
%% result, or the failure it answered.
call(#{cdp := Cdp, session := Session}, Method, Params) ->
    call(Cdp, Method, Params, Session).

call(Cdp, Method, Params, Session) ->
    Cdp ! {call, self(), Method, Params, Session},
    Id = receive {cdp_id, Cdp, Given} -> Given end,
    receive
        {cdp_reply, Id, #{<<"result">> := Result}} -> Result;
        {cdp_reply, Id, #{<<"error">> := Error}} -> error({devtools, Method, Error})
    after ern_harness:wait_ms() ->
        error({devtools_did_not_answer, Method})
    end.

exceptions(Cdp) ->
    Cdp ! {exceptions, self()},
    receive {exceptions, Found} -> Found end.

%% A page of the browser's, its session attached, at a size, a phone's
%% with touch. It keeps no response between loads, as the server's client
%% is served under no-store (ernest-httpd's design, *The client*), so that
%% a page loaded whole imports the client the server serves now.
page(Cdp, {Width, Height}, Mobile) ->
    #{<<"targetId">> := Target} = call(Cdp, <<"Target.createTarget">>,
                                       #{url => <<"about:blank">>}, none),
    #{<<"sessionId">> := Session} = call(Cdp, <<"Target.attachToTarget">>,
                                         #{targetId => Target, flatten => true}, none),
    Page = #{cdp => Cdp, session => Session, mobile => Mobile},
    call(Page, <<"Runtime.enable">>, #{}),
    call(Page, <<"Page.enable">>, #{}),
    call(Page, <<"Network.enable">>, #{}),
    call(Page, <<"Network.setCacheDisabled">>, #{cacheDisabled => true}),
    call(Page, <<"Emulation.setDeviceMetricsOverride">>,
         #{width => Width, height => Height, deviceScaleFactor => 1, mobile => Mobile}),
    Mobile andalso call(Page, <<"Emulation.setTouchEmulationEnabled">>,
                        #{enabled => true, maxTouchPoints => 5}),
    Page.

%%
%% The DevTools protocol's WebSocket frames, RFC 6455
%%

%% One frame of Chrome's read, unmasked as a server sends it: its opcode
%% and payload, and the bytes after it. A message of several frames is not
%% read whole, since the DevTools' messages here come in one each.
frame(<<_:4, Opcode:4, 0:1, Length:7, Rest/binary>>) ->
    case length_of(Length, Rest) of
        {ok, Size, After} ->
            case After of
                <<Payload:Size/binary, Left/binary>> -> {ok, Opcode, Payload, Left};
                _ -> more
            end;
        more ->
            more
    end;
frame(_) ->
    more.

length_of(126, <<Size:16, After/binary>>) -> {ok, Size, After};
length_of(127, <<Size:64, After/binary>>) -> {ok, Size, After};
length_of(Length, After) when Length < 126 -> {ok, Length, After};
length_of(_, _) -> more.

%% A text frame of a client's, masked.
masked(Iodata) ->
    Payload = iolist_to_binary(Iodata),
    <<A, B, C, D>> = Mask = crypto:strong_rand_bytes(4),
    Keys = {A, B, C, D},
    Hidden = << <<(Byte bxor element(1 + (Index rem 4), Keys))>>
                || {Index, Byte} <- lists:enumerate(0, binary_to_list(Payload)) >>,
    <<1:1, 0:3, 1:4, 1:1, (size_bits(byte_size(Payload)))/bitstring, Mask/binary, Hidden/binary>>.

size_bits(Size) when Size < 126 -> <<Size:7>>;
size_bits(Size) when Size < 65536 -> <<126:7, Size:16>>;
size_bits(Size) -> <<127:7, Size:64>>.
