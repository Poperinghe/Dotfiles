;; -*- lexical-binding: t; -*-

;; SYSTEM
(setq backup-directory-alist `(("." . ,(concat user-emacs-directory "autosaves"))))
(setq custom-file (concat user-emacs-directory "custom.el"))
(load custom-file 'noerror)
;; early-init.el raises the GC threshold for startup; drop it back afterwards
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 32 1024 1024))))

;; PACKAGE MANAGER
(require 'package)
(require 'use-package)
(setq package-archives
      '(("gnu" . "https://elpa.gnu.org/packages/")
        ("melpa" . "https://melpa.org/packages/")))
(when (not package-archive-contents)
  (package-refresh-contents))
(setq use-package-always-ensure t)

;; EVIL
(use-package evil
  :init
  (setq evil-respect-visual-line-mode t)
  (setq evil-want-integration t)
  (setq evil-want-keybinding nil)
  (setq evil-undo-system 'undo-redo)
  :config
  (evil-mode 1))

(use-package evil-collection
  :config (evil-collection-init))

(setq mac-command-modifier 'meta
      mac-option-modifier 'none)

(setq scroll-conservatively 101
      scroll-margin 1)

(fringe-mode 5)
(tab-bar-mode -1)
(setq-default truncate-lines t)
(setq ring-bell-function 'ignore)
(set-face-attribute 'default nil :height 150)
(setq display-line-numbers-type 'relative)

(use-package mood-line
  :config (mood-line-mode t))

;; Revert buffers when files change on disk; also refreshes dired.
;; The 1s interval matters for dired, which is polled rather than notified.
(setq global-auto-revert-non-file-buffers t
      auto-revert-interval 1)
(global-auto-revert-mode 1)

(use-package magit
  :config
  (setq magit-display-buffer-function
        'magit-display-buffer-same-window-except-diff-v1))

(use-package dired
  :ensure nil
  :config
  (setq dired-listing-switches "-alp")
  (evil-define-key 'normal dired-mode-map
    (kbd "h") 'dired-up-directory
    (kbd "l") 'dired-find-file))

(setq compilation-scroll-output t)

;; COMMANDS
(defun my/split-right ()  (interactive) (select-window (split-window-right)))
(defun my/split-below ()  (interactive) (select-window (split-window-below)))
(defun my/scroll-up-5 ()  (interactive) (scroll-down-command 5))
(defun my/scroll-down-5 () (interactive) (scroll-up-command 5))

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

;; KEYBINDINGS
(use-package general)

(general-def
  :keymaps 'override :states '(normal insert visual motion emacs)

  "M-q"   'kill-current-buffer
  "M-w"   'delete-window
  "M-RET" 'my/split-right
  "M-;"   'my/split-below
  "C-k"   'my/scroll-up-5
  "C-j"   'my/scroll-down-5
  ;; "M-n" reserved for multiple cursors (TODO)

  "M-u"   'buffer-menu               ;; frequently used modes
  "M-i"   'compile
  "M-o"   'dired-jump
  "M-p"   'magit

  "M-h"   'windmove-left             ;; window movement
  "M-j"   'windmove-down
  "M-k"   'windmove-up
  "M-l"   'windmove-right)

(general-def
  :keymaps 'override :states 'normal :prefix "SPC"
  "j"     'today
  "k"     'my/eval-line
  "l"     'display-line-numbers-mode
  "ff"    'find-file
  "fi"    'my/find-init-file
  "fs"    'scratch-buffer)

(use-package vertico
  :config (vertico-mode t)
  (define-key vertico-map (kbd "C-j") 'vertico-next)
  (define-key vertico-map (kbd "C-k") 'vertico-previous))

(use-package orderless
  :config (setq completion-styles '(orderless basic)))

(use-package marginalia
  :config (marginalia-mode t))


;; THEMES (blur and alpha elements live in early-init.el)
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

(use-package haskell-mode)
