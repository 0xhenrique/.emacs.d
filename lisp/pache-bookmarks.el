;;; pache-bookmarks.el --- Web bookmarks in a plain (encrypted) Org file -*- lexical-binding: t -*-
;;; Commentary:
;; Replaces esb.  Bookmarks live in one Org file, one heading per link:
;;
;;   * [[https://example.com][Example site]]  :tag1:tag2:
;;
;; Editing, deleting and re-tagging is just editing the file
;; (C-c C-q sets tags, C-c C-o opens a link).  A ".gpg" suffix makes
;; EasyPG encrypt/decrypt it transparently with a passphrase.
;;; Code:

(require 'org)
(require 'dom)
(require 'url)

(defvar pache/bookmarks-file (expand-file-name "~/bookmarks/bookmarks.org.gpg")
  "Org file holding web bookmarks.")

;; Symmetric (passphrase) encryption, asked for in the minibuffer.
(setq epg-pinentry-mode 'loopback
      epa-file-select-keys nil
      epa-file-cache-passphrase-for-symmetric-encryption t)

(defun pache/bookmarks--candidates ()
  "Return an alist of (LABEL . URL) for every link in `pache/bookmarks-file'."
  (with-current-buffer (find-file-noselect pache/bookmarks-file)
    (org-with-wide-buffer
     (goto-char (point-min))
     (let (candidates)
       (while (re-search-forward org-link-bracket-re nil t)
         (let* ((url (org-link-unescape (match-string-no-properties 1)))
                (desc (or (match-string-no-properties 2) url))
                (tags (org-get-tags)))
           (push (cons (if tags
                           (format "%s  %s" desc
                                   (mapconcat (lambda (tag) (concat "#" tag)) tags " "))
                         desc)
                       url)
                 candidates)))
       (nreverse candidates)))))

(defun pache/bookmarks-select (&optional open)
  "Pick a bookmark and copy its URL to the kill ring.
With prefix argument OPEN, open it with `browse-url' instead.
Type #tag to filter by tag."
  (interactive "P")
  (let* ((candidates (pache/bookmarks--candidates))
         (choice (completing-read "Bookmark: " candidates nil t))
         (url (cdr (assoc choice candidates))))
    (if open
        (browse-url url)
      (kill-new url)
      (message "Copied: %s" url))))

(defvar pache/bookmarks-fetch-timeout 5
  "Seconds to wait for a page when fetching its title.")

(defun pache/bookmarks--fetch-title (url)
  "Return the <title> of the page at URL, or nil if it can't be fetched."
  (condition-case nil
      (with-timeout (pache/bookmarks-fetch-timeout nil)
        (with-temp-buffer
          ;; Strips the HTTP headers and decodes the page's charset.
          (url-insert-file-contents url)
          (let ((title (if (and (fboundp 'libxml-available-p) (libxml-available-p))
                           ;; libxml also decodes entities like &amp;.
                           (let ((node (car (dom-by-tag
                                             (libxml-parse-html-region (point-min) (point-max))
                                             'title))))
                             (and node (dom-inner-text node)))
                         (goto-char (point-min))
                         (and (re-search-forward "<title[^>]*>\\([^<]*\\)</title>" nil t)
                              (match-string 1)))))
            (when title
              (let ((clean (string-trim (replace-regexp-in-string "[ \t\n\r]+" " " title))))
                (unless (string-empty-p clean) clean))))))
    (error nil)))

(defun pache/bookmarks--clipboard-url ()
  "Return the latest kill if it looks like a URL."
  (let ((kill (ignore-errors (current-kill 0 t))))
    (when (and kill (string-match-p "\\`https?://[^[:space:]]+\\'" (string-trim kill)))
      (string-trim kill))))

(defun pache/bookmarks-add (url)
  "Add a bookmark for URL to `pache/bookmarks-file'.
The URL defaults to the clipboard, and the title is pre-filled with
the page's <title> (edit it, or clear it to use the URL)."
  (interactive
   (let ((clip (pache/bookmarks--clipboard-url)))
     (list (string-trim (read-string (format-prompt "URL" clip) nil nil clip)))))
  (unless (string-match-p "\\`https?://" url)
    (user-error "Not an http(s) URL: %s" url))
  (when (rassoc url (pache/bookmarks--candidates))
    (user-error "Already bookmarked: %s" url))
  (message "Fetching title...")
  (let* ((fetched (pache/bookmarks--fetch-title url))
         (title (string-trim (read-string "Title: " fetched)))
         (buffer (find-file-noselect pache/bookmarks-file))
         (tags (completing-read-multiple
                "Tags (comma-separated): "
                (with-current-buffer buffer (org-get-buffer-tags)))))
    (with-current-buffer buffer
      (org-with-wide-buffer
       (goto-char (point-max))
       (unless (bolp) (insert "\n"))
       (insert (format "* [[%s][%s]]\n"
                       (org-link-escape url)
                       ;; Brackets would break the Org link syntax.
                       (if (string-empty-p title)
                           url
                         (replace-regexp-in-string
                          "\\]" ")" (replace-regexp-in-string "\\[" "(" title)))))
       (when tags
         (forward-line -1)
         (org-set-tags
          (mapcar (lambda (tag)
                    ;; Org tags only allow letters, digits, _ @ # %.
                    (replace-regexp-in-string "[^[:alnum:]_@#%]" "_" (string-trim tag)))
                  tags))))
      (save-buffer))
    (message "Bookmarked: %s" url)))

(defun pache/bookmarks-edit ()
  "Open `pache/bookmarks-file' for editing."
  (interactive)
  (find-file pache/bookmarks-file))

(provide 'pache-bookmarks)
;;; pache-bookmarks.el ends here
