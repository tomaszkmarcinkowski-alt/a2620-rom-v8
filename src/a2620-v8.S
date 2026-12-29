/* A2620 rev07 experimental firmware, no change to physical Kickstart.
 * V8V automatic cold-only lower-half candidate; modified U305 ONLY.
 * Only tested in emulator, not a physical programming release. */
        .text
        .even
/* V8V automatic AmigaOS handoff. Only a verified A2620 special ROM
 * register record enters the V8U common sequence. Modified U305 ONLY;
 * stock NORAM cannot be distinguished from relocated hardware in software. */
auto_select:
        move.b  0xe80000,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xe0,%d0
        bne.s   stock_handoff
        move.b  0xe80004,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xa0,%d0
        bne.s   stock_handoff
        move.b  0xe80006,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.s   stock_handoff
        bra.s   boot_entry
stock_handoff:
        movea.l #0x01000000,%a0
        jmp     0xf80124
boot_entry:
        movea.l #0x01000000,%a4
        suba.l  -20(%a4),%a4
        addq.l  #2,%a4
        move.w  0xe80002,%d4 /* actual board RAMSIZ bit 12 */
        move.w  #1,0xe80040
        move.b  #0,0xbfe001
        move.b  #3,0xbfe201
        lea     tramp(%pc),%a0
        lea     0x60000,%a1
        move.w  #(tramp_end-tramp)/2-1,%d1
copy_tramp:
        move.w  (%a0)+,(%a1)+
        dbra    %d1,copy_tramp
        jmp     0x60000
tramp:
        move.w  #7,0xe80040
        /* Standard RAM Autoconfig record: physical nibbles AF, FD, FD. */
        move.b  0xe80004,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xa0,%d0
        bne.w   highcheck
        move.b  0xe80006,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.w   highcheck
        move.b  0xe80010,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.w   highcheck
        move.b  0xe80012,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xd0,%d0
        bne.w   highcheck
        move.b  0xe80014,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xf0,%d0
        bne.w   highcheck
        move.b  0xe80016,%d0
        andi.b  #0xf0,%d0
        cmpi.b  #0xd0,%d0
        beq.w   boot_os
highcheck:
        /* Only the two exact boot ABI patterns tested so far. */
        cmpi.l  #0x002500af,0xf8000c
        beq.w   known
        cmpi.l  #0x002f0073,0xf8000c
        bne.w   boot_os
known:
        move.l  #0x00200000,%d7
        btst    #12,%d4
        beq.w   size_ok
        add.l   #0x00200000,%d7
size_ok:
        /* V8V automatic cold-only, known modified U305. U305/NORAM 4MiB was
           physically qualified by ATK; no pre-config physical high accesses,
           no old high ExecBase dereference, no vector modification. */
        lea     0x61000,%a0
        moveq   #0,%d0
        move.w  #255,%d1
clear_desc:
        move.l  %d0,(%a0)+
        dbra    %d1,clear_desc
        lea     0x61000,%a0
        lea     ram_size(%pc),%a1
        move.l  %d7,(%a1)
        move.l  #0xfff9efff,0x26(%a0)
setup:
        lea     callback(%pc),%a1
        move.l  %a1,0x2a(%a0)
        lea     0x22(%a0),%a1
        moveq   #23,%d1
        moveq   #0,%d0
init_sum:
        add.w   (%a1)+,%d0
        dbra    %d1,init_sum
        not.w   %d0
        move.w  %d0,0x52(%a0)
        move.l  %a0,4
boot_os:
        jmp     (%a4)
callback:
        /* A6 is the previous base; A5 is the continuation.
           Validate exact instruction signatures tested in two KS revisions.
           Keep the descriptor pointer instead of the normal clear-A6 step.
           On unknown firmware, jump back normally and do not add memory. */
        cmpi.l  #0x4cee001c,(%a5)
        bne.w   cb_exit
        cmpi.l  #0x02224cee,4(%a5)
        bne.w   cb_exit
        cmpi.l  #0x00e0002a,8(%a5)
        bne.w   cb_exit
        cmpi.l  #0x9dce2a4e,12(%a5)
        beq.w   ver2
        cmpi.l  #0x0c6e002f,12(%a5)
        bne.w   cb_exit
        cmpi.l  #0x00146604,16(%a5)
        bne.w   cb_exit
        cmpi.l  #0x286e020e,20(%a5)
        bne.w   cb_exit
        cmpi.l  #0x9dce2a4e,24(%a5)
        bne.w   cb_exit
        lea     26(%a5),%a5
        bra.w   arm
ver2:   lea     14(%a5),%a5
arm:
        lea     stage2(%pc),%a0
        move.l  %a0,0x2a(%a6)
        clr.w   0x52(%a6)
        lea     0x22(%a6),%a0
        moveq   #23,%d1
        moveq   #0,%d0
sum2:   add.w   (%a0)+,%d0
        dbra    %d1,sum2
        not.w   %d0
        move.w  %d0,0x52(%a6)
        movem.l 0x222(%a6),%d2-%d4
        movem.l 0x2a(%a6),%d5-%d7
        cmpi.w  #47,0x14(%a6)
        bne.w   cb_exit
        movea.l 0x20e(%a6),%a4
cb_exit:
        jmp     (%a5)
stage2:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        movea.l 4,%a6
        /* If a valid temporary ExecBase actually exists, the regular
           high-priority registration happens here. Test RAM only. */
        cmpa.l  #0x61000,%a6
        beq.w   stage2_exit
        btst    #1,297(%a6)
        beq.w   stage2_exit
        /* Post-ConfigChain guard. A5 is the verified ColdCapture continuation,
           caller saved A1/A5/A6, then our MOVEM saved 15 longwords.
           The caller's original A5 is expansion.library; A6 is temp Exec.
           Any normal A2620 or A2630 ConfigDev, or a failed chain, is reason
           to skip high memory. No arbitrary new hardware address is probed. */
        cmpa.l  #0x00f83da4,%a5
        beq.s   stage2_abi
        cmpa.l  #0x00f842c4,%a5
        bne.w   stage2_exit
stage2_abi:
        cmpi.l  #0x4cdf6200,(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x4ce90007,4(%a5)
        bne.w   stage2_exit
        cmpa.l  68(%sp),%a6
        bne.w   stage2_exit
        movea.l 64(%sp),%a6
        move.l  %a6,%d0
        beq.w   stage2_exit
        btst    #0,%d0
        bne.w   stage2_exit
        cmpi.b  #9,8(%a6)         /* NT_LIBRARY */
        bne.w   stage2_exit
        move.b  34(%a6),%d0       /* eb_Flags: CLOGGED/SHORTMEM/BADMEM */
        andi.b  #7,%d0
        bne.w   stage2_exit
        suba.l  %a0,%a0
        move.l  #0x0202,%d0
        moveq   #0x50,%d1
        jsr     -72(%a6)          /* FindConfigDev(NULL,Commodore,A2620) */
        tst.l   %d0
        bne.w   stage2_exit
        suba.l  %a0,%a0
        move.l  #0x0202,%d0
        moveq   #0x51,%d1
        jsr     -72(%a6)          /* A2630: do not touch in virtual tests */
        tst.l   %d0
        bne.w   stage2_exit
        /* ConfigDev enumeration guards whole destination, not merely endpoints.
           A6 remains expansion.library. Limit traversal and reject overflow. */
        move.l  ram_size(%pc),%d3
        cmpi.l  #0x00200000,%d3
        beq.s   size_valid
        cmpi.l  #0x00400000,%d3
        bne.w   stage2_exit
size_valid:
        move.l  %d3,%d4
        addi.l  #0x01000000,%d4
        suba.l  %a0,%a0
        moveq   #63,%d5
board_scan:
        moveq   #-1,%d0
        moveq   #-1,%d1
        jsr     -72(%a6)
        tst.l   %d0
        beq.s   boards_ok
        movea.l %d0,%a0
        move.l  32(%a0),%d6
        move.l  36(%a0),%d7
        tst.l   %d7
        beq.w   stage2_exit
        add.l   %d6,%d7
        bcs.w   stage2_exit
        cmp.l   %d4,%d6
        bhs.s   board_next
        cmpi.l  #0x01000000,%d7
        bhi.w   stage2_exit
board_next:
        dbra    %d5,board_scan
        bra.w   stage2_exit
boards_ok:
        movea.l 4,%a6
        /* MemList (NDK offset 322), node mh_Lower/Upper offsets 20/24.
           At this post-ConfigChain point ordinary Z2 memory may not be
           registered yet; both inventories matter. */
        movea.l 322(%a6),%a0
        moveq   #63,%d5
mem_scan:
        move.l  (%a0),%d0
        beq.s   mem_ok
        move.l  20(%a0),%d6
        move.l  24(%a0),%d7
        cmp.l   %d6,%d7
        bls.w   stage2_exit
        cmp.l   %d4,%d6
        bhs.s   mem_next
        cmpi.l  #0x01000000,%d7
        bhi.w   stage2_exit
mem_next:
        movea.l %d0,%a0
        dbra    %d5,mem_scan
        bra.w   stage2_exit
mem_ok:
        /* Register full range on already physically-qualified U305 hardware.
           No persistent code/reserved KiB, no CoolCapture, no warm rehook.
           NULL name avoids leaving pointer into temporary CHIP trampoline. */
        move.l  ram_size(%pc),%d0
        moveq   #5,%d1
        moveq   #20,%d2           /* KS native 32-bit Fast convention */
        movea.l #0x01000000,%a0
        suba.l  %a1,%a1
        jsr     -618(%a6)
stage2_exit:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        jmp     (%a5)
        .even
ram_size: .long 0
        .balign 32,0
tramp_end:
