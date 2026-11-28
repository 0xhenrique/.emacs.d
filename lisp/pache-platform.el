;;; pache-platform.el --- Custom Behaviour for Windows and GNU Linux -*- lexical-binding: t -*-
;;; Code:
;;; Commentary:

(defconst pache/linux-p (eq system-type 'gnu/linux))
(defconst pache/windows-p (eq system-type 'windows-nt))

(if pache/windows-p
    (progn
      (setq gc-cons-threshold 10000000)  ; 10MB
      (setq inhibit-compacting-font-caches t)  ; Windows font rendering issue
      (setq w32-pipe-buffer-size (* 64 1024)))  ; 64KB pipe buffer
  (setq gc-cons-threshold 100000000))

(when pache/windows-p
  (setq package-native-compile nil)

  ;; File operations
  (setq w32-get-true-file-attributes nil)  ; do not query file attributes
  (setq vc-handled-backends '(Git))

  ;; Process optimization
  (setq read-process-output-max (* 64 1024))
  (setq process-adaptive-read-buffering nil))

;; Used to test new packages on Windows
(defun pache/profile-startup ()
  "Profile Emacs startup."
  (interactive)
  (profiler-start 'cpu)
  (run-with-timer 5 nil (lambda ()
                          (profiler-stop)
                          (profiler-report)
                          (profiler-report-write-profile "~/startup-profile.txt"))))

(defvar pache/shell-env-variables '("PATH" "MANPATH" "NPM_CONFIG_PREFIX")
  "Environment variables to copy from a login shell into Emacs.")

(defun pache/import-shell-env ()
  "Copy `pache/shell-env-variables' from a login shell into Emacs.
Emacs started from a desktop launcher or as a daemon never reads
~/.bashrc, so tools set up there (nvm, ~/.npm-global, ...) would be
missing from `exec-path'."
  (interactive)
  (let* ((script (mapconcat
                  (lambda (var)
                    (format "printf '__PACHE_ENV__%s=%%s\\0' \"$%s\"" var var))
                  pache/shell-env-variables "; "))
         (output (with-temp-buffer
                   ;; stderr is discarded so login-script noise can't leak in.
                   (call-process (or (getenv "SHELL") "/bin/sh")
                                 nil '(t nil) nil "-l" "-c" script)
                   (buffer-string)))
         (start 0))
    (while (string-match "__PACHE_ENV__\\([A-Za-z_][A-Za-z0-9_]*\\)=\\([^\0]*\\)\0"
                         output start)
      (let ((var (match-string 1 output))
            (value (match-string 2 output)))
        (setq start (match-end 0))
        (unless (string-empty-p value)
          (setenv var value)
          (when (string= var "PATH")
            (setq exec-path (append (parse-colon-path value)
                                    (list exec-directory)))))))))

(when (and pache/linux-p (or (daemonp) (display-graphic-p)))
  (pache/import-shell-env))

(provide 'pache-platform)
;;; pache-platform.el ends here
