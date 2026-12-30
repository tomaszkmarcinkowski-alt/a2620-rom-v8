/* V8.0 RC9 menu-only diagnostics, called after original button drawing.
 * Original monitor state/table/framebuffer copied/decompressed in Chip.
 * Read-only metadata; writes only reserved text rows of menu framebuffer.
 */
        .text
        .even
        .globl _menu_info
_menu_info:
        move.w  %sr,-(%sp)
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        bsr.w   _ui_setup             /* menu-only Early Startup display */
        moveq   #18,%d0
        move.l  0x69a78,%d3
        lea     cpu_unknown(%pc),%a0
        cmpi.l  #2,%d3
        bne.s   check030
        lea     cpu020(%pc),%a0
        bra.s   cpu_draw
check030:
        cmpi.l  #3,%d3
        bne.s   cpu_draw
        lea     cpu030(%pc),%a0
cpu_draw:
        bsr.w   line
        lea     mmu_unknown(%pc),%a0
        cmpi.l  #2,%d3
        beq.s   mmu_call
        cmpi.l  #3,%d3
        bne.s   mmu_draw
mmu_call:
        bsr.w   _probe_mmu
        lea     mmu_unknown(%pc),%a0
        cmpi.l  #1,%d0
        bne.s   mmu_result
        lea     mmu_absent(%pc),%a0
        bra.s   mmu_draw
mmu_result:
        cmpi.l  #2,%d0
        beq.s   mmu_present
        cmpi.l  #3,%d0
        bne.s   mmu_draw
mmu_present:
        cmpi.l  #2,%d3
        bne.s   mmu_internal
        lea     mmu020(%pc),%a0
        bra.s   mmu_draw
mmu_internal:
        lea     mmu030(%pc),%a0
mmu_draw:
        moveq   #19,%d0
        bsr.w   line
        lea     fpu_unknown(%pc),%a0
        cmpi.l  #2,%d3
        beq.s   fpu_call
        cmpi.l  #3,%d3
        bne.s   fpu_draw
fpu_call:
        bsr.w   _probe_fpu
        lea     fpu_unknown(%pc),%a0
        cmpi.l  #1,%d0
        bne.s   fpu_result
        lea     fpu_absent(%pc),%a0
        bra.s   fpu_draw
fpu_result:
        cmpi.l  #2,%d0
        bne.s   fpu_check882
        lea     fpu881(%pc),%a0
        bra.s   fpu_draw
fpu_check882:
        cmpi.l  #3,%d0
        bne.s   fpu_draw
        lea     fpu882(%pc),%a0
fpu_draw:
        moveq   #20,%d0
        bsr.w   line
        moveq   #21,%d0
        lea     ks_unknown(%pc),%a0
        /* A 256 KiB Kickstart header at FC0000 is directly visible
           even while the A26x0 ROM overlays the 512 KiB header.
           Render the actual numeric words without any version list. */
        cmpi.l  #0x40000,0xffffec
        bne.s   ks512
        cmpi.w  #0x4ef9,0xfc0002
        bne.w   ks_draw
        cmpi.w  #0x1111,0xfc0000
        beq.s   ks256_header
        cmpi.w  #0x1114,0xfc0000
        bne.w   ks_draw
ks256_header:
        move.l  0xfc000c,%d4
        move.l  %d4,%d0
        swap    %d0
        tst.w   %d0
        beq.w   ks_draw
        cmpi.w  #255,%d0
        bhi.w   ks_draw
        moveq   #21,%d0
        lea     ks_prefix(%pc),%a0
        bsr.w   line
        move.l  %d4,%d0
        swap    %d0
        bsr.w   dec16
        moveq   #46,%d1
        bsr.w   glyph
        move.l  %d4,%d0
        bsr.w   dec16
        bra.s   ks_done
ks512:
        cmpi.l  #0x80000,0xffffec
        bne.w   ks_draw
        cmpi.l  #0x000b927c,0xffffe8
        bne.s   check323
        cmpi.l  #0x22402228,0xf90000
        bne.w   ks_draw
        lea     ks204(%pc),%a0
        bra.s   ks_draw
check323:
        cmpi.l  #0x7032217b,0xffffe8
        bne.w   ks_draw
        cmpi.l  #0x00586e00,0xf90000
        bne.w   ks_draw
        lea     ks323(%pc),%a0
ks_draw:
        moveq   #21,%d0
        bsr.w   line
ks_done:
        moveq   #22,%d0
        lea     rom_ver(%pc),%a0
        bsr.w   line
        /* AROM tag & monitor table: 16 bounded records, id/base/size.
           Prefer actual local card record, or high generic range in mod GAL. */
        moveq   #23,%d0
        lea     ram_unknown(%pc),%a0
        cmpi.l  #0x41524f4d,0x78000
        bne.w   ram_draw
        lea     0x78080,%a3
        moveq   #15,%d7
scan:
        move.l  (%a3),%d2
        cmpi.l  #0x02020050,%d2
        beq.s   found
        cmpi.l  #0x01000000,%d2
        bne.s   next
        cmpi.l  #0x01000000,4(%a3)
        beq.s   found
next:   lea     16(%a3),%a3
        dbra    %d7,scan
        bra.s   ram_draw
found:
        move.l  4(%a3),%d4
        move.l  8(%a3),%d5
        cmpi.l  #0x200000,%d5
        beq.s   size2
        cmpi.l  #0x400000,%d5
        bne.s   ram_draw
        lea     ram4(%pc),%a0
        cmpi.l  #0x01000000,%d4
        bne.s   ram_print
        lea     ram4h(%pc),%a0
        bra.s   ram_print
size2:  lea     ram2(%pc),%a0
        cmpi.l  #0x01000000,%d4
        bne.s   ram_print
        lea     ram2h(%pc),%a0
ram_print:
        add.l   %d4,%d5
        bcs.s   ram_bad
        subq.l  #1,%d5
        cmpi.l  #0x01000000,%d4
        beq.s   ram_space_ok
        cmpi.l  #0x00200000,%d4
        blo.s   ram_bad
        cmpi.l  #0x009fffff,%d5
        bhi.s   ram_bad
ram_space_ok:
        bsr.w   line
        bsr.s   hex8
        moveq   #45,%d1
        bsr.w   glyph
        move.l  %d5,%d4
        bsr.s   hex8
        bra.s   exit
ram_bad:
        lea     ram_unknown(%pc),%a0
ram_draw:
        bsr.w   line
exit:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        move.w  (%sp)+,%sr
        /* Replay instructions replaced by menu-only JSR at $6561A. */
        suba.l  %a3,%a3
        clr.l   -20(%a6)
        rts
/* D0 row, A0 string. A1 next cell. Self-contained direct original font. */
line:   mulu.w  #640,%d0
        lea     0x7c004,%a1
        adda.l  %d0,%a1
        /* Right-align labels on a common colon at character column 18.
           All labels fit within 14 cells; bounded lookahead, no extra strings. */
        movea.l %a0,%a2
        moveq   #14,%d1
align_label:
        cmpi.b  #58,(%a2)+
        beq.s   aligned
        subq.w  #1,%d1
        bpl.s   align_label
        moveq   #0,%d1
aligned:
        adda.w  %d1,%a1
chars:  moveq   #0,%d1
        move.b  (%a0)+,%d1
        beq.s   endline
        bsr.s   glyph
        bra.s   chars
endline:rts
/* Unsigned decimal word, no leading zeros; glyph preserves the count. */
dec16:
        andi.l  #0xffff,%d0
        moveq   #0,%d6
dec_push:
        divu.w  #10,%d0
        swap    %d0
        move.w  %d0,-(%sp)
        swap    %d0
        andi.l  #0xffff,%d0
        addq.w  #1,%d6
        tst.w   %d0
        bne.s   dec_push
dec_pop:
        moveq   #0,%d1
        move.w  (%sp)+,%d1
        addi.b  #48,%d1
        bsr.s   glyph
        subq.w  #1,%d6
        bne.s   dec_pop
        rts
hex8:   moveq   #7,%d6
hexloop:rol.l   #4,%d4
        moveq   #15,%d1
        and.l   %d4,%d1
        addi.b  #48,%d1
        cmpi.b  #57,%d1
        bls.s   decim
        addq.b  #7,%d1
decim:  bsr.s   glyph
        dbra    %d6,hexloop
        rts
glyph:  lsl.w   #3,%d1
        lea     0x67394,%a2
        adda.w  %d1,%a2
        movea.l %a1,%a4
        moveq   #7,%d2
glyphloop:
        move.b  (%a2)+,(%a4)
        lea     80(%a4),%a4
        dbra    %d2,glyphloop
        addq.l  #1,%a1
        rts
cpu020: .asciz "CPU: 68020"
cpu030: .asciz "CPU: 68030"
cpu_unknown: .asciz "CPU: unknown"
mmu020: .asciz "MMU: 68851"
        .zero 9
mmu030: .asciz "MMU: internal"
        .zero 9
mmu_unknown: .asciz "MMU: unknown / fault"
mmu_absent: .asciz "MMU: not found"
        .zero 3
fpu_unknown: .asciz "FPU: unknown / fault"
fpu_absent: .asciz "FPU: not found"
        .zero 3
fpu881: .asciz "FPU: 68881"
        .zero 9
fpu882: .asciz "FPU: 68882"
        .zero 9
ks_prefix: .asciz "Kickstart: "
ks204: .asciz "Kickstart: 37.175"
ks323: .asciz "Kickstart: 47.115"
ks_unknown: .asciz "Kickstart: version unknown"
rom_ver: .asciz "CPU Card ROM: V8.0 RC9"
ram2: .asciz "32-bit FastRAM: 2 MiB Zorro II $"
ram4: .asciz "32-bit FastRAM: 4 MiB Zorro II $"
ram2h: .asciz "32-bit FastRAM: 2 MiB non-Zorro II $"
ram4h: .asciz "32-bit FastRAM: 4 MiB non-Zorro II $"
ram_unknown: .asciz "32-bit FastRAM: local range unknown"
        .even
/* Menu-only capture before original config writes, no high probes. */
        .globl _menu_ram_pre,_menu_ram_post,_menu_high_report
_menu_ram_pre:
        /* Called after original config1 unmapped phantom low; no stack use. */
        move.l  #0xa2620000,%d5
        move.w  0xe80002,%d5
        move.w  %d5,%d0
        andi.w  #0xe000,%d0
        cmpi.w  #0x6000,%d0
        beq.s   pre_ok
        moveq   #0,%d5
pre_ok:
        cmpi.l  #2,%d7           /* replay original $F8019E */
        jmp     0xf801a4
_menu_ram_post:
        cmpi.l  #2,%d7           /* no-AutoConfig monitor: do not infer */
        beq.s   post_normal
        move.b  0xe80004,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xa0,%d0
        bne.s   post_exit
        move.b  0xe80006,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.s   post_exit
        move.b  0xe80010,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.s   post_exit
        move.b  0xe80012,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xd0,%d0
        bne.s   post_exit
        move.b  0xe80014,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.s   post_exit
        move.b  0xe80016,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xd0,%d0
        bne.s   post_exit
post_normal:
        bset    #15,%d5          /* distinguish raw normal board/no config */
post_exit:
        jmp     0x663f4         /* original menu init subroutine, caller JSR stack intact */
/* Replace original unbounded $6683A high-memory probe only at $F866F2.
   The original $663F4 link -32; movem D2-D7/A2-A5 saves D5 at -60(A6).
   This is reporting to the monitor table, NOT memory registration. */
_menu_high_report:
        movem.l %d2-%d4/%a2,-(%sp)
        moveq   #0,%d2
        move.l  -60(%a6),%d1
        move.l  %d1,%d0
        swap    %d0
        cmpi.w  #0xa262,%d0
        bne.w   high_return
        btst    #15,%d1
        bne.s   high_return
        movea.l 20(%sp),%a2      /* caller's count pointer */
        move.l  (%a2),%d0
        cmpi.l  #16,%d0
        bhs.s   high_return
        move.l  %d1,%d4
        lea     0x78080,%a0
        move.l  %d0,%d3
        beq.s   high_add
        subq.w  #1,%d3
high_scan:
        move.l  (%a0),%d0
        cmpi.l  #0x02020050,%d0
        beq.s   high_return
        cmpi.l  #0x02020051,%d0
        beq.s   high_return
        /* Reject any overlapping/configured record, including high alias. */
        move.l  4(%a0),%d0
        move.l  8(%a0),%d1
        add.l   %d0,%d1
        bcs.s   high_return
        cmpi.l  #0x01400000,%d0
        bhs.s   high_next
        cmpi.l  #0x01000000,%d1
        bhi.s   high_return
high_next:
        lea     16(%a0),%a0
        dbra    %d3,high_scan
high_add:
        move.l  #0x200000,%d2
        btst    #12,%d4
        beq.s   high_size
        addi.l  #0x200000,%d2
high_size:
        move.l  %d2,-(%sp)
        move.l  #0x01000000,-(%sp)
        move.l  #0x01000000,-(%sp)
        move.l  %a2,-(%sp)
        jsr     0x668ec          /* original bounded table writer */
        lea     16(%sp),%sp
high_return:
        move.l  %d2,%d0
        movea.l %d0,%a0
        movem.l (%sp)+,%d2-%d4/%a2
        rts
        .even

        .include "copro_probe.S"

        .include "ui_layout.S"
