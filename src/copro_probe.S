/* Menu-only coprocessor qualification prototype. Not integrated into ROM.
 * Precondition: supported A2620/2630 monitor in 68020/68030 supervisor,
 * low CHIP mapped and VBR=0. MMU mode requires known standard hardware.
 * D0 statuses: 0 refused, 1 not detected (initial F-line), 2 68881 or
 * MMU present disabled, 3 68882 or MMU present enabled, 4 unknown/fault.
 * No operating system, no memory allocation, no automatic normal-boot path. */
        .text
        .even
        .globl _probe_fpu,_probe_mmu
_probe_fpu:
        move.w  %sr,-(%sp)
        movem.l %d1-%d7/%a0-%a6,-(%sp)
        moveq   #0,%d7
        bra.s   shared
_probe_mmu:
        move.w  %sr,-(%sp)
        movem.l %d1-%d7/%a0-%a6,-(%sp)
        moveq   #1,%d7
shared:
        /* S=1, M=0 and no trace. This is a monitor-only routine. */
        move.w  %sr,%d1
        andi.w  #0xf000,%d1
        cmpi.w  #0x2000,%d1
        bne.w   refuse
        movec   %vbr,%a0
        cmpa.l  #0,%a0
        bne.w   refuse
        ori.w   #0x0700,%sr
        lea     -576(%sp),%sp    /* two 256B frames, vector originals */
        movea.l %sp,%a5          /* known stack after allocation */
        lea     vectors(%pc),%a4
        lea     512(%a5),%a3
        lea     exception(%pc),%a2
        moveq   #12,%d3
install:
        moveq   #0,%d2
        move.w  (%a4)+,%d2
        movea.l %d2,%a0
        move.l  (%a0),(%a3)+
        move.l  %a2,(%a0)
        dbra    %d3,install
        moveq   #0,%d6           /* no valid original coprocessor frame */
        movea.l %a5,%a0
        tst.l   %d7
        bne.s   mmu
        fsave   (%a0)           /* all original state saved first */
        moveq   #1,%d6
        tst.b   (%a0)           /* version zero is NULL */
        bne.s   classify
        /* Null frame means programmer's model is in reset state. FNOP
           enters idle state. Restore original null frame afterwards. */
        fnop
        lea     256(%a5),%a0
        fsave   (%a0)
classify:
        moveq   #4,%d0
        tst.b   (%a0)
        beq.s   fpu_restore
        move.b  1(%a0),%d1
        cmpi.b  #0x18,%d1
        beq.s   probe_fpu881
        cmpi.b  #0xb4,%d1
        beq.s   probe_fpu881
        cmpi.b  #0x38,%d1
        beq.s   probe_fpu882
        cmpi.b  #0xd4,%d1
        bne.s   fpu_restore
probe_fpu882: moveq   #3,%d0
        bra.s   fpu_restore
probe_fpu881: moveq   #2,%d0
fpu_restore:
        moveq   #2,%d6           /* do not retry failed restore */
        frestore (%a5)
        bra.s   cleanup
mmu:
        /* Read TC only. Same opcode as stock monitor at $66A54. */
        pmove   %tc,(%a0)
        moveq   #2,%d0
        tst.l   (%a0)           /* TC bit31 enable */
        bpl.s   cleanup
        moveq   #3,%d0
        bra.s   cleanup
exception:
        /* All synchronous 020/030 exception frames start SR, PC, vector/format.
           Do not RTE/retry faulting coprocessor instruction. Synchronous
           exceptions stay on the supervisor stack; no master/trace allowed. */
        move.w  6(%sp),%d1
        andi.w  #0x0fff,%d1
        movea.l %a5,%sp
        moveq   #4,%d0
        tst.l   %d6
        bne.s   later_fault
        cmpi.w  #44,%d1         /* initial F-line only: not detected */
        bne.s   cleanup
        moveq   #1,%d0
        bra.s   cleanup
later_fault:
        cmpi.l  #1,%d6           /* valid original frame, one restore attempt */
        beq.s   fpu_restore
cleanup:
        lea     vectors(%pc),%a4
        lea     512(%a5),%a3
        moveq   #12,%d3
restore_vectors:
        moveq   #0,%d2
        move.w  (%a4)+,%d2
        movea.l %d2,%a0
        move.l  (%a3)+,(%a0)
        dbra    %d3,restore_vectors
        lea     576(%sp),%sp
        bra.s   finished
refuse: moveq   #0,%d0
finished:
        movem.l (%sp)+,%d1-%d7/%a0-%a6
        move.w  (%sp)+,%sr
        rts
vectors:
        .word 8,16,44,52,56,192,196,200,204,208,212,216,220
        .even
