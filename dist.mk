# dist.mk - making a release (AGENTS.md, "Making a release").
#
# The same file is in pounicode, pounix, pofonts, polibz and Ropes: change
# them together. The makefile that includes it sets DIST_BASE, the
# library's name; VERSION, the version `make dist` releases; DIST_TEST, the
# commands that test an unpacked tarball; and DIST_INSTALL, empty if make
# distcheck can't install into an empty POCLIBDIR.
#
# make set-version sets the version, here and in NEWS.md. make dist writes
# $(DIST_DIR)/$(DIST_BASE)-$(VERSION).tar.gz, HEAD's
# tracked files with COMMIT, and SHA256SUMS, its sum. The tarball is made
# from HEAD, never the working tree, so that it is what the tag names, and
# the same commit gives the same tarball. make distcheck makes it, then
# tests, installs and uninstalls it unpacked. make dist-sign signs
# SHA256SUMS with gpg, by GPG_KEY's key if it is given.

DIST_NAME := $(DIST_BASE)-$(VERSION)
DIST_DIR := $(DIST_BUILD)/dist
DIST_TARBALL := $(DIST_DIR)/$(DIST_NAME).tar.gz
DISTCHECK_DIR := $(DIST_BUILD)/distcheck
# GNU coreutils' format, which FreeBSD's sha256sum and NetBSD's cksum -a
# sha256 also check
SHA256 ?= sha256sum
DATE ?= $(shell date +%Y-%m-%d)

.PHONY: set-version dist distcheck dist-sign

# make set-version NEW=x.y.z sets VERSION, and gives NEWS.md's section
# headed "(unreleased)" that version and today's date, or DATE's.
set-version:
	@echo '$(NEW)' | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$' || { echo "set-version: give NEW=x.y.z" >&2; exit 1; }
	@grep -Eq '^## .*\(unreleased\)$$|^## $(subst .,\.,$(NEW)) \(' NEWS.md || \
	  { echo "set-version: NEWS.md has no (unreleased) section, and none for $(NEW)" >&2; exit 1; }
	sed -i.bak 's/^\(VERSION *:*= *\).*/\1$(NEW)/' GNUmakefile
	sed -i.bak 's/^## .*(unreleased)$$/## $(NEW) ($(DATE))/' NEWS.md
	rm -f GNUmakefile.bak NEWS.md.bak
	@grep -n '^VERSION' GNUmakefile
	@grep -n '^## $(NEW) ' NEWS.md

dist:
	@git diff --quiet HEAD -- || { echo "dist: the tracked files differ from HEAD; commit first" >&2; exit 1; }
	@git show HEAD:NEWS.md 2>/dev/null | grep -Eq '^## $(subst .,\.,$(VERSION)) \([0-9]{4}-[0-9]{2}-[0-9]{2}\)' || \
	  { echo "dist: HEAD's NEWS.md has no section \"## $(VERSION) (yyyy-mm-dd)\"" >&2; exit 1; }
	@if t=$$(git rev-parse -q --verify 'refs/tags/v$(VERSION)^{commit}'); then \
	  [ "$$t" = "$$(git rev-parse HEAD)" ] || { echo "dist: v$(VERSION) is tagged on another commit" >&2; exit 1; }; \
	fi
	rm -rf $(DIST_DIR)
	mkdir -p $(DIST_DIR)
	@# git's modes and the commit's time (git 2.40's virtual files)
	git -c tar.umask=022 archive --prefix=$(DIST_NAME)/ \
	  --add-virtual-file=$(DIST_NAME)/COMMIT:"$$(git rev-parse HEAD)" HEAD \
	  | gzip -9n > $(DIST_TARBALL)
	cd $(DIST_DIR) && $(SHA256) $(DIST_NAME).tar.gz > SHA256SUMS
	@cat $(DIST_DIR)/SHA256SUMS

distcheck: dist
	rm -rf $(DISTCHECK_DIR)
	mkdir -p $(DISTCHECK_DIR)/lib
	gzip -dc $(DIST_TARBALL) | tar -xf - -C $(DISTCHECK_DIR)
	cd $(DISTCHECK_DIR)/$(DIST_NAME) && $(DIST_TEST)
ifneq ($(DIST_INSTALL),)
	cd $(DISTCHECK_DIR)/$(DIST_NAME) && \
	  $(MAKE) --no-print-directory install POCLIBDIR=$(CURDIR)/$(DISTCHECK_DIR)/lib >/dev/null
	@[ -n "$$(find $(DISTCHECK_DIR)/lib -name '$(DIST_BASE).library')" ] || \
	  { echo "distcheck: install put no $(DIST_BASE).library in POCLIBDIR" >&2; exit 1; }
	cd $(DISTCHECK_DIR)/$(DIST_NAME) && \
	  $(MAKE) --no-print-directory uninstall POCLIBDIR=$(CURDIR)/$(DISTCHECK_DIR)/lib >/dev/null
	@[ ! -d $(DISTCHECK_DIR)/lib ] || [ -z "$$(find $(DISTCHECK_DIR)/lib ! -type d)" ] || \
	  { echo "distcheck: uninstall left:" >&2; find $(DISTCHECK_DIR)/lib ! -type d >&2; exit 1; }
endif
	rm -rf $(DISTCHECK_DIR)
	@echo "distcheck: $(DIST_NAME).tar.gz passes"

dist-sign:
	@[ -f $(DIST_DIR)/SHA256SUMS ] || { echo "dist-sign: no $(DIST_DIR)/SHA256SUMS; make dist first" >&2; exit 1; }
	cd $(DIST_DIR) && $(SHA256) -c SHA256SUMS
	rm -f $(DIST_DIR)/SHA256SUMS.asc
	gpg --armor --detach-sign $(if $(GPG_KEY),--local-user $(GPG_KEY)) \
	  --output $(DIST_DIR)/SHA256SUMS.asc $(DIST_DIR)/SHA256SUMS
	gpg --verify $(DIST_DIR)/SHA256SUMS.asc $(DIST_DIR)/SHA256SUMS
