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
  "M-/"   nil

  ;; scrolling
  "C-k"   'my/scroll-up-5
  "C-j"   'my/scroll-down-5)

;;; UI

(use-package mood-line
  :config (mood-line-mode 1))

;; Theme + transparency follow macOS light/dark (blur lives in early-init.el).
;; :defer t -- load-theme pulls in the theme files on demand.
(use-package base16-theme :defer t)
(use-package doric-themes :defer t)

(defvar my/appearance-themes
  '((dark  base16-grayscale-dark 0.5)
    (light doric-light           0.3))
  "Theme and `alpha-background' to use for each macOS appearance.")

(defun my/apply-system-appearance (&optional appearance)
  "Switch theme and transparency to match macOS APPEARANCE (`dark' or `light').
With no argument (or interactively) use the current system appearance."
  (interactive)
  (pcase-let* ((appearance (or appearance
                               (bound-and-true-p ns-system-appearance)
                               'dark))
               (`(,theme ,alpha) (alist-get appearance my/appearance-themes)))
    (when theme
      ;; Skip the reload when the right theme is already active.
      (unless (equal custom-enabled-themes (list theme))
        (mapc #'disable-theme custom-enabled-themes)
        (load-theme theme t))
      ;; Every frame, plus `default-frame-alist' so new frames match.
      (modify-all-frames-parameters `((alpha-background . ,alpha))))))

(add-hook 'ns-system-appearance-change-functions #'my/apply-system-appearance)
;; The hook also fires once at startup, but that can happen before this
;; file has added it -- so apply the current appearance explicitly too.
(my/apply-system-appearance)

;;; Completion

(use-package vertico
  :init (vertico-mode 1)
  :general (:keymaps 'vertico-map
            "C-j" 'vertico-next
            "C-k" 'vertico-previous))

(use-package orderless
  :custom (completion-styles '(orderless basic)))

(use-package marginalia
  :init (marginalia-mode 1))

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

(use-package elisp-mode
  :ensure nil
  :hook (emacs-lisp-mode . outline-minor-mode))

(use-package haskell-mode :defer t)

(use-package markdown-mode :defer t)

;;; Personal

(defun my/eval-line ()
  "Evaluate the last sexp on the current line."
  (interactive)
  (save-excursion (end-of-line) (eval-last-sexp nil)))

(defun my/find-init-file ()
  (interactive)
  (find-file (concat user-emacs-directory "init.el")))

(defun today ()
  "Open (and create if needed) today's org note in ~/Desktop/_/."
  (interactive)
  (let* ((dir "~/Desktop/_/")
         (file (expand-file-name (format-time-string "%Y-%m-%d.org") dir)))
    (make-directory dir t)
    (find-file file)
    (when (= (buffer-size) 0)
      (insert "#+title: " (format-time-string "%A, %B %-d, %Y") "\n\n"))))

(my/leader
  "j"  'today
  "k"  'my/eval-line
  "l"  'display-line-numbers-mode
  "ff" 'find-file
  "fi" 'my/find-init-file
  "fs" 'scratch-buffer)
