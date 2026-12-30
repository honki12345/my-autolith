;;;; Autolith image reconstruction script
;;;; Commit b76df548-ec7c-47a7-83b0-745efe093e78: Use 872k Codex window for ChatGPT GPT-6.3 Astra

(in-package #:autolith)

;;;; Mutation 49b71951-ca65-4a5a-84ea-0bfb43db9a3b: (defun autolith::provider-codex-context-window-for)

(self-replay-definition "AUTOLITH" "(defun provider-codex-context-window-for (model &key provider)
  \"Use the local Codex catalog maximum for GPT-6.3 Astra, otherwise the built-in default.\"
  (multiple-value-bind (identifier registration)
      (provider--resolve-model-metadata model :provider provider)
    (when (and registration
               (eq (provider-registration-source registration) :builtin)
               (equal (provider-registration-name registration) \"chatgpt\"))
      (if (equal identifier \"gpt-6.3-astra\")
          872000
          (getf (find identifier *codex-models*
                      :key (lambda (spec) (getf spec :name)) :test #'string=)
                :context-window)))))"
 :tracked "(defun provider-codex-context-window-for (model &key provider)
  \"Return Codex's default window for a known built-in ChatGPT MODEL, or NIL.\"
  (multiple-value-bind (identifier registration)
      (provider--resolve-model-metadata model :provider provider)
    (when (and registration
               (eq (provider-registration-source registration) ':builtin)
               (equal (provider-registration-name registration) \"chatgpt\"))
      (getf (find identifier *codex-models*
                  :key (lambda (spec) (getf spec :name)) :test #'string=)
            :context-window))))")
