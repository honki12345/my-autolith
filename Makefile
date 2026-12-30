EMACS ?= emacs
BATCH = $(EMACS) -Q --batch -L . -l autolith
.PHONY: test live check
test:
	$(BATCH) -l tests/client.el -l tests/wire.el -l tests/navigation.el -l tests/controls.el -l tests/queue.el -f ert-run-tests-batch-and-exit
live:
	$(BATCH) -l tests/live.el
check: test live
