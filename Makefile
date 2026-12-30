.PHONY: check
check:
	conftest verify -p policies -p tests
	python3 -m unittest discover -s tests -v
