VOC=voc
VOCFLAGS=-f
VOCMAIN=-m

# voc builds in voc-build/, where the sources it needs are symlinked: voc
# has no option for where its output goes, and writes each module's .sym,
# .c, .h and .o, and the programs, in the directory it runs in.  Keeping
# them out of the sources keeps them apart from poc's, in poc-build/ (see
# pocGNUmakefile).
BUILDDIR = voc-build

# Modules shared between repos, such as ArgParser.Mod, are in the
# directories in VOC_OBERON_MODULES (separated by colons), not here.  make
# finds them through vpath and symlinks them into voc-build/ too, so voc
# builds them there, next to the programs that import them.  A .Mod here
# overrides one there.
VOC_OBERON_MODULES ?= /usr/local/sw/versions/oberon/voc/include/
vpath %.Mod $(VOC_OBERON_MODULES)

# make install copies Ropes.Mod to the first directory in VOC_OBERON_MODULES, so
# other repos can use it the same way.
INSTALLDIR = $(firstword $(subst :, ,$(VOC_OBERON_MODULES)))
MODULES = Ropes.Mod

# Only the programs need ArgParser, and Err, which ArgParser uses and the
# ArgParser repo installs with it, so clean, install and uninstall don't
# check for them.
SHARED_MODULES = ArgParser.Mod Err.Mod
ifneq ($(if $(MAKECMDGOALS),$(filter-out clean install uninstall,$(MAKECMDGOALS)),all),)
$(foreach m,$(SHARED_MODULES),$(if $(wildcard $(addsuffix /$(m),$(subst :, ,$(VOC_OBERON_MODULES)))),,$(error $(m) is not in VOC_OBERON_MODULES ($(VOC_OBERON_MODULES)); run make install in ~/Repos/Oberon/ArgParser)))
endif

PROGRAMS=RopeTool RopeTest

.PHONY: all clean test test-verbose install uninstall

# Keep the symlinks to the sources instead of deleting them as intermediates.
.SECONDARY:

all: $(addprefix $(BUILDDIR)/,$(PROGRAMS))

$(BUILDDIR):
	mkdir -p $@

$(BUILDDIR)/%.Mod: %.Mod | $(BUILDDIR)
	ln -sf $(abspath $<) $@

# RopeTool imports ArgParser, so it needs its symbol file (built along with
# ArgParser.o) and is rebuilt when it changes.
$(BUILDDIR)/RopeTool: $(BUILDDIR)/ArgParser.o

# ArgParser writes its errors to standard error with Err.
$(BUILDDIR)/ArgParser.o: $(BUILDDIR)/Err.o

# RopeTool and RopeTest both import Ropes, so they need its symbol file too.
$(BUILDDIR)/RopeTool $(BUILDDIR)/RopeTest: $(BUILDDIR)/Ropes.o


$(BUILDDIR)/%: $(BUILDDIR)/%.Mod
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) $(VOCMAIN) $*.Mod

$(BUILDDIR)/%.o: $(BUILDDIR)/%.Mod
	cd $(BUILDDIR) && $(VOC) $(VOCFLAGS) -s $*.Mod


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
