;;; init.el --- personal init -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)

(require 'pache-platform)

;;;; Packages

(use-package company :ensure t :defer t)
(use-package magit :ensure t :defer t)
(use-package pache-dark-theme :ensure t :config (load-theme 'pache-dark :noconfirm))
(use-package glsl-mode :ensure t :defer t)

(use-package yasnippet
  :ensure t
  :defer t
  :commands (yas-minor-mode yas-expand)
  :config
  (when pache/windows-p
    (setq yas-snippet-dirs '("~/.emacs.d/snippets"))
    (yas-reload-all)))

(use-package eglot
  :defer t
  :config
  (setq eglot-events-buffer-config '(:size 0 :format full)
        eglot-sync-connect nil
        eglot-autoshutdown t)
  (when pache/windows-p
    (setq eglot-send-changes-idle-time 1.0
          eglot-ignored-server-capabilities
          '(:inlayHintProvider))))


;;;; Programming

(add-to-list 'auto-mode-alist '("\\.rs\\'" . rust-ts-mode))
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))
(add-to-list 'auto-mode-alist '("\\.vue\\'" . mhtml-mode))


;;;; Misc

(set-frame-font "Aporetic Sans Mono-14" nil t)

;; UTF-8 everywhere
(prefer-coding-system 'utf-8)
(set-language-environment "UTF-8")

(setq-default indent-tabs-mode t
              tab-width 4
              standard-indent 4
              electric-indent-inhibit t
              indent-line-function 'insert-tab)

(setq read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t
      completion-ignore-case t
      backward-delete-char-untabify-method nil
      confirm-kill-emacs #'yes-or-no-p
      use-short-answers t
      window-resize-pixelwise t
      frame-resize-pixelwise t
      auto-save-default nil
      custom-file (expand-file-name "custom-vars.el" user-emacs-directory)
      scroll-step 1
      scroll-conservatively 100
      ring-bell-function #'ignore
      visible-bell nil
      inhibit-startup-screen t
      sentence-end-double-space nil
      backup-directory-alist `(("." . "~/.saves"))
      resize-mini-windows 'grow-only
      locale-coding-system 'utf-8
      default-buffer-file-coding-system 'utf-8
      coding-system-for-read 'utf-8
      coding-system-for-write 'utf-8
      dired-listing-switches "-alh --group-directories-first"
      dired-dwim-target t
      xref-search-program 'ripgrep)

(put 'dired-find-alternate-file 'disabled nil)

;; Guess major mode from file name
(setq-default major-mode
              (lambda ()
                (unless buffer-file-name
                  (let ((buffer-file-name (buffer-name)))
                    (set-auto-mode)))))

;; Hooks
(add-hook 'prog-mode-hook 'company-mode)
(add-hook 'prog-mode-hook 'flymake-mode)
(add-hook 'emacs-lisp-mode-hook
          (lambda ()
            (when (string= (buffer-name) "*scratch*")
              (flymake-mode -1))))

;; Modes
(global-visual-line-mode 1)
(electric-pair-mode 1)
(column-number-mode 1)
(global-hl-line-mode 1)
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(context-menu-mode 1)
(which-key-mode 1)
(save-place-mode 1)
(savehist-mode 1)
(recentf-mode 1)
(editorconfig-mode 1)
(blink-cursor-mode -1)
(global-auto-revert-mode 1)
(fido-mode 1)
(fido-vertical-mode 1)
(yas-global-mode 1)
(global-display-line-numbers-mode 1)


;;;; Keys

;; Bookmarks
(global-set-key (kbd "C-c e s") 'pache/bookmarks-select)
(global-set-key (kbd "C-c e a") 'pache/bookmarks-add)
(global-set-key (kbd "C-c e e") 'pache/bookmarks-edit)

;; Windows/Panes/Frames
(global-set-key (kbd "C-x <left>")  'windmove-left)
(global-set-key (kbd "C-x <right>") 'windmove-right)
(global-set-key (kbd "C-x <up>")    'windmove-up)
(global-set-key (kbd "C-x <down>")  'windmove-down)

;; Search & Navigation
(global-set-key (kbd "C-x /") 'occur)
(global-set-key (kbd "C-x C-/") 'pache/occur-thing-at-point)
(global-set-key (kbd "C-x C-r") 'pache/rgrep-selected)
(global-set-key (kbd "C-x p w") 'project-find-regexp)

;; Git/Magit
(global-set-key (kbd "C-x g") 'magit-status)
(global-set-key (kbd "C-x M-g") 'magit-dispatch)
(global-set-key (kbd "C-c g b") 'magit-blame)
(global-set-key (kbd "C-c g l") 'magit-log-buffer-file)
(global-set-key (kbd "C-c g f") 'magit-file-dispatch)

;; Comment/uncomment
(global-set-key (kbd "C-c ;") 'comment-line)
(global-set-key (kbd "C-c C-;") 'comment-or-uncomment-region)

;; Move lines up/down
(global-set-key (kbd "M-<up>") 'pache/line-move-up)
(global-set-key (kbd "M-<down>") 'pache/line-move-down)

;; Duplicate line
(global-set-key (kbd "C-c d") 'duplicate-dwim)

;; Compilation & Testing
(global-set-key (kbd "C-c c") 'compile)
(global-set-key (kbd "C-c r") 'recompile)
(global-set-key (kbd "C-c C-k") 'kill-compilation)

;; Compilation buffer
(global-set-key (kbd "C-c C-c") 'next-error)
(global-set-key (kbd "C-c C-p") 'previous-error)

;; LSP/Eglot
(with-eval-after-load 'eglot
  (define-key eglot-mode-map (kbd "C-c l a") 'eglot-code-actions)
  (define-key eglot-mode-map (kbd "C-c l r") 'eglot-rename)
  (define-key eglot-mode-map (kbd "C-c l f") 'eglot-format)
  (define-key eglot-mode-map (kbd "C-c l o") 'eglot-code-action-organize-imports)
  (define-key eglot-mode-map (kbd "C-c l h") 'eldoc)
  (define-key eglot-mode-map (kbd "C-c f") 'eglot-format-buffer))

;; Shell/Terminal
(global-set-key (kbd "C-c s") 'pache/create-shell)
(global-set-key (kbd "C-c n") 'pache/eshell-new)
(global-set-key (kbd "C-c t") 'ansi-term)

;; Org Mode
(global-set-key (kbd "C-c a") 'org-agenda)
(global-set-key (kbd "C-c l") 'org-store-link)

;; Snippets
(global-set-key (kbd "C-'") 'yas-expand)


;;;; Local modules

(require 'pache-utils)
(require 'pache-bookmarks)

(load custom-file 'noerror 'nomessage)

(provide 'init)
;;; init.el ends here
