;;; live.el --- Read-only service smoke test -*- lexical-binding: t; -*-
(require 'autolith)
(let ((deadline (+ (float-time) 12)) done)
  (al-connect
   (lambda ()
     (al-page nil
              (lambda (rows)
                (let ((id (or (getenv "AUTOLITH_TEST_CHANNEL")
                              (cl-loop for row in rows when (eq (plist-get row :kind) :channel) return (al-id row))
                              (cl-some #'al-id rows))))
                  (unless id (error "No channel to check"))
                  (al-call :history (list :channel-id id :limit 5)
                           (lambda (result)
                             (when (plist-member result :records)
                               (setq done t)
                               (message "World %s, protocol %s, %d catalogue rows, %d records"
                                        (plist-get al-session ":server-version" #'equal)
                                        (plist-get al-session :version) (length rows)
                                        (length (plist-get result :records)))))))))))
  (while (and (not done) (process-live-p al-process) (< (float-time) deadline))
    (accept-process-output al-process 0.1))
  (unless done (error "%s" (or al-connection-error "Live check failed")))
  (delete-process al-process))