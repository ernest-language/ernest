;;; reindent.el --- Reindent Ernest sources and report what moved  -*- lexical-binding: t; -*-

;; The repository's own sources are indented as the style guide says, so
;; reindenting one with the mode must leave it unchanged
;; (docs/design/emacs_mode.md, the table of tests), and so must the
;; cases below, laid out by `ern format', which no source holds.  Run
;; from `editors/emacs/':
;;
;;     emacs -Q -batch -l test/reindent.el ../../src/stdlib/*.ern
;;
;; With SHOW set in the environment, every line that moved is printed as
;; `file:line: old -> new'.

;;; Code:

(require 'cl-lib)
(add-to-list 'load-path (expand-file-name "."))
(require 'ernest-mode)

(defvar ernest-reindent-show (getenv "SHOW")
  "Print every line that moved, not only the count.")

(defconst ernest-reindent-cases
  ;; a head's `=' after the head's line comment, in the column the head
  ;; began in (report §11.6)
  '(("comment-heads.ern" . "type U // why
= A | B

type alias V // a
= Int

fn f() : Int // c
=
    1

fn long(theFirstOfTheTwoNumbersToBeAddedTogether : Int,
        theSecondOfTheTwoNumbersToBeAddedTogether : Int) : Int // l
=
    theFirstOfTheTwoNumbersToBeAddedTogether + theSecondOfTheTwoNumbersToBeAddedTogether

fn short(alpha : Int, beta : Int) : Int // s
=
    alpha + beta

let x // d
= 1

foreign fn self() : Int // e
=
    \"erlang:self/0\"

export fn main() : Unit = {
    fn g() : Int // f
    =
        2;
    let y : Int // g
    = 3;
    let h =
        fn(n : Int) : Int // h
        = n + 1;
    Io.println(Int.toString(f() + g() + y + h(x) + long(1, 2)))
}
")
    ;; a block comment that code follows on its line ends no line, and
    ;; the `use's stand in column zero (report §11.6)
    ("block-comments.ern" . "//! A module.

use Net.Http
use Lib.Box

/// The sum.
fn f() : Int = {
    let y = /* a */ 1;
    let z = 2 /* b */ + /* c */ 3;
    y + z + Http.size(Box.open())
}
")
    ;; a block comment that only a line comment follows ends the code
    ;; before it, so the line ends in its operator (report §11.6); written
    ;; with the fix, the line after it moved to the block's column without
    ("trailing-comments.ern" . "fn f(x : Int) : Int = {
    let y =
        x
            + /* a */ // b
            2;
    y
}
")
    ;; a block comment that opens a line stays beside what follows it; a
    ;; closing bracket after a comment stands at its construct's line, and
    ;; a comment in an empty bracket a step in; a block comment after a
    ;; brace ends its line, and a block whose brace a comment puts on the
    ;; next line stands a step in (report §11.6)
    ("comments-and-brackets.ern" . "fn f(x) =
    g(x,
      /* force */ true,
      /* deep */ false)

let primes =
    [2,
     3
     // 5,
    ]

let empty : List(Int) =
    [
        // 2,
    ]

fn e() : Int =
    f( // a
        x,
        y
        // c
    )

fn m(xs) =
    List.each(xs, fn(x) = { /* c */
        h(x);
        g(x)
    })

fn h(x) =
    if x then // why
        {
            1
        }
    else
        2

fn k() = // c
    {
        1;
        2
    }

fn n(x) =
    match x {
        A -> // c
            {
                1;
                2
            }
      | _ ->
            3
    }
")
    ;; a line of block comments alone is no code, as a line of `//' is
    ;; none: it goes where the code after it goes, and the line after it
    ;; steps in from the code before it (report §11.6).  A regression
    ;; case: the line after each but the `match''s last moved out
    ("comments-alone.ern" . "type T =
    /* why */
    A(Int)

let x =
    /* why */ /* and how */
    1

fn f(x) =
    /* why */
    // more
    1

fn g(x) = {
    let y =
        /* why,
         * at length */
        1;
    /* then */
    if x then
        /* why */
        1
    else
        /* no */
        2
}

fn h(x) =
    match x {
        A ->
            /* why */
            1
      | B ->
            g(x,
              /* force */
              y)
    }

fn k(x) =
    x
        /* why */
        + 1

fn m(x) /* why */
= /* and how */
    /* two
     * lines */ x
"))
  "Texts as `ern format' lays them out, each its name and its text.")

(let ((total 0) (moved 0) (files 0) (dirty 0))
  (dolist (source (append (mapcar #'list command-line-args-left) ernest-reindent-cases))
    (with-temp-buffer
      (if (cdr source)
          (insert (cdr source))
        (insert-file-contents (car source)))
      (ernest-mode)
      (let* ((before (split-string (buffer-string) "\n"))
             (was moved))
        (let ((inhibit-message t)) (indent-region (point-min) (point-max)))
        (let ((after (split-string (buffer-string) "\n"))
              (line 0))
          (setq total (+ total (length before)) files (1+ files))
          (cl-loop for b in before for a in after
                   do (setq line (1+ line))
                   unless (string= a b)
                   do (setq moved (1+ moved))
                   and when ernest-reindent-show
                   do (message "%s:%d: %d -> %d |%s"
                               (file-name-nondirectory (car source)) line
                               (- (length b) (length (string-trim-left b)))
                               (- (length a) (length (string-trim-left a)))
                               (string-trim-left a))))
        (unless (= was moved) (setq dirty (1+ dirty))))))
  (message "%d of %d lines moved, %d of %d files touched" moved total dirty files)
  (kill-emacs (if (zerop moved) 0 1)))

;;; reindent.el ends here
