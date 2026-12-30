;;; controls.el --- Offline channel controls tests -*- lexical-binding: t; -*-
(require 'ert)
(require 'autolith-controls)

(defmacro al-test-controls (&rest body)
  `(let ((target '("channel" "route" (:operation-scope "test")))
         (al-session '(:operation-scope "test")) (al--op 0) sent confirmed
         (row '(:name "permission-mode" :revision "rev" ":options" ("ask" "auto")
                ":adjustable-p" t ":value" "ask")))
     (cl-letf (((symbol-function 'al-controls--target) (lambda () target))
               ((symbol-function 'yes-or-no-p) (lambda (&rest _) confirmed))
               ((symbol-function 'completing-read) (lambda (_ choices &rest _)
                                                     (if (stringp (car choices)) "auto" (caar choices))))
               ((symbol-function 'al-call)
                (lambda (method args cb &optional _)
                  (push (cons method args) sent)
                  (funcall cb (pcase method
                                (:settings (list ":items" (list row)))
                                (:jobs (if (plist-get args :cursor)
                                           '(:items ((:id "abc" :role "run" :state ":running")))
                                         '(:items nil :next-cursor 1))))))))
       ,@body)))

(ert-deftest al-controls-revision ()
  (al-test-controls
   (al-controls--setting target row)
   (should-not sent)
   (setq confirmed t)
   (al-controls--setting target row)
   (should (equal sent '((:set-setting :channel-id "channel" :subscription-id "route"
                                       :operation-id "test:1" :name "permission-mode"
                                       :value "auto" :revision "rev"))))))

(ert-deftest al-controls-guard ()
  (al-test-controls
   (setq confirmed t)
   (should-error (al-controls--setting '("changed" "route" nil) row) :type 'user-error)
   (should-error (al-controls--setting target (plist-put (copy-sequence row) :revision nil))
                 :type 'user-error)
   (should-not sent)))

(ert-deftest al-controls-jobs ()
  (al-test-controls
   (al-controls)
   (should (equal (mapcar #'car sent) '(:jobs :jobs :settings)))
   (setq confirmed t)
   (al-controls)
   (should (equal (car sent) '(:job-cancel :channel-id "channel" :subscription-id "route"
                                           :operation-id "test:1" :job-id "abc")))))
;;; controls.el ends here
