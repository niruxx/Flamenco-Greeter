PREFIX    ?= /usr
DESTDIR   ?=
SHARE     := $(DESTDIR)$(PREFIX)/share/flamenco-greeter
BIN       := $(DESTDIR)$(PREFIX)/bin

# Flamenco Shell's QML tree. The greeter links its Commons/, Widgets/, assets/
# and the Time + Weather services so the login screen uses the shell's exact code.
SHELL_DIR ?= $(PREFIX)/share/flamenco-shell/shell
# For `make dev`: a flamenco-shell checkout next to this one.
DEV_SHELL ?= $(abspath $(firstword $(wildcard ../Flamenco/shell ../flamenco-shell/shell)))

SHARED    := Commons Widgets assets Modules/LoginWidgets
SERVICES  := Time Weather WeatherSource LoginLayout

.PHONY: dev unlink install uninstall preview check

# Link the shell's components into ./greeter so it runs from this checkout.
dev:
	@test -f $(DEV_SHELL)/Commons/Theme.qml || { echo "No Flamenco Shell at $(DEV_SHELL); pass DEV_SHELL=/path/to/flamenco-shell/shell"; exit 1; }
	@for d in $(SHARED); do ln -sfn $(DEV_SHELL)/$$d greeter/$$d; done
	@for s in $(SERVICES); do ln -sf $(DEV_SHELL)/Services/$$s.qml greeter/Services/$$s.qml; done
	@echo "Linked greeter/{$(shell echo $(SHARED) | tr ' ' ,)} and Services/{$(shell echo $(SERVICES) | tr ' ' ,)}.qml -> $(DEV_SHELL)"

unlink:
	rm -f $(addprefix greeter/,$(SHARED)) $(foreach s,$(SERVICES),greeter/Services/$(s).qml)

preview: dev
	./bin/flamenco-greeter preview

check:
	python3 -m py_compile bin/flamenco-greeter
	@rm -rf bin/__pycache__
	python3 -m unittest discover -s tools -p 'test_*.py'

install:
	install -Dm644 data/widgets.py $(DESTDIR)$(PREFIX)/lib/flamenco-greeter/widgets.py
	install -Dm644 -t $(DESTDIR)$(PREFIX)/lib/systemd/system data/systemd/flamenco-widgets.socket data/systemd/flamenco-widgets@.service
	install -d $(DESTDIR)$(PREFIX)/lib/systemd/system/sockets.target.wants
	ln -sfn ../flamenco-widgets.socket $(DESTDIR)$(PREFIX)/lib/systemd/system/sockets.target.wants/flamenco-widgets.socket
	install -d $(SHARE)/greeter
	cp -r --no-preserve=ownership greeter/shell.qml greeter/Modules greeter/Services $(SHARE)/greeter/
	rm -f $(foreach s,$(SERVICES),$(SHARE)/greeter/Services/$(s).qml)
	@for d in $(SHARED); do rm -rf $(SHARE)/greeter/$$d; ln -s $(SHELL_DIR)/$$d $(SHARE)/greeter/$$d; done
	@for s in $(SERVICES); do ln -s $(SHELL_DIR)/Services/$$s.qml $(SHARE)/greeter/Services/$$s.qml; done
	find $(SHARE) -type f -exec chmod 644 {} +
	find $(SHARE) -type d -exec chmod 755 {} +
	install -Dm755 bin/flamenco-greeter $(BIN)/flamenco-greeter
	install -Dm644 data/sysusers.conf $(DESTDIR)$(PREFIX)/lib/sysusers.d/flamenco-greeter.conf
	install -Dm644 data/tmpfiles.conf $(DESTDIR)$(PREFIX)/lib/tmpfiles.d/flamenco-greeter.conf
	install -Dm644 data/systemd/flamenco-greeter-sync.service $(DESTDIR)$(PREFIX)/lib/systemd/user/flamenco-greeter-sync.service
	install -Dm644 data/systemd/flamenco-greeter-sync.path $(DESTDIR)$(PREFIX)/lib/systemd/user/flamenco-greeter-sync.path
	install -Dm644 examples/config.toml $(SHARE)/examples/config.toml
	install -Dm644 examples/flamenco-niri.kdl $(SHARE)/examples/flamenco-niri.kdl
	install -Dm644 examples/flamenco-biri.kdl $(SHARE)/examples/flamenco-biri.kdl

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/lib/flamenco-greeter/widgets.py \
	      $(DESTDIR)$(PREFIX)/lib/systemd/system/flamenco-widgets.socket \
	      $(DESTDIR)$(PREFIX)/lib/systemd/system/flamenco-widgets@.service \
	      $(DESTDIR)$(PREFIX)/lib/systemd/system/sockets.target.wants/flamenco-widgets.socket
	rm -rf $(SHARE)
	rm -f $(BIN)/flamenco-greeter \
	      $(DESTDIR)$(PREFIX)/lib/sysusers.d/flamenco-greeter.conf \
	      $(DESTDIR)$(PREFIX)/lib/tmpfiles.d/flamenco-greeter.conf \
	      $(DESTDIR)$(PREFIX)/lib/systemd/user/flamenco-greeter-sync.service \
	      $(DESTDIR)$(PREFIX)/lib/systemd/user/flamenco-greeter-sync.path
