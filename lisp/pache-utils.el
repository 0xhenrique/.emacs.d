;;; pache-utils.el --- General Utilities -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(defun pache/download-yt ()
  "Download a YouTube video URL interactively to ~/Videos."
  (interactive)
  (let* ((url (read-string "Enter YouTube URL: "))
         (quality (completing-read "Choose video quality: " '("Audio" "144p" "Best Quality") nil t))
         (videos-dir (expand-file-name "~/Videos/"))
         (command "")
         (file-name-template "%(title)s"))
    (cond
     ((equal quality "144p")
      (setq command (format "yt-dlp -f 'bestvideo[height<=144]+bestaudio' -o '%s%s' %s"
                           videos-dir file-name-template url)))
     ((equal quality "Best Quality")
      (setq command (format "yt-dlp -f 'bestvideo+bestaudio' -o '%s%s' %s"
                           videos-dir file-name-template url))))
    (start-process-shell-command "yt-dlp" "*yt-dlp*" command)
    (message "Downloading video: %s at %s quality" url quality)))

(defun pache/download-yt-audio ()
  "Download the audio from a YouTube video URL to a user-selected directory."
  (interactive)
  (let* ((url (read-string "Enter YouTube URL: "))
         (music-dir (read-directory-name "Choose download directory: " "~/Music/"))
         (command "")
         (file-name-template "%(title)s"))
    (setq command (format "yt-dlp -x --embed-metadata --audio-quality 0 --format bestaudio -o '%s%s.%%(ext)s' %s"
                          (file-name-as-directory music-dir) file-name-template url))
    (start-process-shell-command "yt-dlp" "*yt-dlp*" command)
    (message "Downloading audio: %s to %s" url music-dir)))

(defun pache/convert-mp4-to-webm ()
  "Convert MP4 to small VP9 WebM (no audio) for 4MB limit."
  (interactive)
  (let* ((file (dired-get-file-for-visit))
         (output-dir (expand-file-name "~/Videos/dump/"))
         (base (file-name-base file))
         (output-file (expand-file-name (concat base ".webm") output-dir)))
    (unless (file-exists-p output-dir)
      (make-directory output-dir t))
    (let ((command (format
                    "ffmpeg -i %S -c:v libvpx-vp9 -crf 30 -b:v 250k -maxrate 250k -bufsize 500k -vf scale=854:480 -an %S"
                    file output-file)))
      (shell-command command)
      (message "Converted %s to %s (target ~4MB)" file output-file))))

(defun pache/convert-mp4-to-webm-2pass ()
  "Two-pass VP9 WebM for 4MB limit (no audio)."
  (interactive)
  (let* ((file (dired-get-file-for-visit))
         (output-dir (expand-file-name "~/Videos/dump/"))
         (base (file-name-base file))
         (output-file (expand-file-name (concat base ".webm") output-dir))
         (passlog (expand-file-name (concat base "_pass") output-dir)))
    (unless (file-exists-p output-dir)
      (make-directory output-dir t))
    ;; Pass 1
    (shell-command (format "ffmpeg -y -i %S -c:v libvpx-vp9 -b:v 250k -pass 1 -passlogfile %S -vf scale=854:480 -an -f webm NUL" file passlog))
    ;; Pass 2
    (shell-command (format "ffmpeg -i %S -c:v libvpx-vp9 -b:v 250k -pass 2 -passlogfile %S -vf scale=854:480 -an %S" file passlog output-file))
    ;; Cleanup
    (delete-file (concat passlog "0.log"))
    (message "2-pass converted %s to %s" file output-file)))

;; Firefox Search
(defun pache/firefox-search-term (term)
  "Prompt for a search TERM and open Firefox to search for it."
  (interactive "sFirefox search term: ")
  (start-process-shell-command
   "firefox" nil (concat "firefox --search " (shell-quote-argument term))))

;; Librewolf Search
(defun pache/librewolf-search-term (term)
  "Prompt for a search TERM and open Librewolf to search for it."
  (interactive "sLibrewolf search term: ")
  (start-process-shell-command
   "librewolf" nil (concat "librewolf --search " (shell-quote-argument term))))

(defun pache/screenshot-with-flameshot ()
  "Make a screenshot using Flameshot."
  (interactive)
  (start-process-shell-command "flameshot" nil "flameshot gui"))

(defun pache/create-shell ()
    "Create a shell with a given name."
    (interactive);; "Prompt\n shell name:")
    (let ((shell-name (read-string "shell name: " nil)))
    (shell (concat "*" shell-name "*"))))

(defun pache/occur-thing-at-point ()
  "Run `occur' with the symbol at point, or prompt if there is none."
  (interactive)
  (let ((symbol (thing-at-point 'symbol t)))
    (if symbol
        (occur (concat "\\_<" (regexp-quote symbol) "\\_>"))
      (call-interactively #'occur))))

;;; Stolen from https://github.com/rexim/dotfiles/blob/master/.emacs.rc/misc-rc.el
(defun pache/rgrep-selected ()
  "Run `rgrep' for the selected text in the current directory.
Without a region, fall back to the normal `rgrep' prompts."
  (interactive)
  (if (use-region-p)
      (rgrep (buffer-substring-no-properties (region-beginning) (region-end))
             "*" default-directory)
    (call-interactively #'rgrep)))

(defun pache/move-text (n)
  "Move the current line, or every line the region touches, N lines down.
A negative N moves up.  The region stays active so it can be moved again."
  (let* ((region (use-region-p))
         (start (save-excursion
                  (goto-char (if region (region-beginning) (point)))
                  (line-beginning-position)))
         (end (save-excursion
                (goto-char (if region (region-end) (point)))
                ;; A region ending at column 0 doesn't include that line.
                (when (and region (bolp) (> (point) start))
                  (forward-char -1))
                (line-end-position)))
         (point-offset (- (point) start))
         (mark-offset (and region (- (mark) start))))
    ;; Make sure the block ends with a newline so it moves as whole lines.
    (when (= end (point-max))
      (save-excursion (goto-char end) (insert "\n")))
    (let ((text (delete-and-extract-region start (1+ end))))
      (goto-char start)
      (forward-line n)
      (when (and (eobp) (not (bolp)))
        (insert "\n"))
      (let ((new-start (point)))
        (insert text)
        (goto-char (+ new-start point-offset))
        (when region
          (set-mark (+ new-start mark-offset))
          (setq deactivate-mark nil))))))

(defun pache/line-move-up (&optional n)
  "Move the current line (or region lines) up N lines."
  (interactive "p")
  (pache/move-text (- (or n 1))))

(defun pache/line-move-down (&optional n)
  "Move the current line (or region lines) down N lines."
  (interactive "p")
  (pache/move-text (or n 1)))

(defvar eshell-buffer-name)  ;dynamic, so the let below reaches eshell

(defun pache/eshell-new (&optional ask)
  "Open a new eshell named after the current project (or directory).
Each call creates a fresh buffer: *eshell: NAME*, *eshell: NAME*<2>, ...
With prefix argument ASK, prompt for the name instead."
  (interactive "P")
  (require 'eshell)
  (let* ((project (project-current))
         (dir (if project (project-root project) default-directory))
         (default-name (file-name-nondirectory (directory-file-name dir)))
         (name (if ask (read-string "eshell name: " default-name) default-name))
         (default-directory dir)
         (eshell-buffer-name (format "*eshell: %s*" name)))
    (eshell t)))

(defun pache/get-project-relative-path ()
  "Get the path of the current file relative to the project root.
Returns the path starting from the project root directory name."
  (interactive)
  (let* ((file-path (buffer-file-name))
         (project-root (when (project-current)
                         (project-root (project-current))))
         (result
          (if (and file-path project-root)
              (let ((root-name (file-name-nondirectory (directory-file-name project-root))))
                (concat root-name "/" (file-relative-name file-path project-root)))
            (or file-path "No file or project"))))
    (when (called-interactively-p 'any)
      (message "%s" result)
      (kill-new result))
    result))

(provide 'pache-utils)
;;; pache-utils.el ends here

