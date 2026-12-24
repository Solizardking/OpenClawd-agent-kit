# OpenClawd Agent Kit — Crust safety core shortcuts
#
#   make prove     # prove the four safety programs, refresh receipts
#   make controls  # run both negative controls (both must be REFUSED)
#   make check     # prove + controls
#
# The prover is the Crust toolchain from a Crust checkout
# (https://github.com/Solizardking/Crust). Point CRUST_DIR at it;
# Z3 must be importable by $(PYTHON) (the Crust guide covers setup).

CRUST_DIR ?= $(HOME)/.openclawd/crust
PYTHON    ?= python3

PROGRAMS  := jev_gate spend_policy signer_policy guardian
CONTROLS  := jev_gate_bypass spend_cap_overflow

.PHONY: prove controls check
prove:
	@for p in $(PROGRAMS); do \
		echo "== $$p"; \
		(cd $(CRUST_DIR) && $(PYTHON) -m crustcli program \
			$(CURDIR)/programs/$$p.crust \
			--out-dir $(CURDIR)/programs/receipts/$$p) || exit 1; \
	done

controls:
	@for c in $(CONTROLS); do \
		echo "== $$c (must be refused)"; \
		if (cd $(CRUST_DIR) && $(PYTHON) -m crustcli program \
			$(CURDIR)/programs/controls/$$c.crust \
			--out-dir $(CURDIR)/programs/controls/.out-$$c) \
			> $(CURDIR)/programs/controls/$$c.refused.txt 2>&1; then \
			echo "CONTROL FAILED: $$c was PROVED — it must be refused"; \
			rm -rf $(CURDIR)/programs/controls/.out-$$c; exit 1; \
		fi; \
		rm -rf $(CURDIR)/programs/controls/.out-$$c; \
		grep -m1 "NOT PROVED" $(CURDIR)/programs/controls/$$c.refused.txt; \
	done
	@echo "Both controls refused, as required."

check: prove controls
