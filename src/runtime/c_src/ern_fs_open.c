/*
 * ern_fs_open: a file opened by its path for Fs, so that the open waits for
 * no other process (report Appendix E.17). The host's own open waits on a
 * named pipe until another process opens its other end, and on a file
 * another holds a lease on until the lease is given up, and it holds one of
 * the host's few threads for file work while it waits. It is a library the
 * host loads for the module ern_fs_open, in C99 over POSIX.1-2008 and the
 * host's erl_nif and erl_driver.
 */
#define _XOPEN_SOURCE 700
/* a file past 2 GB opened on a host of 32 bits too, as the host opens it */
#define _FILE_OFFSET_BITS 64
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include <erl_nif.h>
#include <erl_driver.h>

/* What a function of Fs opens a file for: the flags of the open, and what
   it works on beside a regular file, and whether it empties the file. */
struct purpose {
    const char *name;
    int flags;
    int takes_missing, takes_directory, takes_device, empties;
};

/* A write is given no O_TRUNC, since the file it opens is known to be one
   it works on only after the open. */
static const struct purpose purposes[] = {
    {"read", O_RDONLY, 0, 0, 0, 0},
    {"sync", O_RDONLY, 0, 1, 0, 0},
    {"write", O_WRONLY | O_CREAT, 1, 0, 0, 1},
    {"copy", O_WRONLY | O_CREAT, 1, 0, 0, 0},
    {"append", O_WRONLY | O_CREAT | O_APPEND, 1, 0, 1, 0}
};

static const struct purpose *purpose_named(ErlNifEnv *env, ERL_NIF_TERM name)
{
    size_t index;
    for (index = 0; index < sizeof purposes / sizeof purposes[0]; index++)
        if (enif_is_identical(name, enif_make_atom(env, purposes[index].name)))
            return &purposes[index];
    return NULL;
}

static int is_device(mode_t mode)
{
    return S_ISCHR(mode) || S_ISBLK(mode);
}

static int is_worked_on(const struct purpose *purpose, mode_t mode)
{
    return S_ISREG(mode) || (S_ISDIR(mode) && purpose->takes_directory)
        || (is_device(mode) && purpose->takes_device);
}

/* {error, Reason}, the reason named as the host names an error's. */
static ERL_NIF_TERM refused(ErlNifEnv *env, const char *reason)
{
    return enif_make_tuple2(env, enif_make_atom(env, "error"), enif_make_atom(env, reason));
}

/* An entry the purpose does not work on: a directory by the host's name for
   it, since Code says of one that it is no compiled module (E.28). */
static ERL_NIF_TERM not_worked_on(ErlNifEnv *env, mode_t mode)
{
    return refused(env, S_ISDIR(mode) ? "eisdir" : "not_regular");
}

/* descriptor(Path, Purpose, Mode): {ok, Descriptor} of the file at the
   path, its bytes ended by a NUL, made with the bits the mask leaves of
   Mode where the purpose takes a path that names nothing; or {error,
   Reason}: eisdir for a directory and not_regular for anything else the
   purpose does not work on, and badarg, as the host says it, for a path
   that holds a NUL. A write's file is emptied here, once it is known to be
   one, since the host's own cut seeks first and some files take no seek.

   The path is looked at before the open, so that no named pipe and no
   device is opened that stands there then, since an open alone acts on
   some devices; and the file opened is looked at after it, since another
   process may have changed the path between the two. For the same reason a
   terminal opened is never made the host's controlling terminal, whose
   hangup would end the host. An open to write alone is refused with ENXIO
   of a named pipe no process reads, and any open of a socket, with
   EOPNOTSUPP on macOS; a device's driver says ENXIO of its own.

   The descriptor stays one that does not block, so that a write to a
   terminal no one reads, and a read of a file of the kernel's that has
   nothing to give yet, answers EAGAIN and does not wait. A file on a disk
   takes no notice of it. */
static ERL_NIF_TERM descriptor(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[])
{
    const struct purpose *purpose = purpose_named(env, argv[1]);
    ErlNifBinary bytes;
    unsigned mode;
    struct stat status;
    const char *path;
    int fd, error, device = 0;

    (void)argc;
    if (purpose == NULL || !enif_get_uint(env, argv[2], &mode)
        || !enif_inspect_binary(env, argv[0], &bytes) || bytes.size == 0
        || bytes.data[bytes.size - 1] != 0)
        return enif_make_badarg(env);
    if (memchr(bytes.data, 0, bytes.size - 1) != NULL)
        return refused(env, "badarg");
    path = (const char *)bytes.data;
    if (stat(path, &status) < 0) {
        if (errno != ENOENT || !purpose->takes_missing)
            return refused(env, erl_errno_id(errno));
    } else if (!is_worked_on(purpose, status.st_mode)) {
        return not_worked_on(env, status.st_mode);
    } else {
        device = is_device(status.st_mode);
    }
    do
        fd = open(path, purpose->flags | O_NONBLOCK | O_NOCTTY | O_CLOEXEC, (mode_t)mode);
    while (fd < 0 && errno == EINTR);
    if (fd < 0) {
        error = errno;
        if ((error == ENXIO || error == EOPNOTSUPP) && !device)
            return refused(env, "not_regular");
        return refused(env, erl_errno_id(error));
    }
    if (fstat(fd, &status) < 0) {
        error = errno;
        close(fd);
        return refused(env, erl_errno_id(error));
    }
    if (!is_worked_on(purpose, status.st_mode)) {
        close(fd);
        return not_worked_on(env, status.st_mode);
    }
    if (purpose->empties && ftruncate(fd, 0) < 0) {
        error = errno;
        close(fd);
        return refused(env, erl_errno_id(error));
    }
    return enif_make_tuple2(env, enif_make_atom(env, "ok"), enif_make_int(env, fd));
}

static ErlNifFunc functions[] = {
    {"descriptor", 3, descriptor, ERL_NIF_DIRTY_JOB_IO_BOUND}
};

ERL_NIF_INIT(ern_fs_open, functions, NULL, NULL, NULL, NULL)
