;;; wire.el --- Offline v2 transport tests -*- lexical-binding: t; -*-
(require 'ert)
(require 'autolith-transport)

(defconst al-test-hello
  '(:version 2 :server-id "local" :operation-scope "mock" :operation-counter 4
    :methods (:open :subscribe :catalogue :unsubscribe :history :submit :interrupt-turn :extra)))

(defun al-test-roundtrip (value)
  (al--decode (substring (al--bytes value) 4)))

(ert-deftest al-wire-keywords ()
  (should (equal (al-test-roundtrip '(:source-channel-id "채널" :author "bot" :kind :notice
                                      :next-cursor (:durable 2 :volatile 5) :future t))
                 '(":source-channel-id" "채널" ":author" "bot" :kind ":notice"
                   :next-cursor (:durable 2 :volatile 5) ":future" t))))

(ert-deftest al-wire-invalid-lists ()
  (dolist (s '("(:reply" "(:reply) (:event)" ")" "#.(error)"))
    (should-error (al--decode s))))

(ert-deftest al-wire-contract ()
  (let ((s (al-test-roundtrip al-test-hello)))
    (should (eq s (al-check-hello s "local")))
    (should-error (al-check-hello s "other") :type 'al-incompatible)
    (should-error (al-check-hello (plist-put (copy-sequence s) :version 3) "local")
                  :type 'al-incompatible)
    (dolist (method al-required-methods)
      (let ((partial (copy-tree s)))
        (setf (plist-get partial ":methods" #'equal)
              (remq method (plist-get partial ":methods" #'equal)))
        (should-error (al-check-hello partial "local") :type 'al-incompatible)))))

(ert-deftest al-wire-refused-hello ()
  (let ((al-process (make-pipe-process :name "al-test" :noquery t))
        al-session al-connection-error ready)
    (unwind-protect
        (cl-letf (((symbol-function 'al-call)
                   (lambda (_ _ _ failure) (funcall failure '(:message "unsupported")))))
          (al--hello al-process "local" (lambda () (setq ready t)))
          (should-not (or ready al-session (process-live-p al-process)))
          (should (stringp al-connection-error)))
      (when (process-live-p al-process) (delete-process al-process)))))

(ert-deftest al-wire-split-hello-and-event ()
  (let* ((al-process (make-pipe-process :name "al-test" :noquery t))
         (al--pending (make-hash-table)) (al--counter 0) (al--op 0)
         al-session ready event
         (al-event-hook (list (lambda (e) (setq event e))))
         (stream (concat (al--bytes `(:reply :id 1 :result ,al-test-hello))
                         (al--bytes '(:event :topic :transcript :data (:op :append :text "한글"))))))
    (unwind-protect
        (progn
          (cl-letf (((symbol-function 'process-send-string)
                     (lambda (_ bytes)
                       (should (equal (al--decode (substring bytes 4))
                                      '(:hello :id 1 :versions (2) :capabilities nil))))))
            (al--hello al-process "local" (lambda () (setq ready t))))
          (al--receive al-process (substring stream 0 2))
          (should-not ready)
          (al--receive al-process (substring stream 2 -4))
          (should ready)
          (should (equal (al-operation) "mock:5"))
          (should-not event)
          (al--receive al-process (substring stream -4))
          (should (equal event '(:topic :transcript :data (:op :append :text "한글"))))
          (should (zerop (hash-table-count al--pending))))
      (delete-process al-process))))
;;; wire.el ends here
