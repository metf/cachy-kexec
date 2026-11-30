PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
SCRIPT := cachy-kexec

.PHONY: install uninstall lint

install:
	install -Dm755 $(SCRIPT) $(DESTDIR)$(BINDIR)/$(SCRIPT)

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/$(SCRIPT)

lint:
	shellcheck $(SCRIPT)
