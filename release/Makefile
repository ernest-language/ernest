# Ernest @VERSION@, compiled. make compiles the two parts in C for this
# machine, the helper Os.run runs a program through and the library Fs
# opens a file through; make install
# installs Ernest under PREFIX, /usr/local by default, each path after
# DESTDIR, which a packager passes; make uninstall removes it. The
# installation is described by README.md, which it installs as
# share/doc/ernest/README.md, and made by install.sh, as the checkout's is.

PREFIX = /usr/local
DESTDIR =
HELPER = lib/ernest/build/runtime/priv/ern_exec
FS_OPEN = lib/ernest/build/runtime/priv/ern_fs_open.so
# The host prints a warning before all else where it finds no libsctp, so its
# last line is the one that says where the headers are.
HOST_HEADERS = $(shell command -v erl > /dev/null && erl -noshell \
	-eval 'io:put_chars([code:root_dir(), "/usr/include"]), halt().' | sed -n '$$p')
LOADED = $(if $(filter Darwin,$(shell uname)),-bundle -undefined dynamic_lookup,-shared)

all: $(HELPER) $(FS_OPEN)

# The C compiler is make's, `cc`, or the one CC names in the environment.
# The archive leaves out -Werror, which the checkout's build gives: a
# warning a compiler of the installing machine gives is no reason to refuse
# the installation.
$(HELPER): ern_exec.c
	@mkdir -p $(dir $(HELPER))
	$(CC) -std=c99 -pedantic -O2 -D_FORTIFY_SOURCE=2 -Wall -Wextra -Wshadow -o $(HELPER) ern_exec.c

# The host loads the library, so it is built against the headers of the
# Erlang/OTP on the PATH.
$(FS_OPEN): ern_fs_open.c
	@mkdir -p $(dir $(FS_OPEN))
	@command -v erl > /dev/null || { echo "make: erl, of Erlang/OTP 29, is not on the path"; \
	  exit 1; }
	@test -f "$(HOST_HEADERS)/erl_nif.h" || { echo "make: this Erlang/OTP has no erl_nif.h," \
	  "which Debian and Ubuntu keep in the package erlang-dev"; exit 1; }
	$(CC) -std=c99 -pedantic -O2 -D_FORTIFY_SOURCE=2 -Wall -Wextra -Wshadow -fPIC \
	  $(LOADED) -isystem "$(HOST_HEADERS)" -o $(FS_OPEN) ern_fs_open.c

install: all
	@sh install.sh install . "$(DESTDIR)" "$(PREFIX)"

uninstall:
	@sh install.sh uninstall "$(DESTDIR)" "$(PREFIX)"

.PHONY: all install uninstall
