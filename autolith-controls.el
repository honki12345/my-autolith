;;; autolith-controls.el --- Channel jobs and settings -*- lexical-binding: t; -*-
(require 'autolith-transport)
(defvar al-current)
(defvar al-route)
(declare-function al-buffer "autolith" (id))

(defconst al-controls--names
  '(("model" . "모델") ("reasoning-effort" . "추론 강도")
    ("permission-mode" . "저장된 명령 권한")))

(defun al-controls--target ()
  (let* ((id al-current) (buf (and id (get-buffer (al-buffer id))))
         (route (and buf (buffer-local-value 'al-route buf))))
    (unless (and al-session route) (user-error "먼저 채널에 연결해 줘"))
    (list id route al-session)))

(defun al-controls--call (target method &rest args)
  ;; Wait outside the process filter so C-g can dismiss the picker normally.
  (unless (equal target (al-controls--target))
    (user-error "연결이나 채널이 바뀌었어. 다시 선택해 줘"))
  (let ((write (memq method '(:set-setting :job-cancel :cancel-input :submit)))
        (proc al-process) done reply fault)
    (al-call method (append (list :channel-id (car target) :subscription-id (cadr target))
                            (when write (list :operation-id (al-operation))) args)
             (lambda (r) (setq reply r done t))
             (lambda (e) (setq fault e done t)))
    (with-timeout (8 nil)
      (while (and (not done) (process-live-p proc)) (accept-process-output proc 0.1)))
    (unless done
      (user-error (if write "응답이 없어. 재시도 전에 변경 결과를 조회해 줘" "조회 시간 초과")))
    (when fault (user-error "%s" (plist-get fault :message)))
    reply))

(defun al-controls--field (row key)
  ;; Optional v2 extensions may be opaque strings in the wire decoder.
  (if (plist-member row key) (plist-get row key)
    (plist-get row (symbol-name key) #'equal)))

(defun al-controls--setting (target row)
  (let* ((id (car target)) (name (plist-get row :name))
         (title (cdr (assoc name al-controls--names)))
         (options (al-controls--field row :options))
         (current (al-controls--field row :value)) (rev (plist-get row :revision)))
    (unless (and title rev (eq t (al-controls--field row :adjustable-p))
                 (consp options) (cl-every #'stringp options))
      (user-error "%s" (or (al-controls--field row :reason) "읽기 전용 설정이야")))
    (let ((value (completing-read (format "%s · %s (%s): " id title (or current "미지정"))
                                  options nil t)))
      (when (and (member value options) (not (equal value current))
                 (yes-or-no-p (format "%s · %s: %s → %s 저장할까? " id title
                                      (or current "미지정") value)))
        (al-controls--call target :set-setting :name name :value value :revision rev)
        (message "%s · %s 저장 요청 처리됨" id title)))))

(defun al-controls--jobs (target)
  (let (cursor rows done)
    (while (not done)
      (let* ((page (apply #'al-controls--call target :jobs :limit 64
                          (when cursor (list :cursor cursor))))
             (next (plist-get page :next-cursor)))
        (dolist (job (al-controls--field page :items))
          (let* ((state (format "%s" (plist-get job :state)))
                 (status (pcase state
                           (":running" "실행 중") (":queued" "대기 중")
                           (":completed" "완료") (":failed" "실패")
                           ((or ":cancelled" ":canceled") "취소됨")
                           (_ (string-remove-prefix ":" state)))))
            (push (cons (format "%s   %s   %s" status (plist-get job :role)
                                (plist-get job :id)) job) rows)))
        (setq done (not next))
        (when (and next (or (not (integerp next)) (<= next (or cursor 0))))
          (user-error "작업 목록의 다음 위치를 확인할 수 없어"))
        (setq cursor next)))
    (unless rows (user-error "이 채널에는 작업이 없어"))
    (let* ((entry (completing-read (format "%s · 작업 선택 (취소 전 확인): " (car target)) rows nil t))
           (job (cdr (assoc entry rows))) (id (plist-get job :id)))
      (cond ((not id) nil)
            ((member (format "%s" (plist-get job :state))
                     '(":completed" ":failed" ":cancelled" ":canceled"))
             (message "%s" entry))
            ((yes-or-no-p (format "%s · %s 작업을 취소할까? " (car target) entry))
             (al-controls--call target :job-cancel :job-id id)
             (message "%s 취소 요청 처리됨" id))))))

;;;###autoload
(defun al-controls ()
  "Inspect jobs and change settings on the current channel."
  (interactive)
  (let* ((target (al-controls--target))
         (items (al-controls--field (al-controls--call target :settings) :items))
         (choices (cons '("작업 목록 및 취소" . jobs)
                        (cl-loop for (name . label) in al-controls--names
                                 for row = (cl-find name items :test #'equal
                                                    :key (lambda (r) (plist-get r :name)))
                                 when row collect
                                 (cons (format "%s   %s" label (or (al-controls--field row :value)
                                                                    "미지정")) row))))
         (key (completing-read (format "%s · 채널 관리: " (car target)) choices nil t))
         (choice (cdr (assoc key choices))))
    (cond ((eq choice 'jobs) (al-controls--jobs target))
          (choice (al-controls--setting target choice)))))

(provide 'autolith-controls)
;;; autolith-controls.el ends here
