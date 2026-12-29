# Build verification

The public build kit was checked using authorized private input fixtures, which are not part of this package.

- Combined V7 dump + 64-byte locally supplied pointer matrix: exact expected V8.0 RC8 combined and split EPROM SHA-256 values.
- Separate odd/even V7 EPROM dumps + text-format local pointer fixture: byte-identical result.
- Wrong pointer matrix: rejected before writing output.
- Combined generated ROM compared byte-for-byte with the previously qualified local RC8 label revision.
- Lower/upper ROM boundary and reconstructed monitor checks are enforced internally by the builder.
- The Amiga PointerDump utility was compiled for MC68000. It calls GetDefPrefs and does not modify preferences. The extraction approach was tested earlier on a native WinUAE AmigaOS 2.x fixture; this release build of the utility was cross-compiled but not rerun on WinUAE.

Firmware qualification limits are described in the README.
