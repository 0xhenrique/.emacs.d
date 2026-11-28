;;; pache-programming.el --- Programming language modes -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(use-package glsl-mode :ensure t :defer t)

(add-to-list 'auto-mode-alist '("\\.rs\\'" . rust-ts-mode))
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))

(add-to-list 'auto-mode-alist '("\\.vue\\'" . mhtml-mode))

(provide 'pache-programming)
;;; pache-programming.el ends here
