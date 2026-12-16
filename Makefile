.PHONY: build debug test run install uninstall dist package strings clean

build:          ## Build build/Fasol.app (release)
	./scripts/build.sh

debug:          ## Debug build
	CONFIG=debug ./scripts/build.sh

test:           ## Run the unit tests
	swift test

run: build      ## Build and run from the build/ folder
	-pkill -x Fasol; sleep 0.3
	open build/Fasol.app

install:        ## Build, install into ~/Applications and launch
	./scripts/install.sh

uninstall:      ## Remove the app (your progress is kept)
	./scripts/uninstall.sh

dist: package   ## Alias for `make package`

package:        ## Build release packages (ZIP + DMG) into build/dist/
	./scripts/package.sh

strings:        ## Regenerate the English strings template and check every translation
	python3 scripts/strings.py

clean:
	rm -rf .build build
