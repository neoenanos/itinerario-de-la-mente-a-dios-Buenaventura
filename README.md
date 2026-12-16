# Itinerario de la mente a Dios

San Buenaventura as markdown + pandoc, with the same architecture as the other books of this folder.

Source: `resistematizar/Itinerario de la Mente a Dios/md/`. It was converted once: later edits to it do not reach `chapters/`.

## Build

```
make              # epub, html, pdf, docx, booklet, booklet-crops and cover into build/
make pdf          # only the PDF
make cover SPINE=15mm   # outside cover with the measured spine
make audio-text   # free: the text that would be read aloud, in elevenlabs/text
make audio        # spends ElevenLabs credits (key in elevenlabs/.env.local)
```

- Chapter order: `CHAPTERS` in the `Makefile`. Title, version and fonts: `metadata.yml`.
- Release: pushing a new `version` to `main` on GitHub builds and publishes it (`.github/workflows/release.yml`).
- Indents: `::: indent-4`, `::: right-indent-4`, `[]{.inline-indent-4}`. A quote inside a quote is its attribution and goes to the right.
- Needs pandoc 3.9, lualatex, pdfbook2, pdfjam, poppler-utils and the fonts in `templates/fonts/` installed.

## From the source

- The words are exactly those of the source, typos included.
- The three `%%` lines at the top are now title, subtitle and author in `metadata.yml`.
