;;; pache-packages.el --- Almost all packages -*- lexical-binding: t -*-
;;; Code:
;;; Commentary:

(use-package company :ensure t :defer t)
(use-package undo-tree :ensure t :defer t)
(use-package consult :ensure t :defer t)
(use-package magit :ensure t :defer t)
(use-package shader-mode :ensure t :defer t)
(use-package pache-dark-theme :ensure t :config (load-theme 'pache-dark :noconfirm))
(use-package envrc :ensure t :config (envrc-global-mode))
(use-package geiser :ensure t :defer t)

(use-package multiple-cursors
  :ensure t
  :bind (("C->" . mc/mark-next-like-this)
         ("C-<" . mc/mark-previous-like-this)))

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
  (setq eglot-events-buffer-size 0
        eglot-sync-connect nil
        eglot-autoshutdown t)
  (when pache/windows-p
    (setq eglot-send-changes-idle-time 1.0
          eglot-ignored-server-capabilities
          '(:inlayHintProvider))))

(provide 'pache-packages)
;;; pache-packages.el ends here
