APP_NAME = ListOSWindows
VERSION = 0.1.0

.PHONY: all build clean run release addbin procargs

all: build

build:
	swift build

release:
	swift build -c release
	@cp -v ./.build/release/$(APP_NAME) ./$(APP_NAME)
	@cp -v ./.build/release/$(APP_NAME) ~/.bin/compiled/$(APP_NAME)

addbin:
	@cp -v ./.build/release/$(APP_NAME) ~/.bin/compiled/$(APP_NAME)

procargs:
	gcc --std=c99 -o ./procargs ./procargs.c

clean:
	swift package clean
	rm -rf .build

run: build
	swift run $(APP_NAME)
