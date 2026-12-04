DEST ?= platform=iOS Simulator,name=iPhone 16

.PHONY: project test clean

project:
	@command -v xcodegen >/dev/null || brew install xcodegen
	xcodegen generate

test: project
	xcodebuild test -scheme Unlockle -destination '$(DEST)'

clean:
	rm -rf Unlockle.xcodeproj DerivedData build
