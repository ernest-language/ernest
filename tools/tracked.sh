#!/bin/sh
# The rule for what git tracks (docs/design/install.md, *What git tracks*),
# held over the checkout's index or, given a revision, over what that
# revision holds: each entry is a regular file, and its path holds only
# ASCII letters, digits and `_ . / @ + -` and begins with no `-`. Each
# fault is a line on standard error, and the exit status is then 1. Where
# no entry was read, that is a fault too.
#
# tools/install.sh, tools/version.sh and the Makefile run it before they
# read the files git tracks, since they copy or rewrite each, which follows
# a link, and name them unquoted in a command of the shell.
#
# git gives each entry whole with -z, its mode first and its path after a
# tab, and awk reads an entry a line, a line feed in a path written as a
# byte that no path may hold either. A path is printed with each byte that
# is no printable ASCII character as `?`. git reads the checkout as
# whoever runs this, root among them, whose checkout it need not be, which
# git refuses unless told the checkout is safe.

set -euf
# a cd goes where it names, whatever CDPATH the environment holds
unset CDPATH

repo=$(cd "$(dirname "$0")/.." && pwd -P)
if [ $# -eq 0 ]; then
    holder="git tracks"
else
    holder="$1 holds"
fi

# The entries, each ended by a NUL.
entries() {
    if [ $# -eq 0 ]; then
        git -C "$repo" -c safe.directory="$repo" ls-files -s -z
    else
        git -C "$repo" -c safe.directory="$repo" ls-tree -r -z "$1"
    fi
}

# Where git fails, an empty entry follows what it wrote, and is refused.
# The pipe's status is awk's alone, so a git that lists nothing and a tr
# that fails show as no entry read. The pattern of the path's characters
# is a string, since between slashes its `/` needs a backslash, which
# busybox's awk reads as one of the set.
{ entries "$@" || printf '\000\000'; } | LC_ALL=C tr '\n\000' '\001\n' |
    HOLDER=$holder REPO=$repo LC_ALL=C awk '
        function refused(what) {
            print "tracked.sh: " what
            faults = 1
        }
        !index($0, "\t") { unread = 1; next }
        {
            mode = $1
            path = substr($0, index($0, "\t") + 1)
            shown = path
            gsub(/[^ -~]/, "?", shown)
            shown = ENVIRON["HOLDER"] " \047" shown "\047"
        }
        mode != "100644" && mode != "100755" {
            kind = mode == "120000" ? "a symbolic link" : \
                   mode == "160000" ? "a submodule" : "an entry of mode " mode
            refused(shown ", " kind "; each entry must be a regular file")
        }
        path ~ "[^A-Za-z0-9_./@+-]" {
            refused(shown "; a path may hold only ASCII letters, digits and _ . / @ + -")
        }
        path ~ /^-/ { refused(shown "; a path may not begin with -") }
        END {
            if (unread || NR == 0) refused("git cannot list the files of " ENVIRON["REPO"])
            exit faults
        }' >&2
