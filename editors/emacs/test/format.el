;;; format.el --- Laying out a buffer with `ern format', and on save  -*- lexical-binding: t; -*-

;; `ernest-format-buffer' and `ernest-format-on-save-mode' run the
;; toolchain's `ern format' (report §11.6), so the toolchain is
;; built first.  Run from `editors/emacs/':
;;
;;     emacs -Q -batch -l test/format.el

;;; Code:

(add-to-list 'load-path (expand-file-name "."))
(require 'ernest-mode)
(load (expand-file-name "test/check.el") nil t)

(setq ernest-format-command (expand-file-name "../../bin/ern"))

(defun ernest-format-diagnostic ()
  "The first line of the buffer that shows the formatter's diagnostic, or nil."
  (let ((errors (get-buffer ernest--format-errors-buffer)))
    (and errors
         (with-current-buffer errors
           (goto-char (point-min))
           (buffer-substring-no-properties (point) (line-end-position))))))

;; a loose buffer is laid out, and point stays on its token
(with-temp-buffer
  (ernest-mode)
  (insert "fn f(x) = x+1\n")
  (search-backward "1")
  (ernest-format-buffer)
  (ernest-test-want "a loose buffer, laid out" (buffer-string) "fn f(x) =\n    x + 1\n")
  (ernest-test-want "point, after laying out" (looking-at-p "1\n") t))

;; report §2.5, §11.6: the space of a character literal stays, at a line's
;; end and before another space
(with-temp-buffer
  (ernest-mode)
  (insert "fn f(x) = {\n  let y=if x == $    then 1 else 2;\n    g(  $ ,y );\n  $ \n}\n")
  (search-backward "then")
  (ernest-format-buffer)
  (ernest-test-want "a space's character literal, laid out" (buffer-string)
                    (concat "fn f(x) = {\n    let y = if x == $  then 1 else 2;\n"
                            "    g($ , y);\n    $ \n}\n"))
  (ernest-test-want "point, after a space's literal" (looking-at-p "then") t))

;; report §11.6: a field given by its own name is written as a pun, and
;; point stays on its token
(with-temp-buffer
  (ernest-mode)
  (insert "type S = S(seen : Int)\n\nfn f(seen : Int) : S =\n    S(seen\n  = seen)\n")
  (search-backward "seen)")
  (ernest-format-buffer)
  (ernest-test-want "a field given by its own name, laid out" (buffer-string)
                    "type S = S(seen : Int)\n\nfn f(seen : Int) : S =\n    S(=seen)\n")
  (ernest-test-want "point, after a pun" (looking-at-p "seen)\n") t))

;; report §11.6, §2.2: the lines of a doc example are broken and joined as
;; code is, each with the block's opener, `///' or `//!', a pun broken over
;; two among them, and point stays on its token
(with-temp-buffer
  (ernest-mode)
  (insert "//! ```ernest\n//! f( 1,\n//!  2 )\n//! ```\n\n"
          "/// Text.\n///\n/// ```ernest\n/// let s = S(seen =\n///     seen);\n"
          "/// match f(s) { Some(x) -> x | None -> 0 }\n/// ```\nfn f(x) = x\n")
  (search-backward "None")
  (ernest-format-buffer)
  (ernest-test-want "doc examples whose lines are broken and joined" (buffer-string)
                    (concat "//! ```ernest\n//! f(1, 2)\n//! ```\n\n"
                            "/// Text.\n///\n/// ```ernest\n/// let s = S(=seen);\n"
                            "/// match f(s) {\n///     Some(x) -> x\n"
                            "///   | None -> 0\n/// }\n/// ```\n"
                            "fn f(x) =\n    x\n"))
  (ernest-test-want "point, after a doc example" (looking-at-p "None -> 0\n") t))

;; a large source, its indentation taken away, comes back as it was, and
;; point stays where it was in the text
(let ((source (with-temp-buffer
                (insert-file-contents "../../src/shell/ernest/shell.ern")
                (buffer-string))))
  (with-temp-buffer
    (ernest-mode)
    (insert source)
    (goto-char (point-min))
    (while (re-search-forward "^ +" nil t)
      (replace-match ""))
    (goto-char (point-min))
    (search-forward "type State =")
    (push-mark (match-beginning 0) t)
    (search-forward "fn execute(")
    (let ((start (float-time)))
      (ernest-format-buffer)
      (message "format: shell.ern laid out in the buffer in %.2f s" (- (float-time) start)))
    (ernest-test-want "shell.ern without its indentation, laid out"
                      (string= (buffer-string) source) t)
    (ernest-test-want "point in shell.ern" (looking-back "fn execute(" (line-beginning-position))
                      t)
    (ernest-test-want "the mark in shell.ern"
                      (save-excursion (goto-char (mark t)) (looking-at-p "type State =")) t)))

;; a formatter's text that differs in more than white space, a doc line's
;; opener and a pun is refused, and the buffer left as it was; a pun of
;; another name, or of a field whose value is another name, among them, and
;; an opener that no line of the block stands above, or of the other block
(dolist (case '(("fn f(x) = x+1\n" "fn f(y) =\n    y + 1\n")
                ("fn f(x) = S(seen = other)\n" "fn f(x) =\n    S(=seen)\n")
                ("fn f(x) = S(seen = seen)\n" "fn f(x) =\n    S(=see)\n")
                ("fn f(x) = S(seen = seen1)\n" "fn f(x) =\n    S(=seen)1\n")
                ("fn f(x) = x\n" "/// fn f(x) =\n    x\n")
                ("/// a b\nfn f(x) =\n    x\n" "/// a\n//! b\nfn f(x) =\n    x\n")
                ("/// a b\nfn f(x) =\n    x\n" "/// a\n//// b\nfn f(x) =\n    x\n")))
  (with-temp-buffer
    (insert (nth 0 case))
    (let ((out (generate-new-buffer " *out*" t)))
      (with-current-buffer out
        (insert (nth 1 case)))
      (ernest-test-want (concat "a difference the formatter makes nowhere, " (nth 1 case))
                        (condition-case nil
                            (progn
                              (ernest--format-apply out)
                              'applied)
                          (error 'refused))
                        'refused)
      (ernest-test-want "the buffer it was refused for" (buffer-string) (nth 0 case))
      (kill-buffer out))))

;; a buffer that does not parse is left as it is, and the diagnostic
;; names the buffer where the formatter names standard input `-'
(with-temp-buffer
  (rename-buffer "broken.ern" t)
  (ernest-mode)
  (insert "fn h( = 1\n")
  (ernest-format-buffer)
  (ernest-test-want "a broken buffer, after laying out" (buffer-string) "fn h( = 1\n")
  (ernest-test-want "the diagnostic" (ernest-format-diagnostic)
                    (concat (buffer-name)
                            ":1:7: [unexpected-token] expected a pattern instead of `=`"))
  (ernest-test-want "the diagnostic's mode"
                    (buffer-local-value 'major-mode (get-buffer ernest--format-errors-buffer))
                    'compilation-mode))

;; a buffer laid out takes the diagnostic away
(with-temp-buffer
  (ernest-mode)
  (insert "fn g(y) = y\n")
  (ernest-format-buffer)
  (ernest-test-want "the diagnostic, after a buffer laid out" (ernest-format-diagnostic) nil))

;; the init file's line lays out a buffer as it is saved; a buffer that
;; does not parse, or a formatter that is not there, is saved as it was
;; typed
(add-hook 'ernest-mode-hook #'ernest-format-on-save-mode)
(let ((directory (make-temp-file "ernest-format" t)))
  (unwind-protect
      (dolist (case `(("loose.ern" "fn f(x) = x+1\n" "fn f(x) =\n    x + 1\n" nil)
                      ("broken.ern" "fn h( = 1\n" "fn h( = 1\n" nil)
                      ("missing.ern" "fn f(x) = x+1\n" "fn f(x) = x+1\n"
                       ,(expand-file-name "no-such-ern" directory))))
        (let* ((file (expand-file-name (nth 0 case) directory))
               (buffer (find-file-noselect file))
               (ernest-format-command (or (nth 3 case) ernest-format-command)))
          (with-current-buffer buffer
            (ernest-test-want (concat "the mode of " (nth 0 case)) major-mode 'ernest-mode)
            (insert (nth 1 case))
            (save-buffer)
            (ernest-test-want (concat (nth 0 case) ", saved")
                              (with-temp-buffer
                                (insert-file-contents file)
                                (buffer-string))
                              (nth 2 case))
            (when (equal (nth 0 case) "broken.ern")
              (ernest-test-want "the diagnostic on save" (ernest-format-diagnostic)
                                (concat "broken.ern:1:7: [unexpected-token] expected a pattern"
                                        " instead of `=`")))
            ;; a formatter that cannot run is shown where a diagnostic is,
            ;; since the save's own message would hide a message at once
            (when (equal (nth 0 case) "missing.ern")
              (ernest-test-want "why a save was not laid out"
                                (string-prefix-p "Not laid out: Searching for program"
                                                 (ernest-format-diagnostic))
                                t)))
          (kill-buffer buffer)))
    (delete-directory directory t)))

(ernest-test-finish "format")

;;; format.el ends here
