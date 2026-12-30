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
        /* Standard RAM AutoConfig record: exact existing byte accesses
           compressed into a six-pair offset/value table. */
        lea     normal_sig(%pc),%a0
        lea     0xe80000,%a1
        moveq   #5,%d1
normal_loop:
        moveq   #0,%d0
        move.b  (%a0)+,%d0
        move.b  (%a1,%d0.w),%d0
        andi.b  #0xf0,%d0
        cmp.b   (%a0)+,%d0
        bne.s   highcheck
        dbra    %d1,normal_loop
        bra.w   boot_os
normal_sig:
        .byte 4,0xa0,6,0xf0,16,0xf0,18,0xd0,20,0xf0,22,0xd0
highcheck:
        /* No version whitelist. Identify the early ColdCapture call
           and retained-register continuation in the actual mapped ROM.
           Restrict to valid ROM starts, scan first 2 KiB in word steps.
           No fake descriptor unless the common 2.x/3.x ABI is present. */
        moveq   #0,%d6           /* generic capture ABI */
        cmpa.l  #0xfc0002,%a4
        bne.w   generic_abi
        /* Legacy 256KiB Exec ABI: validate the exact relied-on code
           regions, not the version or ROM checksum identity. */
        lea     legacy_ranges(%pc),%a2
        move.l  #0x811c9dc5,%d0
legacy_next:
        moveq   #0,%d1
        move.w  (%a2)+,%d1
        beq.s   legacy_done
        lea     0xfc0000,%a0
        adda.l  %d1,%a0
        move.w  (%a2)+,%d1
legacy_hash:
        moveq   #0,%d2
        move.b  (%a0)+,%d2
        eor.l   %d2,%d0
        mulu.l  #0x01000193,%d0
        dbra    %d1,legacy_hash
        bra.s   legacy_next
legacy_done:
        cmp.l   (%a2),%d0
        bne.w   generic_abi
        /* Independent whole-ROM one's-complement integrity check. */
        lea     0xfc0000,%a0
        moveq   #0,%d0
        moveq   #-1,%d1
ks13_ck:
        add.l   (%a0)+,%d0
        bcc.s   ks13_ck_next
        addq.l  #1,%d0
ks13_ck_next:
        dbra    %d1,ks13_ck
        not.l   %d0
        bne.w   boot_os
        moveq   #1,%d6
        bra.w   known
legacy_ranges:
        .word 0x14c,0x3f
        .word 0x1ce,0x4b9
        .word 0x93c,0x27f
        .word 0x14b6,0x1d
        .word 0x1a26,0x133
        .word 0x4b64,0x173
        .word 0x5064,0x35
        .word 0
        .long 0xa88fb445
generic_abi:
        move.l  %a4,%d0
        andi.l  #0xfffbffff,%d0
        cmpi.l  #0xf80002,%d0
        bne.w   boot_os
scan_start:
        lea     0x80(%a4),%a0
        move.w  #1023,%d1
scan_abi:
        cmpi.l  #0x202e002a,(%a0)
        bne.s   scan_next
        cmpi.l  #0x670c2040,4(%a0)
        bne.s   scan_next
        cmpi.l  #0x4bfa0008,8(%a0)
        bne.s   scan_next
        cmpi.l  #0x42ae002a,12(%a0)
        bne.s   scan_next
        cmpi.l  #0x4ed04cee,16(%a0)
        bne.s   scan_next
        cmpi.l  #0x001c0222,20(%a0)
        bne.s   scan_next
        cmpi.l  #0x4cee00e0,24(%a0)
        bne.s   scan_next
        cmpi.w  #0x002a,28(%a0)
        bne.s   scan_next
        cmpi.l  #0x9dce2a4e,30(%a0)
        beq.s   known
        cmpi.w  #0x0c6e,30(%a0)
        bne.s   scan_next
        tst.w   32(%a0)
        beq.s   scan_next
        cmpi.l  #0x00146604,34(%a0)
        bne.s   scan_next
        cmpi.l  #0x286e020e,38(%a0)
        bne.s   scan_next
        cmpi.l  #0x9dce2a4e,42(%a0)
        beq.s   known
scan_next:
        addq.l  #2,%a0
        dbra    %d1,scan_abi
        bra.w   boot_os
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
        tst.b   %d6
        beq.s   setup_hook
        lea     ks13_cold(%pc),%a1
setup_hook:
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
        cmpi.w  #0x0c6e,12(%a5)
        bne.w   cb_exit
        tst.w   14(%a5)
        beq.w   cb_exit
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
        /* Our descriptor has zero lib_Version, so the optional
           nonzero-version comparison in the original code cannot load A4. */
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
        /* Identify the actual late caller rather than fixed ROM PCs.
           A5 must point to a complete, aligned ROM continuation with
           the standard MOVEM stack frame. */
        cmpa.l  #0xf80012,%a5
        blo.w   stage2_exit
        cmpa.l  #0xffffe0,%a5
        bhi.w   stage2_exit
        cmpi.l  #0x48e70046,-18(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x20402c49,-14(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x4bfa0008,-10(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x42ae002a,-6(%a5)
        bne.w   stage2_exit
        cmpi.w  #0x4ed0,-2(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x4cdf6200,(%a5)
        bne.w   stage2_exit
        cmpi.l  #0x4ce90007,4(%a5)
        bne.w   stage2_exit
        cmpi.w  #0x0222,8(%a5)
        bne.w   stage2_exit
        cmpa.l  68(%sp),%a6
        bne.w   stage2_exit
        movea.l 64(%sp),%a6
        move.l  %a6,%d0
        beq.w   stage2_exit
        btst    #0,%d0
        bne.w   stage2_exit
        bsr.w   common_register
stage2_exit:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        jmp     (%a5)
/* 1.3 special cold path. Replay the stock memory probe and clearing
   choreography using its original ROM subroutines, but retain a small
   later callback at the bottom of the documented 6 KiB supervisor-stack
   reservation. Never read or write unregistered high RAM. */
ks13_cold:
        cmpa.l  #0xfc0184,%a5
        bne.w   cb_exit
        lea     0x400,%a6
        suba.w  #0xfd8a,%a6
        lea     0xc00000,%a0
        lea     0xdc0000,%a1
        lea     ks13_slow_done(%pc),%a5
        jmp     0xfc061a
ks13_slow_done:
        move.l  %a4,%d0
        beq.s   ks13_chip_probe
        lea     0xc00000,%a6
        suba.w  #0xfd8a,%a6
        lea     0xc00000,%a0
        lea     ks13_chip_probe(%pc),%a5
        jmp     0xfc0602
ks13_chip_probe:
        suba.l  %a0,%a0
        lea     0x200000,%a1
        lea     ks13_chip_done(%pc),%a5
        jmp     0xfc0592
ks13_chip_done:
        cmpa.l  #0x40000,%a3
        bhs.s   ks13_good_chip
        jmp     0xfc0238
ks13_good_chip:
        clr.l   0
        move.l  %a4,%d0
        bne.s   ks13_stack_top
        move.l  %a3,%d0
ks13_stack_top:
        subi.l  #0x1800,%d0
        movea.l %d0,%a2
        movea.l %a2,%a1
        lea     ks13_after_clear(%pc),%a0
        move.w  #(tramp_end-ks13_after_clear)/2-1,%d1
ks13_copy:
        move.w  (%a0)+,(%a1)+
        dbra    %d1,ks13_copy
        /* If stack is in slow RAM, that bank was already cleared.
           Clear whole Chip exactly as stock. Otherwise clear above
           callback first, then below it, preserving only its bytes. */
        move.l  %a4,%d0
        bne.s   ks13_clear_chip
        movea.l %a1,%a0
        move.l  %a3,%d0
        lea     ks13_clear_lower(%pc),%a5
        jmp     0xfc0602
ks13_clear_lower:
        move.l  %a2,%d0
        bra.s   ks13_clear_go
ks13_clear_chip:
        move.l  %a3,%d0
ks13_clear_go:
        lea     0xc0,%a0
        movea.l %a2,%a5
        jmp     0xfc0602
        .balign 4,0
/* Everything below is copied together to the bottom of the KS1.3
   supervisor-stack reservation before normal Exec initialization. */
ks13_after_clear:
        lea     ks13_cool(%pc),%a0
        move.l  %a0,0x2e(%a6)       /* CoolCapture before InitCode */
        jmp     0xfc0240
ks13_cool:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        clr.l   0x2e(%a6)
        clr.w   0x52(%a6)
        lea     0x22(%a6),%a0
        moveq   #22,%d1
        moveq   #0,%d0
ks13_sum:
        add.w   (%a0)+,%d0
        dbra    %d1,ks13_sum
        not.w   %d0
        move.w  %d0,0x52(%a6)
        move.l  #0xfc4b64,%d0
        /* Stock ResModules pointer array supports signed chain links.
           Find exact existing expansion entry; fail closed on unusual list. */
        movea.l 300(%a6),%a3
        moveq   #63,%d1
ks13_find_slot:
        move.l  (%a3),%d2
        ble.w   ks13_cool_exit
        cmp.l   %d0,%d2
        beq.s   ks13_after_expansion
        addq.l  #4,%a3
        dbra    %d1,ks13_find_slot
        bra.w   ks13_cool_exit
ks13_after_expansion:
        /* Respect actual priority ordering: Commodore's original 1.3
           rom_addmem is priority 101. Do not outrank later >101 residents.
           Exact stock 34.5 list is bounded, no arbitrary chain traversal. */
        addq.l  #4,%a3
        move.l  (%a3),%d2
        ble.w   ks13_cool_exit
        btst    #0,%d2
        bne.w   ks13_cool_exit
        movea.l %d2,%a0
        cmpi.w  #0x4afc,(%a0)
        bne.w   ks13_cool_exit
        cmpa.l  2(%a0),%a0
        bne.w   ks13_cool_exit
        cmpi.b  #101,13(%a0)
        ble.s   ks13_slot_ok
        dbra    %d1,ks13_after_expansion
        bra.w   ks13_cool_exit
ks13_slot_ok:
        /* Allocate only CHIP, containing valid resident and chained array.
           InitCode retains its current array; keep it valid until cold reset. */
        move.l  #(tramp_end-ks13_array),%d0
        move.l  #0x00010003,%d1
        jsr     -198(%a6)
        tst.l   %d0
        beq.s   ks13_cool_exit
        movea.l %d0,%a2
        movea.l %d0,%a1
        lea     ks13_array(%pc),%a0
        move.w  #(tramp_end-ks13_array)/2-1,%d1
ks13_copy_res:
        move.w  (%a0)+,(%a1)+
        dbra    %d1,ks13_copy_res
        lea     ks13_res-ks13_array(%a2),%a0
        move.l  %a0,(%a2)
        move.l  %d2,4(%a2)
        move.l  %a0,2(%a0)
        lea     tramp_end-ks13_array(%a2),%a1
        move.l  %a1,6(%a0)
        lea     ks13_name-ks13_array(%a2),%a1
        move.l  %a1,14(%a0)
        move.l  %a1,18(%a0)
        lea     ks13_res_init-ks13_array(%a2),%a1
        move.l  %a1,22(%a0)
        lea     4(%a3),%a1
        move.l  %a1,%d0
        bset    #31,%d0
        move.l  %d0,8(%a2)
        move.l  %a2,%d0
        bset    #31,%d0
        move.l  %d0,(%a3)
ks13_cool_exit:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
        .balign 4,0
ks13_array:
        .long 0,0,0
ks13_res:
        .word 0x4afc
        .long 0,0
        .byte 1,34,0,101
        .long 0,0,0
ks13_name: .asciz "A2620 highmem"
expansion_name: .asciz "expansion.library"
        .even
ks13_res_init:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        lea     expansion_name(%pc),%a1
        moveq   #0,%d0
        jsr     -552(%a6)
        tst.l   %d0
        beq.s   ks13_res_exit
        move.l  %d0,-(%sp)
        movea.l %d0,%a6
        cmpi.b  #8,8(%a6)
        bne.s   ks13_close
        cmpi.l  #0xfc4bb0,10(%a6)
        bne.s   ks13_close
        cmpi.w  #0x4ef9,-72(%a6)
        bne.s   ks13_close
        cmpi.l  #0xfc5064,-70(%a6)
        bne.s   ks13_close
        bsr.w   common_register_after_type
ks13_close:
        movea.l (%sp)+,%a1
        movea.l 4,%a6
        jsr     -414(%a6)
ks13_res_exit:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        moveq   #0,%d0
        rts
common_register:
        cmpi.b  #9,8(%a6)         /* NT_LIBRARY */
        bne.w   common_exit
common_register_after_type:
        move.b  34(%a6),%d0       /* eb_Flags: CLOGGED/SHORTMEM/BADMEM */
        andi.b  #7,%d0
        bne.w   common_exit
        /* ConfigDev enumeration guards whole destination, not merely endpoints.
           A6 remains expansion.library. Limit traversal and reject overflow. */
        move.l  ram_size(%pc),%d3
        cmpi.l  #0x00200000,%d3
        beq.s   size_valid
        cmpi.l  #0x00400000,%d3
        bne.w   common_exit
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
        /* ConfigDev.cd_Rom starts at 16; product at 17 and
           manufacturer at 20. Equivalent to the previous two
           FindConfigDev calls, but in the bounded enumeration. */
        cmpi.w  #0x0202,20(%a0)
        bne.s   board_range
        move.b  17(%a0),%d0
        andi.b  #0xfe,%d0
        cmpi.b  #0x50,%d0
        beq.s   common_exit
board_range:
        move.l  32(%a0),%d6
        move.l  36(%a0),%d7
        tst.l   %d7
        beq.s   common_exit
        add.l   %d6,%d7
        bcs.s   common_exit
        cmp.l   %d4,%d6
        bhs.s   board_next
        cmpi.l  #0x01000000,%d7
        bhi.s   common_exit
board_next:
        dbra    %d5,board_scan
        bra.s   common_exit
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
        bls.s   common_exit
        cmp.l   %d4,%d6
        bhs.s   mem_next
        cmpi.l  #0x01000000,%d7
        bhi.s   common_exit
mem_next:
        movea.l %d0,%a0
        dbra    %d5,mem_scan
        bra.s   common_exit
mem_ok:
        /* Register full high range on already physically-qualified U305.
           No high-RAM reservation or persistent reset hook. Legacy resident
           storage is a small separately allocated CHIP object. NULL name
           avoids a dangling pointer into temporary CHIP trampoline. */
        move.l  ram_size(%pc),%d0
        moveq   #5,%d1
        moveq   #20,%d2           /* KS native 32-bit Fast convention */
        movea.l #0x01000000,%a0
        suba.l  %a1,%a1
        jsr     -618(%a6)
common_exit:
        rts
        .even
ram_size: .long 0
        .balign 4,0
tramp_end:
