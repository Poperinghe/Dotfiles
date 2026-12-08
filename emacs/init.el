;; -*- lexical-binding: t; -*-
;;
;; Layout: every package (built-ins too, with :ensure nil) is one
;; use-package form -- :custom for variables, :hook for hooks, :general
;; for keys, :config only for code that has to run.  Sections are
;; `;;; ' headings: fold them with za / zM / zR (outline-minor-mode).
;;
;; Keys come in three tiers:
;;   M- + top/home row  global action bar   (Evil & keys section)
;;   M- + bottom row    per-mode action bar (in each mode's use-package)
;;   SPC ...            leader, named actions (`my/leader', anywhere)
;; A slot bound to nil is empty: the key does whatever it did before.

;;; Core

(setq custom-file (concat user-emacs-directory "custom.el"))
(load custom-file 'noerror)

;; early-init.el raises the GC threshold for startup; drop it back afterwards.
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 32 1024 1024))))

(require 'package)
(require 'use-package)
(setq package-archives
      '(("gnu"   . "https://elpa.gnu.org/packages/")
        ("melpa" . "https://melpa.org/packages/")))
(unless package-archive-contents
  (package-refresh-contents))
(setq use-package-always-ensure t)

(use-package emacs
  :ensure nil
  :custom
  (backup-directory-alist `(("." . ,(concat user-emacs-directory "autosaves"))))
  (mac-command-modifier 'meta)
  (mac-option-modifier 'none)
  (scroll-conservatively 101)
  (scroll-margin 1)
  (truncate-lines t)
  (ring-bell-function 'ignore)
  (display-line-numbers-type 'relative)
  (tab-always-indent 'complete)                 ; TAB indents, then completes
  (text-mode-ispell-word-completion nil)        ; no dictionary words in completion
  :config
  (fringe-mode 5)
  (tab-bar-mode -1)
  (set-face-attribute 'default nil :height 150))

;;; Evil & keys

(use-package evil
  :init
  (setq evil-respect-visual-line-mode t
        evil-want-integration t
        evil-want-keybinding nil
        evil-undo-system 'undo-redo)
  :config
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config (evil-collection-init))

(use-package general
  :config
  ;; SPC leader: named, less frequent actions.  Use it from any use-package
  ;; with  :general (my/leader "x" 'command).
  (general-create-definer my/leader
    :keymaps 'override :states '(normal visual motion) :prefix "SPC")
  ;; Per-mode action bar (M- + bottom row).  Use with
  ;;   :general (my/mode-keys :keymaps 'foo-mode-map "M-n" ...)
  (general-create-definer my/mode-keys
    :states '(normal insert visual motion emacs)))

(defun my/split-right ()   (interactive) (select-window (split-window-right)))
(defun my/split-below ()   (interactive) (select-window (split-window-below)))
(defun my/scroll-up-5 ()   (interactive) (scroll-down-command 5))
(defun my/scroll-down-5 () (interactive) (scroll-up-command 5))

;; Global action bar -- these keys mean the same thing everywhere.
(general-def
  :keymaps 'override :states '(normal insert visual motion emacs)

  ;; top row: core tools
  "M-u"   'buffer-menu
  "M-i"   'compile
  "M-o"   'dired-jump
  "M-p"   'magit
  "M-["   nil
  "M-]"   nil

  ;; home row: windows
  "M-h"   'windmove-left
  "M-j"   'windmove-down
  "M-k"   'windmove-up
  "M-l"   'windmove-right
  "M-;"   'my/split-below
  "M-'"   nil
  "M-RET" 'my/split-right

  ;; left hand: closing
  "M-q"   'kill-current-buffer
  "M-w"   'delete-window

  ;; bottom row: per-mode bar, bound in each mode's use-package
  "M-n"   nil
  "M-m"   nil
  "M-,"   nil
  "M-."   nil
  "M-/"   nil)

;; Scrolling: normal/visual only, so C-j/C-k move through completion
;; lists (corfu, vertico) while typing.
(general-def
  :keymaps 'override :states '(normal visual motion)
  "C-k"   'my/scroll-up-5
  "C-j"   'my/scroll-down-5)

;;; UI

(use-package mood-line
  :config (mood-line-mode 1))

;; Transparency and blur live in early-init.el.
(use-package base16-theme
  :config (load-theme 'base16-grayscale-dark t))

;;; Completion

(use-package vertico
  :init (vertico-mode 1)
  :general (:keymaps 'vertico-map
            "C-j" 'vertico-next
            "C-k" 'vertico-previous))

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  ;; Eglot sets its own style (flex); use orderless there too.
  (completion-category-overrides '((eglot (styles orderless))
                                   (eglot-capf (styles orderless)))))

(use-package marginalia
  :init (marginalia-mode 1))

;; In-buffer completion popup (fed by eglot in code buffers).
;; C-j/C-k move through it (evil-collection), RET/TAB insert, ESC quits.
(use-package corfu
  :custom
  (corfu-auto t)                      ; pop up while typing, like company
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  (corfu-popupinfo-delay '(0.5 . 0.2)) ; docs next to the popup
  :init
  (global-corfu-mode 1)
  (corfu-popupinfo-mode 1))

;;; Tools

;; Revert buffers when files change on disk; also refreshes dired.
;; The 1s interval matters for dired, which is polled rather than notified.
(use-package autorevert
  :ensure nil
  :custom
  (global-auto-revert-non-file-buffers t)
  (auto-revert-interval 1)
  :config (global-auto-revert-mode 1))

(use-package dired
  :ensure nil
  :custom (dired-listing-switches "-alp")
  :general
  (:states 'normal :keymaps 'dired-mode-map
   "h" 'dired-up-directory
   "l" 'dired-find-file)
  (my/mode-keys :keymaps 'dired-mode-map
   "M-n" nil
   "M-m" nil
   "M-," nil
   "M-." nil
   "M-/" nil))

(use-package compile
  :ensure nil
  :custom (compilation-scroll-output t)
  :general
  (my/mode-keys :keymaps 'compilation-mode-map
   "M-n" 'compilation-next-error
   "M-m" 'compilation-previous-error
   "M-," nil
   "M-." nil
   "M-/" nil))

(use-package magit
  :defer t   ; loads on first M-p
  :custom
  (magit-display-buffer-function
   #'magit-display-buffer-same-window-except-diff-v1)
  :general
  (my/mode-keys :keymaps 'magit-mode-map
   "M-n" nil
   "M-m" nil
   "M-," nil
   "M-." nil
   "M-/" nil))

;;; Languages

;; Tree-sitter versions of the C modes.  Emacs 31 offers to download and
;; build a missing grammar the first time you open a file.
(use-package treesit
  :ensure nil
  :custom
  (treesit-auto-install-grammar 'ask)
  (treesit-enabled-modes '(c-ts-mode c++-ts-mode c-or-c++-ts-mode)))

;; LSP: clangd for C/C++.  Gives completion (via corfu), errors as you
;; type (flymake), go to definition (xref), rename, format, code actions.
(use-package eglot
  :ensure nil
  :hook ((c-ts-mode c++-ts-mode c-mode c++-mode) . eglot-ensure)
  :custom
  (eglot-autoshutdown t)                          ; stop clangd with the last buffer
  (eglot-events-buffer-config '(:size 0 :format full)) ; no event log: faster
  :general
  ;; Action bar for any buffer with a language server.
  (my/mode-keys :definer 'minor-mode :keymaps 'eglot--managed-mode
   "M-n" 'flymake-goto-next-error
   "M-m" 'flymake-goto-prev-error
   "M-," 'xref-go-back
   "M-." 'xref-find-definitions
   "M-/" 'eglot-code-actions)
  (my/leader
   "cr" 'eglot-rename
   "cf" 'eglot-format
   "cu" 'xref-find-references
   "cd" 'flymake-show-buffer-diagnostics))

(use-package elisp-mode
  :ensure nil
  :hook (emacs-lisp-mode . outline-minor-mode))

(use-package haskell-mode :defer t)

;;; Personal

(defun my/eval-line ()
  "Evaluate the last sexp on the current line."
  (interactive)
  (save-excursion (end-of-line) (eval-last-sexp nil)))

(defun my/find-init-file ()
  (interactive)
  (find-file (concat user-emacs-directory "init.el")))

(my/leader
  "k"  'my/eval-line
  "l"  'display-line-numbers-mode
  "ff" 'find-file
  "fi" 'my/find-init-file
  "fs" 'scratch-buffer)
