VOC=voc
VOCFLAGS=-f
VOCMAIN=-m

# voc writes everything it builds - each module's .sym, .c, .h and .o, and
# the programs - in the current directory, and has no option for another,
# so it runs in BUILDDIR, given each source by its absolute path, as in
# ArgParser and oberon-tools.  That keeps it all out of the sources and
# apart from poc's, in poc-build/ (see pocGNUmakefile).
BUILDDIR = voc-build

# Modules shared between repos, such as ArgParser.Mod, are in the
# directories in VOC_OBERON_MODULES (separated by colons), not here.  make
# finds them through vpath, and voc builds them in BUILDDIR, next to the
# programs that import them.  A .Mod here overrides one there.
VOC_OBERON_MODULES ?= $(HOME)/.local/lib/voc/include
vpath %.Mod $(VOC_OBERON_MODULES)

# make install copies Ropes.Mod and RopeTables.Mod to the first directory in
# VOC_OBERON_MODULES, so other repos can use them the same way.
INSTALLDIR = $(firstword $(subst :, ,$(VOC_OBERON_MODULES)))
MODULES = Ropes.Mod RopeTables.Mod

# Only the programs need ArgParser, and ArgParserHost and Err, which
# ArgParser uses and the ArgParser repo installs with it, so clean, install and uninstall don't
# check for them.
SHARED_MODULES = ArgParser.Mod ArgParserHost.Mod Err.Mod
ifneq ($(if $(MAKECMDGOALS),$(filter-out clean install uninstall,$(MAKECMDGOALS)),all),)
$(foreach m,$(SHARED_MODULES),$(if $(wildcard $(addsuffix /$(m),$(subst :, ,$(VOC_OBERON_MODULES)))),,$(error $(m) is not in VOC_OBERON_MODULES ($(VOC_OBERON_MODULES)); run make install in oberon-argparser)))
endif

PROGRAMS=RopeTool RopeTest RopeTablesTest

.PHONY: all clean test test-verbose install uninstall

all: $(addprefix $(BUILDDIR)/,$(PROGRAMS))

$(BUILDDIR):
	mkdir -p $@

# RopeTool imports ArgParser, so it needs its symbol file (built along with
# ArgParser.o) and is rebuilt when it changes.
$(BUILDDIR)/RopeTool: $(BUILDDIR)/ArgParser.o

# ArgParser writes its errors to standard error with Err, and finds the
# width of the terminal with ArgParserHost.
$(BUILDDIR)/ArgParser.o: $(BUILDDIR)/Err.o $(BUILDDIR)/ArgParserHost.o

# RopeTool and RopeTest both import Ropes, so they need its symbol file too.
$(BUILDDIR)/RopeTool $(BUILDDIR)/RopeTest: $(BUILDDIR)/Ropes.o

# RopeTables imports Ropes, and RopeTablesTest both.
$(BUILDDIR)/RopeTables.o: $(BUILDDIR)/Ropes.o
$(BUILDDIR)/RopeTablesTest: $(BUILDDIR)/RopeTables.o


$(BUILDDIR)/%: %.Mod | $(BUILDDIR)
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) $(VOCMAIN) $(abspath $<)

$(BUILDDIR)/%.o: %.Mod | $(BUILDDIR)
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) -s $(abspath $<)


# Run the fixtures in tests/ against the programs and report how
# many passed and failed.  See tests/run-tests.sh for the fixture format.
test: all
	BINDIR=$(BUILDDIR) ./tests/run-tests.sh

# Like test, but announces each test and its outcome as it goes.
test-verbose: all
	BINDIR=$(BUILDDIR) ./tests/run-tests.sh -v

# Install only a module that compiles.
install: $(addprefix $(BUILDDIR)/,$(MODULES:.Mod=.o))
	install -d $(INSTALLDIR)
	install -m 644 $(MODULES) $(INSTALLDIR)

# Remove what make install copied, and only that.
uninstall:
	rm -f $(addprefix $(INSTALLDIR)/,$(MODULES))

clean:
	-rm -rfv $(BUILDDIR)

# Releases (AGENTS.md, "Making a release"). NEWS.md has a section for each
# VERSION.
VERSION := 0.1.0
DIST_BASE := oberon-ropes
DIST_BUILD := poc-build
DIST_TEST = $(MAKE) --no-print-directory test && $(MAKE) --no-print-directory -f pocGNUmakefile test-poc
DIST_INSTALL :=
include dist.mk
