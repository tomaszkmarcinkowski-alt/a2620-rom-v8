# A2620 ROM V8

A firmware upgrade for the Commodore A2620 68020 accelerator. It pairs Dave Haynie's high-memory U305 modification with an updated card boot menu.

![A2620 V8 boot menu](A2620-RC8-highmem-ROM-fixture.png)

*RC8 ROM-rendered menu in a modeled modified-U305 high-memory fixture (not a physical-machine/WinUAE high-memory capture).*

![A2620 V8 with Zorro II memory](A2620-RC8-normal-WinUAE-crop.png)

*Actual WinUAE 6.0.0 capture, normal 4 MiB Zorro II configuration (guest display crop).*

## What changed since V7

- Automatically registers the card's relocated 2 or 4 MiB of FastRAM at `$01000000` after AutoConfig, without modifying motherboard Kickstart or adding a command to Startup-Sequence. The range is registered as public FastRAM, not 24-bit DMA memory.
- Retains normal Zorro II memory operation when the NORAM jumper is open.
- Replaces the original CPU-selection display with a classic AmigaOS 2.x-style screen, with hardware mouse pointer, cycle gadget and separate Boot button.
- Reports CPU, MMU, FPU, Kickstart version, CPU card ROM version, local FastRAM size, exact address range and Zorro II/non-Zorro II location. MMU/FPU detection is performed only in the explicit menu.
- Bounds the original monitor's memory discovery on the modified board instead of probing unknown high address ranges.
- Preserves the original 68000/accelerator selection and UNIX route; fits in the lower half of the two EPROMs.

## Hardware requirements

A2620 with **Dave Haynie's modified U305** and original U304. With NORAM (J303) closed, the modified U305 maps 2 or 4 MiB of local FastRAM above 16 MiB. **Do not use the NORAM-closed mode with the stock U305**: the ROM cannot reliably distinguish that configuration in software. Relocated local RAM above 16 MiB is not accessible to 24-bit Zorro II DMA. This matters when using DMA-capable SCSI controllers: transfers must use DMA-accessible memory (or bounce buffers provided by a compatible driver), not the relocated RAM directly. Programmed-I/O (PIO) IDE controllers do not use DMA, so their disk transfers are unaffected by this addressing restriction. Leave other jumpers unchanged.

The A2630 shares the Commodore V7 ROM, so compatibility of its ordinary boot/menu path is expected and has been exercised in emulation, but not certified on a physical A2630. Apart from the improved menu the upgrade brings less benefit on A2630: its memory is not readily relocated with the A2620 PAL modification. Never install an A2620 U305 image in an A2630.

## Build and install

The release is a patch/build kit; it does not redistribute Commodore V7, Kickstart or the operating system pointer bitmap. Supply your legally obtained V7 ROM dump and extract the original OS 2.x default pointer locally.

1. Copy the included `tools/PointerDump` onto an Amiga running an authorized AmigaOS 2.x installation. In Shell, run `PointerDump >RAM:pointer.txt`; transfer the resulting text file to your build computer. (The helper only reads default preferences.)
2. With Python 3 installed, run either:

   ```sh
   python build.py --v7 V7.rom --pointer pointer.txt --output output
   ```

   or, using your own EPROM reads:

   ```sh
   python build.py --odd 390282-07.bin --even 390283-07.bin --pointer pointer.txt --output output
   ```

   The exact authorized V7 combined image must be 65,536 bytes, SHA-1 `41f518cb41c1dc1fcc63638320676af54969010c`. Wrong inputs are rejected rather than guessed. The builder checks the exact qualified pointer matrix, lower-half layout, reconstructed monitor, and final ROM SHA-256.

3. The output contains two 32,768-byte programming files: **U4 ODD (390282-08)** and **U5 EVEN (390283-08)**, plus a 65,536-byte combined emulator image. Program verified compatible EPROMs in the correct sockets. Preserve your known-good V7 pair and verify each chip after programming. The combined image's expected SHA-256 is `5337c115c977fff296ead16405e10ab0c5a49f22135f22bffa557866284c51cc`.
4. Cold boot with NORAM open, then cold boot with NORAM closed on the modified U305. Hold only the right mouse button during power-on for the CPU menu. Cycle selects the CPU; Boot starts the selected processor. Do not select motherboard CPU if it is physically missing.

See [GAL/PAL references](GAL.md) for the original U305 modification. No new U304 modification is required.

## Qualification

The underlying high-memory mapping and registration were tested on a physical modified A2620, including the complete 4 MiB range. The latest V8.0 RC8 firmware menu and accelerator handoff were verified in WinUAE with 68020/68881 and 68020/68882 configurations, and its host layout/CPU tests passed. Exact final RC8 physical qualification, external 68851 probing, full 68000 fallback boot and warm reset have not been completed. Use cold power-on tests first. The modeled screenshot illustrates the high-memory range; WinUAE does not model the required modified-U305 RAMSIZ register faithfully.

## Credits and third-party material

Commodore designed the original accelerator and V7 firmware. The original memory relocation design is by Dave Haynie; see the linked archive. The new firmware patch and build tooling are developed by Tomasz “alt_” Marcinkowski's project. The tool uses locally supplied Commodore firmware and OS assets; the build output is not a grant of rights to redistribute those assets. Original hardware and firmware remain the property of their respective rights holders.
