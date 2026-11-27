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

(defvar pache/bookmarks-file (expand-file-name "~/bookmarks/bookmarks.org.gpg")
  "Org file holding web bookmarks.")

;; Symmetric (passphrase) encryption, asked for in the minibuffer.
(setq epa-pinentry-mode 'loopback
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

(defun pache/bookmarks-add ()
  "Add a bookmark to `pache/bookmarks-file' (prompts for URL, title and tags)."
  (interactive)
  (org-capture nil "B"))

(defun pache/bookmarks-edit ()
  "Open `pache/bookmarks-file' for editing."
  (interactive)
  (find-file pache/bookmarks-file))

(with-eval-after-load 'org-capture
  (add-to-list 'org-capture-templates
               '("B" "Bookmark" entry (file pache/bookmarks-file)
                 "* [[%^{URL}][%^{Title}]] %^g"
                 :immediate-finish t)))

(provide 'pache-bookmarks)
;;; pache-bookmarks.el ends here
