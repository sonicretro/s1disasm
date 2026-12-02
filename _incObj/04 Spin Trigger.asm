; ===========================================================================
; ----------------------------------------------------------------------------
; Object 04 - Force spin trigger (ported from Sonic 2)
; ----------------------------------------------------------------------------

strigger_bit_size0:		equ 0	
strigger_bit_size1:		equ 1	
strigger_bit_horizontal:	equ 2

strigger_size:	equ objoff_32	; hitbox size of spin trigger divided by 2
strigger_passed:	equ objoff_34	; flag set if spin trigger has been passed

; ----------------------------------------------------------------------------

SpinTrigger:
		moveq	#0,d0					; clear d0
		move.b	obRoutine(a0),d0			; get routine counter
		move.w	STrigger_Index(pc,d0.w),d1		; find current entry in jump table
		jsr	STrigger_Index(pc,d1.w)			; jump there and return
; ----------------------------------------------------------------------------

		out_of_range.w	DeleteObject
	if DebugPathSwappers
		tst.w	(f_debugcheat).w			; is debug cheat enabled?
		bne.w	DisplaySprite				; if yes, make spin triggers visible
	endif
		rts

; ===========================================================================

STrigger_Index: dc.w	STrigger_Init-STrigger_Index		; 0
		dc.w	STrigger_MainX-STrigger_Index		; 2
		dc.w	STrigger_MainY-STrigger_Index		; 4
; ===========================================================================

STrigger_Init:	; Routine 0
		addq.b	#2,obRoutine(a0)			; set to Strigger_MainX
		move.l	#Map_PathSwapper,obMap(a0)		; set mappings for debug display
		move.w	#ArtTile_Ring|Tile_Pal2,obGfx(a0)	; use ring graphics for debug display
		ori.b	#sprite_cam_field,obRender(a0)		; set to playfield positioning mode
		move.b	#32/2,obActWid(a0)			; set sprite display width
		move.b	#5,obPriority(a0)			; set sprite priority

		move.b	obSubtype(a0),d0			; get subtype of spin trigger
		btst	#strigger_bit_horizontal,d0		; is horizontal orientation bit set?
		beq.s	STrigger_Init_CheckX			; if yes, branch
; ----------------------------------------------------------------------------

STrigger_Init_CheckY:
		addq.b	#2,obRoutine(a0)			; set to STrigger_MainY
		andi.w	#7,d0					; limit to frame IDs 4-7
		move.b	d0,obFrame(a0)				; set frame ID
		andi.w	#1<<strigger_bit_size0|1<<strigger_bit_size1,d0	; limit to 4 sizes
		add.w	d0,d0					; double for word-based indexing
		move.w	STrigger_Sizes(pc,d0.w),strigger_size(a0)	; get trigger size of spin trigger

		move.w	obY(a0),d1				; get Y-pos of spin trigger
		lea	(v_player).w,a1				; load Sonic player object
		cmp.w	obY(a1),d1				; was Sonic below spin trigger as it spawned?
		bhs.w	STrigger_MainY				; if not, branch
		st.b	strigger_passed(a0)			; already set "spin trigger passed" flag
		bra.w	STrigger_MainY				; advance to main logic

; ===========================================================================
STrigger_Sizes:	; These size definitions are /2 (halved)
		dc.w   $20	; 0
		dc.w   $40	; 1
		dc.w   $80	; 2
		dc.w  $100	; 3
; ===========================================================================

STrigger_Init_CheckX:
		andi.w	#1<<strigger_bit_size0|1<<strigger_bit_size1,d0	; limit to frame IDs 0-3
		move.b	d0,obFrame(a0)				; set frame ID
		add.w	d0,d0					; double for word-based indexing
		move.w	STrigger_Sizes(pc,d0.w),strigger_size(a0)	; get trigger size of spin trigger

		move.w	obX(a0),d1				; get X-pos of spin trigger
		lea	(v_player).w,a1				; load Sonic player object
		cmp.w	obX(a1),d1				; was Sonic to the right of the spin trigger as it spawned?
		bhs.s	STrigger_MainX				; if not, branch
		st.b	strigger_passed(a0)			; already set "spin trigger passed" flag
; ----------------------------------------------------------------------------

STrigger_MainX:	; Routine 2
		tst.w	(v_debuguse).w				; is debug mode currently active?
		bne.s	.return					; if yes, disable interaction

		move.w	obX(a0),d1				; get X-pos of spin trigger
		lea	(v_player).w,a1				; load Sonic player object
		tst.b	strigger_passed(a0)			; has spin trigger already been passed?
		bne.s	STrigger_MainX_Alt			; if yes, branch to alternate handler

		cmp.w	obX(a1),d1				; is Sonic to the right of the spin trigger?
		bhi.s	.return					; if not, don't trigger spin
		st.b	strigger_passed(a0)			; set "spin trigger passed" flag

		move.w	obY(a0),d2				; get Y-pos of spin trigger
		move.w	d2,d3					; copy Y-pos
		move.w	strigger_size(a0),d4			; get trigger size for spin trigger
		sub.w	d4,d2					; d2 = top Y-pos of trigger
		add.w	d4,d3					; d3 = bottom Y-pos of trigger
		move.w	obY(a1),d4				; get Sonic's Y-po
		cmp.w	d2,d4					; is Sonic below the top trigger?
		blt.s	.return					; if not, branch
		cmp.w	d3,d4					; is Sonic above the bottom trigger?
		bge.s	.return					; if not, branch

		btst	#sprite_xflip_bit,obRender(a0)		; is the spin trigger mirrored?
		bne.s	.disable				; if so, branch

		st.b	(f_forcespin).w				; enable forced spin mode
		bra.s	STrigger_ForceSpin			; make Sonic spin

	.disable:
		sf.b	(f_forcespin).w				; disable forced spin mode

	.return:
		rts						; return
; ===========================================================================

STrigger_MainX_Alt:
		cmp.w	obX(a1),d1				; is Sonic to the left of the spin trigger again?
		bls.s	.return					; if not, don't trigger spin
		sf.b	strigger_passed(a0)			; clear "spin trigger passed" flag

		move.w	obY(a0),d2				; get Y-pos of spin trigger
		move.w	d2,d3					; copy Y-pos
		move.w	strigger_size(a0),d4			; get trigger size for spin trigger
		sub.w	d4,d2					; d2 = top Y-pos of trigger
		add.w	d4,d3					; d3 = bottom Y-pos of trigger
		move.w	obY(a1),d4				; get Sonic's Y-pos
		cmp.w	d2,d4					; is Sonic below the top trigger?
		blt.s	.return					; if not, branch
		cmp.w	d3,d4					; is Sonic above the bottom trigger?
		bge.s	.return					; if not, branch

		btst	#sprite_xflip_bit,obRender(a0)		; is the spin trigger mirrored?
		beq.s	.disable				; if not, branch

		st.b	(f_forcespin).w				; enable forced spin mode
		bra.s	STrigger_ForceSpin			; make Sonic spin

	.disable:
		sf.b	(f_forcespin).w				; disable forced spin mode

	.return:
		rts						; return
; ===========================================================================

STrigger_ForceSpin:
		btst	#status_rolling_bit,obStatus(a1)	; is Sonic already in a ball state?
		beq.s	.dospin					; if not, branch
		rts						; return

	.dospin:
	if FixBugs
		; See Sonic_ChkRoll for an explanation of this fix.
		move.b	#fr_Roll1,obFrame(a0)			; force Sonic into his first rolling frame
	endif
		bset	#status_rolling_bit,obStatus(a1)	; set rolling flag
		move.b	#sonic_roll_height,obHeight(a1)		; set Sonic's hitbox height to rolling size
		move.b	#sonic_roll_width,obWidth(a1)		; set Sonic's hitbox width to rolling size
		move.b	#id_Roll,obAnim(a1)			; use "rolling" animation
		addq.w	#sonic_height-sonic_roll_height,obY(a1)	; adjust Y-position to align Sonic to the floor
		move.w	#sfx_Roll,d0				; set rolling sound
		jmp	(QueueSound2).l				; play it
; ===========================================================================

STrigger_MainY:	; Routine 4
		tst.w	(v_debuguse).w				; is debug mode currently active?
		bne.s	.return					; if yes, disable interaction

		move.w	obY(a0),d1				; get Y-pos of spin trigger
		lea	(v_player).w,a1				; load Sonic player object
		tst.b	strigger_passed(a0)			; has spin trigger already been passed?
		bne.s	STrigger_MainY_Alt			; if yes, branch to alternate handler

		cmp.w	obY(a1),d1				; is Sonic below the spin trigger?
		bhi.s	.return					; if not, don't trigger spin
		st.b	strigger_passed(a0)			; set "spin trigger passed" flag

		move.w	obX(a0),d2				; get X-pos of spin trigger
		move.w	d2,d3					; copy X-pos
		move.w	strigger_size(a0),d4			; get trigger size for spin trigger
		sub.w	d4,d2					; d2 = left X-pos of trigger
		add.w	d4,d3					; d3 = right X-pos of trigger
		move.w	obX(a1),d4				; get Sonic's X-pos
		cmp.w	d2,d4					; is Sonic to the right of the left trigger?
		blt.s	.return					; if not, branch
		cmp.w	d3,d4					; is Sonic to the left of the right trigger?
		bge.s	.return					; if not, branch

	if FixBugs
		; Horizontal spin triggers use the X flip bit to determine the entrace/exit,
		; it was probably intended to use the Y flip flag instead to make the mirroring check perpendicular to the trigger,
		; the code was likely just copy pasted from the vertical trigger.
		btst	#sprite_yflip_bit,obRender(a0)		; is the spin trigger mirrored?
	else
		btst	#sprite_xflip_bit,obRender(a0)		; is the spin trigger mirrored?
	endif
		bne.s	.disable				; if so, branch

		st.b	(f_forcespin).w				; enable forced spin mode
		bra.w	STrigger_ForceSpin			; make Sonic spin

	.disable:
		sf.b	(f_forcespin).w				; disable forced spin mode

	.return:
		rts						; return
; ===========================================================================

STrigger_MainY_Alt:
		cmp.w	obY(a1),d1				; is Sonic above the spin trigger again?
		bls.s	.return					; if not, don't trigger spin
		sf.b	strigger_passed(a0)			; clear "spin trigger passed" flag

		move.w	obX(a0),d2				; get X-pos of spin trigger
		move.w	d2,d3					; copy X-pos
		move.w	strigger_size(a0),d4			; get trigger size for spin trigger
		sub.w	d4,d2					; d2 = left X-pos of trigger
		add.w	d4,d3					; d3 = right X-pos of trigger
		move.w	obX(a1),d4				; get Sonic's X-pos
		cmp.w	d2,d4					; is Sonic to the right of the left trigger?
		blt.s	.return					; if not, branch
		cmp.w	d3,d4					; is Sonic to the left of the right trigger?
		bge.s	.return					; if not, branch

	if FixBugs
		; See above fix.
		btst	#sprite_yflip_bit,obRender(a0)		; is the spin trigger mirrored?
	else
		btst	#sprite_xflip_bit,obRender(a0)		; is the spin trigger mirrored?
	endif
		beq.s	.disable				; if not, branch

		st.b	(f_forcespin).w				; enable forced spin mode
		bra.w	STrigger_ForceSpin			; make Sonic spin

	.disable:
		sf.b	(f_forcespin).w				; disable forced spin mode

	.return:
		rts						; return
; ===========================================================================