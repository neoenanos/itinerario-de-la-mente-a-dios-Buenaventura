####################################################################################################
# Configuration
####################################################################################################

# Build configuration


OUTPUT_FILENAME := itinerario_de_la_mente_a_dios
COVER_IMAGE = images/cover.jpg

CHAPTERS += $(addprefix ./chapters/,\
 01_PRÓLOGO_DEL_ITINERARIO_DEL_ALMA_A_DIOS.md \
 02_ESPECULACIÓN_DEL_POBRE_EN_EL_DESIERTO.md \
 03_CAPÍTULO_PRIMERO.md \
 04_CAPITULO_II.md \
 05_CAPITULO_III.md \
 06_CAPÍTULO_IV.md \
 07_CAPITULO_V.md \
 08_CAPITULO_VI.md \
 09_CAPÍTULO_VII.md \
)

BUILD = build
MAKEFILE = Makefile
METADATA = metadata.yml

BOOKLET_SIGNATURE = 28

BLANK_TEMPLATE = templates/blank-empty.tex
BLANK_PDF = $(BUILD)/pdf/blank-pages.pdf
BOOKLET_OUTPUT = $(BUILD)/pdf/$(OUTPUT_FILENAME)-book.pdf
BOOKLET_PDF = $(BUILD)/pdf/$(OUTPUT_FILENAME)-booklet.pdf

TOC = --toc --toc-depth 2
METADATA_ARGS = --metadata-file $(METADATA)
IMAGES = $(shell find images -type f)
TEMPLATES = $(shell find templates/ filters/ -type f)
MATH_FORMULAS = --mathml

# Debugging
QUIET = @
DEBUG_ARGS = # --verbose

# Chapters content
CONTENT = $(QUIET)awk 'FNR==1 && NR!=1 {print "\n\n"}{print}' $(CHAPTERS)
CONTENT_FILTERS = tee # Use this to add sed filters or other piped commands

# Pandoc filtes - uncomment the following variable to enable cross references filter. For more
# information, check the "Cross references" section on the README.md file.

# FILTER_ARGS = --filter pandoc-crossref

# Per-format include fragments (use format-appropriate raw snippets)
COMPILE_DATE = $(shell date +"%Y-%m-%d")
DATE_METADATA = --metadata=date:$(COMPILE_DATE)

# Combined arguments

ARGS = $(TOC) $(MATH_FORMULAS) $(METADATA_ARGS) $(DATE_METADATA) $(FILTER_ARGS) $(DEBUG_ARGS)
	
# -smart: quotes, dashes and dots stay exactly as typed in the chapters
PANDOC_COMMAND = pandoc --lua-filter=filters/indents.lua --from markdown-smart --lua-filter=filters/layout.lua --lua-filter=filters/center.lua --lua-filter=filters/verse-sections.lua

# Per-format options

DOCX_ARGS = --standalone --reference-doc templates/docx.docx
EPUB_ARGS = --template templates/epub.html $(addprefix --epub-cover-image=,$(wildcard $(COVER_IMAGE))) --css=templates/style.css --include-before=templates/colophon.html
HTML_ARGS = --template templates/html.html --standalone --to html5
PDF_ARGS = --to latex-smart --pdf-engine lualatex --template templates/pdf.tex
BOOKLET_ARGS = --variable booklet=true

# Per-format file dependencies

BASE_DEPENDENCIES = $(MAKEFILE) $(CHAPTERS) $(METADATA) $(IMAGES) $(TEMPLATES)
DOCX_DEPENDENCIES = $(BASE_DEPENDENCIES)
EPUB_DEPENDENCIES = $(BASE_DEPENDENCIES)
HTML_DEPENDENCIES = $(BASE_DEPENDENCIES)
PDF_DEPENDENCIES = $(BASE_DEPENDENCIES)
BOOKLET_DEPENDENCIES = $(BASE_DEPENDENCIES) $(BLANK_PDF)

MKDIR_CMD = $(QUIET)mkdir -p
RMDIR_CMD = rm -r
COPY_CMD = cp --parent
ECHO_BUILDING = @echo "building $@..."
ECHO_BUILT = @echo "$@ was built"

####################################################################################################
# Basic actions
####################################################################################################

.PHONY: all book clean clean-tmp epub html pdf docx booklet blank-pdf

all:	book

book:	epub html blank-pdf pdf docx booklet booklet-crops cover clean-tmp

clean:
	$(RMDIR_CMD) $(BUILD)

clean-tmp:
	rm -f $(BUILD)/pdf/$(OUTPUT_FILENAME)-with-blank.pdf $(BLANK_PDF) $(BOOKLET_PDF) $(BUILD)/pdf/blank-pages.aux $(BUILD)/pdf/blank-pages.log $(BUILD)/pdf/blank-pages.out

####################################################################################################
# File builders
####################################################################################################

epub:	$(BUILD)/epub/$(OUTPUT_FILENAME).epub

html:	$(BUILD)/html/$(OUTPUT_FILENAME).html

pdf:	$(BUILD)/pdf/$(OUTPUT_FILENAME).pdf

docx:	$(BUILD)/docx/$(OUTPUT_FILENAME).docx

booklet: $(BOOKLET_OUTPUT)

blank-pdf: $(BLANK_PDF)

$(BUILD)/epub/$(OUTPUT_FILENAME).epub:	$(EPUB_DEPENDENCIES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/epub
	$(CONTENT) | $(CONTENT_FILTERS) | $(PANDOC_COMMAND) $(ARGS) $(EPUB_ARGS) -o $@
	$(ECHO_BUILT)

$(BUILD)/html/$(OUTPUT_FILENAME).html:	$(HTML_DEPENDENCIES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/html
	$(CONTENT) | $(CONTENT_FILTERS) | $(PANDOC_COMMAND) $(ARGS) $(HTML_ARGS) -o $@
	$(QUIET)$(COPY_CMD) $(IMAGES) $(BUILD)/html/
	$(ECHO_BUILT)

$(BUILD)/pdf/$(OUTPUT_FILENAME).pdf:	$(PDF_DEPENDENCIES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/pdf
	$(CONTENT) | $(CONTENT_FILTERS) | $(PANDOC_COMMAND) $(ARGS) $(PDF_ARGS) -o $@
	$(ECHO_BUILT)

# Same content, but with the blank pages the booklet needs (cover + tail)
$(BOOKLET_PDF): $(PDF_DEPENDENCIES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/pdf
	$(CONTENT) | $(CONTENT_FILTERS) | $(PANDOC_COMMAND) $(ARGS) $(BOOKLET_ARGS) $(PDF_ARGS) -o $@
	$(ECHO_BUILT)

$(BUILD)/docx/$(OUTPUT_FILENAME).docx:	$(DOCX_DEPENDENCIES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/docx
	$(CONTENT) | $(CONTENT_FILTERS) | $(PANDOC_COMMAND) $(ARGS) $(DOCX_ARGS) -o $@
	$(ECHO_BUILT)

$(BOOKLET_OUTPUT): $(BOOKLET_DEPENDENCIES) $(BOOKLET_PDF)
	$(ECHO_BUILDING)
	pdfunite $(BLANK_PDF) $(BOOKLET_PDF) $(BUILD)/pdf/$(OUTPUT_FILENAME)-with-blank.pdf
	pdfbook2 \
		--signature $(BOOKLET_SIGNATURE) \
		--paper=letterpaper \
		--no-crop \
		$(BUILD)/pdf/$(OUTPUT_FILENAME)-with-blank.pdf
	mv $(BUILD)/pdf/$(OUTPUT_FILENAME)-with-blank-book.pdf $@
	$(ECHO_BUILT)

$(BLANK_PDF): $(BLANK_TEMPLATE) $(TEMPLATES)
	$(ECHO_BUILDING)
	$(MKDIR_CMD) $(BUILD)/pdf
	lualatex -interaction=batchmode -output-directory=$(BUILD)/pdf -jobname=blank-pages $(BLANK_TEMPLATE)
	$(ECHO_BUILT)

include extras.mk
