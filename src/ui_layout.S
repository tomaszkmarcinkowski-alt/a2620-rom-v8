/* Menu-only Early Startup-like UI, physical ROM, UI state at reclaimed CHIP $67B90.
 * Plane 1 remains original $7C000, plane 2 temporary $74000, both 640x200.
 * Never called on the normal boot path. Restore original display on all exits. */
        .text
        .even
        .globl _ui_setup,_ui_button_normal,_ui_button_pressed,_ui_cleanup,_ui_cursor,_ui_release
        .equ UI_MODE,0x67b90
        .equ UI_SELECTED,0x67b92
_ui_setup:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        lea 0xdff000,%a6
        lea UI_MODE,%a0
        clr.w (%a0)                   /* no use of occupied scratch */
        move.w #2,UI_SELECTED         /* default accelerator */
        lea 0x74000,%a0
        move.w #3999,%d0
check_plane:
        tst.l (%a0)+
        bne.w fallback
        dbra %d0,check_plane
        /* Expanded copper and sprite buffer must also be untouched. */
        lea 0x78e0c,%a0
        moveq #60,%d0
check_copper:
        tst.l (%a0)+
        bne.w fallback
        dbra %d0,check_copper
        lea UI_MODE,%a0
        move.w #1,(%a0)
        move.w #0x1a0,0x96(%a6)         /* stop copper and bitplane DMA */
        bsr.w clear2
        jsr 0x65aa8                    /* original clear of plane1 */
        lea 0x78e00,%a0
        move.l #0x00e00007,(%a0)+
        move.l #0x00e2c000,(%a0)+
        move.l #0x00e40007,(%a0)+
        move.l #0x00e64000,(%a0)+
        /* Sprite 0 pointer, other seven transparent/null. */
        move.l #0x01200007,(%a0)+
        move.l #0x01228e80,(%a0)+
        move.l #0x01240007,%d0
        move.l #0x01268ed0,%d1
        moveq #6,%d2
sprite_ptrs:
        move.l %d0,(%a0)+
        move.l %d1,(%a0)+
        addi.l #0x00040000,%d0
        addi.l #0x00040000,%d1
        dbra %d2,sprite_ptrs
        move.l #0xfffffffe,(%a0)
        lea 0x78e80,%a0
        move.l #0x2b3f3b01,(%a0)+     /* x=0,y=0 with 2.x hotspot */
        lea sprite_bitmap(%pc),%a1
        moveq #15,%d0
copy_sprite:
        move.l (%a1)+,(%a0)+
        dbra %d0,copy_sprite
        clr.l (%a0)
        move.w #0x0e44,0x1a2(%a6)     /* actual OS2.04 GetDefPrefs */
        clr.w 0x1a4(%a6)
        move.w #0x0eea,0x1a6(%a6)
        move.l #0x78e00,0x80(%a6)
        move.w #0xa200,0x100(%a6)      /* hires 2 planes, same window/modulos */
        move.l #0x0aaa0000,0x180(%a6)  /* grey/light black */
        move.l #0x0fff0000,0x184(%a6)  /* white/shadow */
        move.w #1,0x88(%a6)
        move.w #0x81a0,0x96(%a6)
        bra.s display_ready
fallback:
        /* Occupied scratch: retain original one-plane copper/BPLCON0.
           Grey/black UI, monochrome border, no writes to plane2. */
        jsr 0x65aa8
        move.l #0x0aaa0000,0x180(%a6)
display_ready:
        moveq #40,%d0                 /* shared etched button panel */
        moveq #76,%d3                 /* y40..115 */
        bsr.w draw_group
        moveq #40,%d0
        moveq #16,%d1                 /* 17-byte title cutout */
        lea title(%pc),%a2
        bsr.w group_title
        moveq #48,%d0
        moveq #33,%d1
        lea prompt(%pc),%a2
        bsr.w draw_text
        moveq #0,%d0
        moveq #0,%d4
        bsr.w draw_button
        moveq #1,%d0
        moveq #0,%d4
        bsr.w draw_button
        move.w #132,%d0                /* etched info panel, 8px title gap */
        moveq #64,%d3                 /* y132..195 */
        bsr.w draw_group
        move.w #132,%d0
        moveq #12,%d1                 /* 13-byte title gap */
        lea info_title(%pc),%a2
        bsr.w group_title
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
_ui_button_normal:
        moveq #0,%d0
        bra.s btn_enter
_ui_button_pressed:
        moveq #1,%d0
btn_enter:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        move.l 64(%sp),%d1              /* original C ABI index */
        cmpi.l #1,%d1
        bhi.s btn_done
        move.l %d0,%d4
        move.l %d1,%d0
        bsr.s draw_button
btn_done:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
draw_button:
        move.w %d0,-(%sp)
        mulu.w #25,%d0
        addi.w #64,%d0
        moveq #20,%d1                  /* x160 */
        moveq #40,%d2                  /* x160..479 inclusive */
        moveq #20,%d3
        bsr.w draw_frame
        moveq #0,%d0
        move.w (%sp)+,%d0
        tst.w %d0
        bne.s boot_label
        /* Cycle gadget: circular arrow left of classic two-tone divider. */
        bsr.w cycle_icon
        lea ui_cpu000(%pc),%a2
        cmpi.w #1,UI_SELECTED
        beq.s cycle_label
        lea ui_cpu020(%pc),%a2
        cmpi.l #3,0x69a78
        bne.s cycle_label
        lea ui_cpu030(%pc),%a2
cycle_label:
        moveq #70,%d0
        moveq #33,%d1
        bra.s label_pos_check
boot_label:
        lea boot_text(%pc),%a2
        moveq #95,%d0
        moveq #38,%d1
label_pos_check:
        tst.w UI_MODE
        bne.s label_pos
        tst.w %d4
        beq.s label_pos
        addq.w #1,%d0
label_pos:
        bra.w draw_text
/* Label separator and circular arrow, aligned to hires bytes. */
cycle_icon:
        lea 0x7d4b8,%a0              /* y66*80+xbyte24 */
        lea 0x754b8,%a1
        moveq #15,%d0
cycle_divider:
        move.b #0xc0,(%a0)
        tst.w UI_MODE
        beq.s cycle_div_next
        move.b #0xf0,(%a1)
cycle_div_next:
        lea 80(%a0),%a0
        lea 80(%a1),%a1
        dbra %d0,cycle_divider
        lea 0x7d5a5,%a0              /* y69*80+xbyte21 */
        lea cycle_arrow(%pc),%a1
        moveq #9,%d0
cycle_icon_row:
        /* odd byte start: 020 allows misaligned writes but two byte writes
           avoid crossing 16-bit Chip bus alignment requirements. */
        move.b (%a1)+,(%a0)
        move.b (%a1)+,1(%a0)
        lea 80(%a0),%a0
        dbra %d0,cycle_icon_row
        rts
/* Original release decision only: active Cycle toggles choice and continues;
 * active Boot maps stored CPU to old A3 result. Drag-out/release no action.
 * Hidden M/UNIX path remains untouched outside this hook. */
_ui_release:
        cmpa.l #1,%a3
        bne.s release_boot
        cmpi.w #1,UI_SELECTED
        beq.s release_accel
        move.w #1,UI_SELECTED
        jmp 0x65782
release_accel:
        move.w #2,UI_SELECTED
        jmp 0x65782
release_boot:
        cmpa.l #2,%a3
        bne.s release_none
        cmpi.w #1,UI_SELECTED
        bne.s release_go
        movea.w #1,%a3
release_go:
        jmp 0x6585e
release_none:
        jmp 0x65782
/* D0 y, D1 x(byte), D2 width(byte), D3 height, D4 depressed/sunken. */
draw_frame:
        mulu.w #80,%d0
        add.w %d1,%d0
        lea 0x7c000,%a0
        adda.w %d0,%a0
        lea 0x74000,%a1
        adda.w %d0,%a1
        moveq #0,%d5
        subq.w #1,%d3                 /* last row */
frame_row:
        moveq #0,%d6
        moveq #0,%d7
        cmpi.w #1,%d5
        blo.s frame_top
        cmp.w %d3,%d5
        bhs.s frame_bottom
        moveq #0,%d6
        bra.s frame_fill
frame_top:
        moveq #-1,%d7
        tst.w %d4
        beq.s frame_fill
        moveq #-1,%d6
        bra.s frame_fill
frame_bottom:
        moveq #-1,%d7
        moveq #-1,%d6
        tst.w %d4
        beq.s frame_fill
        moveq #0,%d6
frame_fill:
        tst.w UI_MODE
        bne.s frame_two
        move.b %d7,%d6                /* one-plane outline */
frame_two:
        movea.l %a0,%a3
        movea.l %a1,%a4
        move.w %d2,%d1
        subq.w #1,%d1
fill_byte:
        move.b %d6,(%a3)+
        tst.w UI_MODE
        beq.s one_byte
        move.b %d7,(%a4)+
one_byte:
        dbra %d1,fill_byte
        tst.b %d7
        bne.s frame_next
        /* Middle rows: white/shadow bevel, two pixels on either edge. */
        tst.w UI_MODE
        bne.s frame_edges_two
        move.b #0xc0,(%a0)
        move.b #3,-1(%a3)
        bra.s frame_next
frame_edges_two:
        move.b #0xc0,(%a1)
        move.b #3,-1(%a4)
        tst.w %d4
        bne.s frame_left_dark
        move.b #3,-1(%a3)
        bra.s frame_next
frame_left_dark:
        move.b #0xc0,(%a0)
frame_next:
        lea 80(%a0),%a0
        lea 80(%a1),%a1
        addq.w #1,%d5
        cmp.w %d3,%d5
        bls.w frame_row
        rts
/* Etched group: outer sunken bevel + exactly one inner raised line
 * (2 horizontal hires pixels / one scanline each). D0 y, D3 height. */
draw_group:
        move.w %d0,-(%sp)
        move.w %d3,-(%sp)
        moveq #2,%d1
        moveq #76,%d2
        moveq #1,%d4
        bsr.w draw_frame
        move.w (%sp)+,%d3
        moveq #0,%d0
        move.w (%sp)+,%d0
        addq.w #1,%d0
        mulu.w #80,%d0
        addq.w #2,%d0
        lea 0x7c000,%a0
        adda.w %d0,%a0
        lea 0x74000,%a1
        adda.w %d0,%a1
        subq.w #3,%d3
        moveq #0,%d5
inner_row:
        tst.w %d5
        beq.s inner_top
        cmp.w %d3,%d5
        beq.s inner_bottom
        tst.w UI_MODE
        beq.s inner_mono
        move.b #0xf0,(%a1)
        move.b #0x0f,75(%a1)
        move.b #0x0c,75(%a0)
        bra.s inner_next
inner_mono:
        move.b #0xf0,(%a0)
        move.b #0x0f,75(%a0)
        bra.s inner_next
inner_top:
        moveq #0,%d6
        bra.s inner_fill
inner_bottom:
        moveq #-1,%d6
inner_fill:
        tst.w UI_MODE
        bne.s inner_color
        moveq #-1,%d6
inner_color:
        movea.l %a0,%a3
        movea.l %a1,%a4
        moveq #75,%d1
inner_byte:
        move.b %d6,(%a3)+
        tst.w UI_MODE
        beq.s inner_one
        move.b #-1,(%a4)+
inner_one:
        dbra %d1,inner_byte
        tst.w UI_MODE
        beq.s inner_next
        tst.w %d5
        bne.s inner_right
        move.b #0xc0,(%a0)           /* outer black left */
        bra.s inner_next
inner_right:
        move.b #0xfc,75(%a0)         /* outer white right */
inner_next:
        lea 80(%a0),%a0
        lea 80(%a1),%a1
        addq.w #1,%d5
        cmp.w %d3,%d5
        bls.s inner_row
        rts
/* D0 border y, D1=count-1, A2=label; clear both top bevel rows. */
group_title:
        move.w %d0,%d4
        mulu.w #80,%d0
        addq.w #3,%d0
        lea 0x7c000,%a0
        adda.w %d0,%a0
        lea 0x74000,%a1
        adda.w %d0,%a1
group_gap:
        clr.b (%a0)+
        clr.b 79(%a0)
        tst.w UI_MODE
        beq.s group_gap_next
        clr.b (%a1)+
        clr.b 79(%a1)
group_gap_next:
        dbra %d1,group_gap
        moveq #0,%d0
        move.w %d4,%d0
        subq.w #4,%d0
        moveq #4,%d1
        bra.w draw_text
/* D0 y, D1 x(byte), A2 text: original 8x8 ROM font, black on gray. */
draw_text:
        mulu.w #80,%d0
        add.w %d1,%d0
        lea 0x7c000,%a0
        adda.w %d0,%a0
text_char:
        moveq #0,%d1
        move.b (%a2)+,%d1
        beq.s text_done
        lsl.w #3,%d1
        lea 0x67394,%a1
        adda.w %d1,%a1
        movea.l %a0,%a3
        moveq #7,%d2
text_glyph:
        move.b (%a1)+,(%a3)
        lea 80(%a3),%a3
        dbra %d2,text_glyph
        addq.l #1,%a0
        bra.s text_char
text_done:rts
clear2:
        lea 0x74000,%a0
        move.w #3999,%d0
clear2_loop:
        clr.l (%a0)+
        dbra %d0,clear2_loop
        rts
_ui_cleanup:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        lea 0xdff000,%a6
        tst.w UI_MODE
        beq.s cleanup_one
        move.w #0x1a0,0x96(%a6)
        bsr.w clear2
        jsr 0x65aa8                    /* original clear plane1 */
        lea 0x78e08,%a0
        move.l #0xfffffffe,(%a0)+      /* restore original 12-byte copperlist */
        moveq #60,%d0                /* all expanded copper and sprite scratch */
clear_copper:
        clr.l (%a0)+
        dbra %d0,clear_copper
        clr.w 0x1a2(%a6)
        clr.w 0x1a4(%a6)
        clr.w 0x1a6(%a6)
        move.l #0x78e00,0x80(%a6)
        move.w #0x9200,0x100(%a6)
        move.l 0x67898,0x180(%a6)     /* original color0+color1 */
        clr.l 0x184(%a6)              /* unused original colors 2,3 */
        move.w #1,0x88(%a6)
        move.w #0x8180,0x96(%a6)
        bra.s cleanup_done
cleanup_one:
        jsr 0x65aa8
        move.l 0x67898,0x180(%a6)
cleanup_done:
        lea UI_MODE,%a0
        clr.l (%a0)                  /* UI_MODE and UI_SELECTED */
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
/* Same C ABI as original XOR cursor. Sprite mode doesn't touch either plane.
 * Fallback replays original eight-byte prologue and rejoins unchanged body. */
_ui_cursor:
        tst.w UI_MODE
        bne.s sprite_move
        link.w %a6,#0
        movem.l %d2-%d4,-(%sp)
        jmp 0x658c0
sprite_move:
        movem.l %d2-%d4,-(%sp)
        move.l 16(%sp),%d0           /* high-res mouse x */
        lsr.w #1,%d0                  /* sprite lores x */
        addi.w #127,%d0              /* DIWSTRT=129, hotspot -2 */
        move.w %d0,%d1
        andi.w #1,%d1
        lsr.w #1,%d0
        move.l 20(%sp),%d2           /* y */
        addi.w #43,%d2               /* DIWSTRT=44, hotspot -1 */
        move.w %d2,%d3
        addi.w #16,%d3
        lsl.w #8,%d2
        or.w %d0,%d2
        lsl.w #8,%d3
        or.w %d1,%d3
        swap %d2
        move.w %d3,%d2
        /* During an event the old/new cursor can be called at any beam
           position. Update only outside the visible sprite range. */
sprite_vblank:
        move.l 0xdff004,%d0
        andi.l #0x1ff00,%d0
        cmpi.l #0xf3ff,%d0
        bls.s sprite_vblank
        move.l %d2,0x78e80
        movem.l (%sp)+,%d2-%d4
        rts
        .even
sprite_bitmap: /* 64-byte pointer matrix from user-supplied OS2.x preferences */
        .incbin "pointer.bin"
        .even
title: .asciz "A26x0 Boot Menu"
info_title: .asciz "System Info"
boot_text: .asciz "Boot"
        .even
cycle_arrow: .word 0x0fe0,0x1830,0x1830,0x18fc,0x1878,0x1830,0x1800,0x1800,0x1830,0x0fe0
prompt: .asciz "Boot with CPU:"
ui_cpu000: .asciz "68000 (motherboard)"
ui_cpu020: .asciz "68020 (accelerator)"
ui_cpu030: .asciz "68030 (accelerator)"
        .even

        .even

