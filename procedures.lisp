;;;; Portable helpers adapted from local Autolith workspace procedures.
(defpackage #:my-autolith
  (:use #:cl)
  (:export #:loop-child-cleanup-plan #:loop-review-decision #:tui-sidebar-layout))
(in-package #:my-autolith)

(defun loop-child-cleanup-plan (&key children journal-complete-p)
  "Plan cleanup from fresh (name status) pairs without removing children."
  (unless (and (consp children)
               (every (lambda (entry) (typep entry '(cons string (cons symbol null)))) children))
    (error "Expected child name/status pairs."))
  (let ((pending (remove :idle children :key #'second)))
    (cond ((not journal-complete-p) (list :hold :collect-and-record-results))
          (pending (list :hold pending :next :wait-and-recheck))
          (t (list :tool "child.remove" :children (mapcar #'first children)
                   :on-busy :refresh-status-and-wait)))))

(defun loop-review-decision (&key round target verify review)
  "Compare verification and review for one revision. :pass is not merge authorization."
  (flet ((valid-report-p (x)
           (and (typep x '(cons string (cons (member :pass :fix :blocked) null)))
                (string= (first x) target))))
    (cond ((not (and (typep round '(integer 1 *)) (stringp target) (plusp (length target))
                     (valid-report-p verify) (valid-report-p review))) :wait)
          ((or (eq (second verify) :blocked) (eq (second review) :blocked)) :blocked)
          ((and (eq (second verify) :pass) (eq (second review) :pass)) :pass)
          ((< round 3) :fix)
          ((= round 3) :ask)
          (t :stop))))

(defun tui-sidebar-layout (&key columns)
  "Predict the requested Autolith 0.81.2 sidebar layout."
  (check-type columns (integer 1 *))
  (if (< columns 90)
      (list :mode :fullscreen-drawer :toggle "Ctrl-S")
      (list :mode :beside-channel :width (max 24 (round (* columns 22/100))))))
