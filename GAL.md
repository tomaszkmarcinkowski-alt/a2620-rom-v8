# A2620 U305 high-memory modification

Dave Haynie's published [Official A2620 Memory Relocation Hack](https://www.devili.iki.fi/mirrors/haynie/cpumods/a2620/docs/highmem.txt) (May 28, 1989) documents the modified address decoding equations, for the 20L8B target.

- [Dave Haynie Archives: A2620 PAL source directory](https://www.devili.iki.fi/mirrors/haynie/cpumods/a2620/pals/)
- [AmigaWiki GAL/PAL downloads](https://www.amigawiki.de/doku.php?id=de:parts:pld_download#a2620), section A2620, modified U305 entry `390291-01a` (not the stock `390290-01`).
- [Upstream archive linked by that exact table entry](https://www.amigawiki.de/lib/exe/fetch.php?media=de%3Aparts%3Aa2620-u301a.zip). Despite the URL's filename, the table identifies it as U305; inspect the archive and confirm its contents and target device before programming. Do not flash by filename alone.

The archive is available publicly, but its copyright ownership and redistribution permission are not explicitly established in the Haynie archive. Consequently this project links the original sources rather than bundling copies of third-party fusemaps. A published archive is not the same thing as a permission to redistribute it.

The modified U305 design keeps normal Zorro II placement with J303 (NORAM) open and relocates local memory at `$01000000` with J303 closed. A2620 2 MiB range ends at `$011FFFFF`, 4 MiB at `$013FFFFF`. The specific replacement GAL/PAL device and speed must match the selected fusemap and board; do not program a GAL of a different device family based on this documentation alone. No U304 change is required for this firmware, and the A2630 U305 is electrically different.

Optional retrieval helper: `python tools/fetch_gal.py` downloads directly from the documented upstream URL, prints the observed SHA-256 and lists file names without extracting or programming them. The helper accepts `--sha256` for an independently obtained trusted checksum; no such authoritative checksum was published in the cited archive, so this project does not fabricate one. A hash printed by the download itself is not independent authenticity verification.
