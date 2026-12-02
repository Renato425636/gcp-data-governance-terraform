DIRS := $(wildcard modules/*) $(wildcard examples/*)

.PHONY: check fmt validate test security

check: fmt validate test

fmt:
	terraform fmt -check -recursive

validate:
	@for d in $(DIRS); do terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; done

test:
	@for d in modules/*; do if [ -d $$d/tests ]; then terraform -chdir=$$d test || exit 1; fi; done

security:
	checkov -d . --framework terraform --quiet --compact --skip-check CKV_TF_1
