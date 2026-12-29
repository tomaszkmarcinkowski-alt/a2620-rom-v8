/* Executed from the still-visible physical ROM after V7's monitor copy,
 * config register 1 or 13. Restore losslessly to Chip before $601FC. */
        .text
        .even
        .include "packed-layout.inc"
restore:
        move.w  %sr,-(%sp)
        movem.l %d0-%d1/%a0-%a4,-(%sp)
        lea     PACKED_START,%a0
        lea     PACKED_END,%a3
        lea     DEST_START,%a1
        lea     DEST_END,%a2
        bra.s   next
fail:
        movem.l (%sp)+,%d0-%d1/%a0-%a4
        move.w  (%sp)+,%sr
        /* Don't run a corrupt copied monitor. Re-enter V7's original
         * AmigaOS reset sequence, then do the ORIGINAL handoff directly
         * (bypasses V8 even on decoder failure). */
        lea     stock_handoff(%pc),%a0
        jmp     0xf80210
stock_handoff:
        movea.l #0x01000000,%a0
        jmp     0xf80124
next:
        cmpa.l  %a3,%a0
        bhs.s   fail
        moveq   #0,%d0
        move.b  (%a0)+,%d0
        beq.s   finish
        bmi.s   match
        subq.w  #1,%d0
literal:
        cmpa.l  %a3,%a0
        bhs.s   fail
        cmpa.l  %a2,%a1
        bhs.s   fail
        move.b  (%a0)+,(%a1)+
        dbra    %d0,literal
        bra.s   next
match:
        andi.w  #0x7f,%d0
        addq.w  #2,%d0
        cmpa.l  %a3,%a0
        bhs.s   fail
        moveq   #0,%d1
        move.b  (%a0)+,%d1
        lsl.w   #8,%d1
        cmpa.l  %a3,%a0
        bhs.s   fail
        move.b  (%a0)+,%d1
        movea.l %a1,%a4
        suba.l  %d1,%a4
        cmpa.l  #DEST_START,%a4
        blo.s   fail
        cmpa.l  %a1,%a4
        bhs.s   fail
matchcopy:
        cmpa.l  %a2,%a1
        bhs.s   fail
        move.b  (%a4)+,(%a1)+
        dbra    %d0,matchcopy
        bra.s   next
finish:
        cmpa.l  %a3,%a0
        bne.s   fail
        cmpa.l  %a2,%a1
        bne.s   fail
        lea     DEST_START,%a1
        move.w  #(DEST_END-DEST_START)/2-1,%d0
        moveq   #0,%d1
sum:    add.w   (%a1)+,%d1
        dbra    %d0,sum
        cmpi.w  #RESTORE_SUM,%d1
        bne.w   fail
        /* Restore the two patched physical-ROM instruction sites in the
         * copied monitor, too. Chip image is now V7 exactly except date. */
        move.l  #0x207c0100,0x6011e
        move.w  #0,0x60122
        move.l  #0x207c0006,0x601f4
        move.w  #0x01fc,0x601f8
        /* Restore original physical menu stubs in copied CHIP. D5 carries
           ROM RAMSIZ/raw-record marker into original $663F4 saved register. */
        move.l  #0x0c870000,0x6019e
        move.w  #2,0x601a2
        /* Menu initializer calls raw-config capture only after original CHIP
         * copy and monitor entry; no stack or ROM leap immediately after config13. */
        move.l  #(0x4eb90000+(MENU_POST_ADDR>>16)),0x66060
        move.w  #(MENU_POST_ADDR&0xffff),0x66064
        /* Renderer now lies within packed tail; patch copied CHIP only. */
        move.l  #(0x4eb90000+(MENU_INFO_ADDR>>16)),0x6561a
        move.w  #(MENU_INFO_ADDR&0xffff),0x6561e
        /* Replace only original high-memory scan call, not its data or boot code. */
        move.l  #(0x4eb90000+(MENU_HIGH_ADDR>>16)),0x666f2
        move.w  #(MENU_HIGH_ADDR&0xffff),0x666f6
        /* All new graphics execution is in physical ROM. Only menu callsites
           and entries patched in the checksum-verified copied monitor. */
        move.l  #(0x4ef90000+(UI_NORMAL_ADDR>>16)),0x659ee
        move.w  #(UI_NORMAL_ADDR&0xffff),0x659f2
        move.l  #(0x4ef90000+(UI_PRESSED_ADDR>>16)),0x65a58
        move.w  #(UI_PRESSED_ADDR&0xffff),0x65a5c
        move.l  #(0x4eb90000+(UI_CLEANUP_ADDR>>16)),0x6585e
        move.w  #(UI_CLEANUP_ADDR&0xffff),0x65862
        move.l  #(0x4ef90000+(UI_CURSOR_ADDR>>16)),0x658b8
        move.w  #(UI_CURSOR_ADDR&0xffff),0x658bc
        move.l  #(0x4ef90000+(UI_RELEASE_ADDR>>16)),0x6577c
        move.w  #(UI_RELEASE_ADDR&0xffff),0x65780
        movem.l (%sp)+,%d0-%d1/%a0-%a4
        move.w  (%sp)+,%sr
        /* Replay exactly the original V7 overwritten instructions. */
        movea.l #0x601fc,%a0
        jmp     (%a0)
