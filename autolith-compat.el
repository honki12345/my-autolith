;;; autolith-compat.el --- Local protocol v2 contract -*- lexical-binding: t; -*-
(require 'cl-lib)

(defconst al-supported-versions '(2))
(defconst al-required-methods
  '(:catalogue :open :subscribe :unsubscribe :history :submit :interrupt-turn))

(defconst al--wire-keywords
  (let ((table (make-hash-table :test #'equal)))
    ;; Do not depend on keywords interned by Doom, other packages or tests.
    ;; Extension keys such as ":methods" and ":author" are strings.
    (dolist (key (append al-required-methods
                        '(:hello :endpoint :host :port :pid :version :versions :server-id
                          :capabilities :operation-scope :operation-counter :operation-id
                          :reply :event :id :error :message :result :topic :topics :data
                          :world-changed :work-finished :detach :subscription-ready
                          :subscription-id :incarnation :snapshot :transcript :streams
                          :revision :topology-revision :next-offset :offset :limit :stale-p
                          :runtime-p :new-p :channel :channel-id :home :workspace :directory
                          :conversation-title :path :cwd :records :more-p :next-cursor :before
                          :durable :volatile :remove-ids :op :append :text :time :role :user
                          :start :end :cursor :format :tool-call
                          :kind :input :output :tool-result :label :name :status :ok :queued
                          :pending-delivery :steer-p :turn-token :state :active :idle
                          :usage :context-used :context-limit :job-live-count :queued-input-count
                          :agent-name :model :permission-mode :activity :activities :plan
                          :step :steps :title :description :type)))
      (puthash (symbol-name key) key table))
    table))

(define-error 'al-incompatible "Autolith 호환성 오류")

(defun al-check-hello (session expected-id)
  "Validate SESSION against the local endpoint's EXPECTED-ID before use."
  (unless (proper-list-p session)
    (signal 'al-incompatible '("hello 응답 형식 오류")))
  (let ((version (plist-get session :version))
        (methods (plist-get session ":methods" #'equal)))
    (unless (memq version al-supported-versions)
      (signal 'al-incompatible
              (list (format "클라이언트는 v2만 지원해. 서버 응답: %S" version))))
    (unless (and (stringp expected-id) (> (length expected-id) 0)
                 (equal (plist-get session :server-id) expected-id))
      (signal 'al-incompatible '("World ID 불일치. 다시 연결해 줘")))
    (unless (proper-list-p methods)
      (signal 'al-incompatible '("서버 methods 형식 오류")))
    (let ((missing (cl-set-difference al-required-methods methods)))
      (when missing
        (signal 'al-incompatible
                (list (format "서버에 필수 메서드가 없어: %S" missing))))))
  session)

(provide 'autolith-compat)
;;; autolith-compat.el ends here
