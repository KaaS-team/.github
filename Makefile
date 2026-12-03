.PHONY: check test docs-check workflows-check

check: docs-check workflows-check test

docs-check:
	scripts/check-docs.sh

workflows-check:
	scripts/check-workflows.sh

test:
	tests/check-docs-test.sh
	tests/check-workflows-test.sh
