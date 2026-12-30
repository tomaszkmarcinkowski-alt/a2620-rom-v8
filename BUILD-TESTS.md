# V8.0 RC9 build verification

- Python-only reconstruction from the exact V7 ROM and independently supplied OS2.x pointer yields the tested combined image SHA-256 `08881b696e3926a47ef43c938cbcdc090e67d32034f88e0d593e5a9a9b25dd08`.
- Both 32 KiB EPROM files recombine byte-for-byte; the upper half of the 64 KiB combined image is FF. The decoder reconstructs the monitor and checks bounds/checksum; 34 bytes remain in its lower half.
- Integrated host verification and 10 emulator configurations passed, including original 1.3 and modern Kickstarts. Physical operation with Kickstart 1.3 and 3.2 confirmed by the project owner. Emulator-only high-memory override ROMs are excluded.
- No Commodore ROM, operating system pointer bitmap or generated firmware image is included.
