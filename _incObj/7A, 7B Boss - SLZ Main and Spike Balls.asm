; ===========================================================================
; ---------------------------------------------------------------------------
; Object 7A - Eggman (SLZ)
; ---------------------------------------------------------------------------

BossStarLight_Delete:
		jmp	(DeleteObject).l
; ===========================================================================

BossStarLight:
		moveq	#0,d0
		move.b	obRoutine(a0),d0 			; copy object routine
		move.w	BossStarLight_Index(pc,d0.w),d1 	; use the object routine index and BossStarLight_Index to calculate our offset
		jmp	BossStarLight_Index(pc,d1.w) 		; jump into the table and use our offset to pick a routine in the index to go to
; ===========================================================================
BossStarLight_Index:
		dc.w BossStarLight_Main-BossStarLight_Index
		dc.w BossStarLight_ShipMain-BossStarLight_Index
		dc.w BossStarLight_FaceMain-BossStarLight_Index
		dc.w BossStarLight_FlameMain-BossStarLight_Index
		dc.w BossStarLight_PipeMain-BossStarLight_Index

BossStarLight_SeesawList:	equ objoff_2A 			; location within boss object to store a list of all seesaw objects
BossStarLight_ParentObj:	equ objoff_34 			; Pointer to main boss controller
BossStarLight_SeesawSide:	equ objoff_3A			; stores basic value of which side of the saw the spike ball is on, doubled for word-traversal
BossStarLight_GenericTimer:	equ objoff_3C 			; timer for how many frames to do an action, whether its wait for explosions, or to move in a direction
BossStarLight_SineCounter:	equ objoff_3F 			; sine counter for bobbing motion
; ===========================================================================

BossStarLight_ObjData:
		; routine number, animation, priority
		dc.b 2,	0, 4
		dc.b 4,	1, 4
		dc.b 6,	7, 4
		dc.b 8,	0, 3
; ===========================================================================

BossStarLight_Main:
		move.w	#boss_slz_x+$188,obX(a0) 		; set render position based on screen position + offset
		move.w	#boss_slz_y+$18,obY(a0)
		move.w	obX(a0),obBossX(a0) 			; copy to boss position using scratch RAM (objoff_30 and 38 respectively)
		move.w	obY(a0),obBossY(a0)
		move.b	#col_48x48|col_boss,obColType(a0) 	; set collision type: TTSS SSSS. T bits are for type, S is size of collision using table in sub ReactToItem.asm
		move.b	#8,obBossHits(a0) 			; set number of hits to 8
		lea	BossStarLight_ObjData(pc),a2 		; load routine data address
		movea.l	a0,a1 					; copy boss object address into a1 so that LoadBoss on pass 1 uses the main boss object
		moveq	#3,d1 					; 4 slots of ObjData, so to load properly we must loop 4 times
		bra.s	BossStarLight_LoadBoss
; ===========================================================================

BossStarLight_Loop:
		jsr	(FindNextFreeObj).l 			; are there any free objects?
		bne.s	BossStarLight_Done			; no, leave early
		_move.b	#id_BossStarLight,obID(a1) 		; set object ID for this slot
		move.w	obX(a0),obX(a1) 			; set object position to boss position
		move.w	obY(a0),obY(a1)

BossStarLight_LoadBoss:
		bclr	#status_xflip_bit,obStatus(a0) 		; clear the X orientation bit
		clr.b	ob2ndRout(a1) 				; clear second routine status (ShipIndex below)
		move.b	(a2)+,obRoutine(a1) 			; load first objData byte and increment
		move.b	(a2)+,obAnim(a1)
		move.b	(a2)+,obPriority(a1)
		move.l	#Map_Eggman,obMap(a1) 			; load mappings and graphics for the object
		move.w	#ArtTile_Eggman,obGfx(a1)
		move.b	#sprite_cam_field,obRender(a1) 		; set the object to position based on where it is in the level and not a static position on screen
		move.b	#64/2,obActWid(a1) 			; define horizontal width radius (used to hide objects when they leave the screen space)

; objoff_34 is used here as a reference back to the main boss controller.
; This is because when we are in ExecuteObjects, a0 is set to each object and sub objects own slot, so we need a way to find the original boss object.
; On the first loop, this copies the address to itself, but the other loops are what it was intended for.
		move.l	a0,BossStarLight_ParentObj(a1)

		dbf	d1,BossStarLight_Loop			; repeat sequence 3 more times

; loc_1895C:
BossStarLight_Done:
	if FixBugs
		lea	(v_lvlobjspace).w,a1 			; load level object space address
	else
		lea	(v_objspace+object_size*1).w,a1 	; Nonsensical starting point, since dynamic object allocations begin at v_lvlobjspace.
	endif
		lea	BossStarLight_SeesawList(a0),a2 	; load some scratch RAM from the boss object into a2 to keep track of seesaws
		moveq	#id_Seesaw,d0
	if FixBugs
		moveq	#(v_lvlobjend-v_lvlobjspace)/object_size-1,d1
	else
		moveq	#(v_objspace_end-(v_objspace+object_size*1))/object_size/2-1,d1	; Nonsensical length, it only covers the first half of object RAM.
	endif

; loc_18968:
BossStarLight_CheckSaws:
		cmp.b	obID(a1),d0 				; is the object a seesaw?
		bne.s	.skip 					; no, skip
		tst.b	obSubtype(a1) 				; does the seesaw have a ball on it? (object subtype 00 contains a ball)
		beq.s	.skip 					; yes, skip
		move.w	a1,(a2)+ 				; no ball, so move object address into the scratch RAM and increment, we are storing pointers to seesaws with no balls

; loc_18974:
.skip:
		adda.w	#object_size,a1 			; move the pointer forward one object size ($40 bytes, this means scanning all of the lvlobjspace to look for seesaws)
		dbf	d1,BossStarLight_CheckSaws 		; keep looking for saws

BossStarLight_ShipMain:	; Routine 2
		moveq	#0,d0
		move.b	ob2ndRout(a0),d0 			; load secondary routine index of current object slot
		move.w	BossStarLight_ShipIndex(pc,d0.w),d0 	; use the secondary object routine index and ShipIndex to calculate our offset
		jsr	BossStarLight_ShipIndex(pc,d0.w) 	; jump into the table and use our offset to pick a routine in the index to go to
		lea	(Ani_Eggman).l,a1
		jsr	(AnimateSprite).l

; obStatus stores the logical bits, but obRender is visual bits, so this simply moves them from one to the other

		moveq	#status_xflip|status_yflip,d0 		; move first 2 bits into d0
		and.b	obStatus(a0),d0 			; AND with obStatus so now d0 contains X and Y logical flip bits only
		andi.b	#~(sprite_xflip|sprite_yflip),obRender(a0) ; clear the x and y flip

		static_assert (sprite_xflip=status_xflip),ASSERT_CONSTANTS_EQ
		static_assert (sprite_yflip=status_yflip),ASSERT_CONSTANTS_EQ

		or.b	d0,obRender(a0) 			; OR the two together, so now DisplaySprite has X and Y orientation and above render bits
		jmp	(DisplaySprite).l
; ===========================================================================
BossStarLight_ShipIndex:
		dc.w BSLZ_ShipStart-BossStarLight_ShipIndex
		dc.w BSLZ_ShipMove-BossStarLight_ShipIndex
		dc.w BSLZ_MakeBall-BossStarLight_ShipIndex
		dc.w BSLZ_Explode-BossStarLight_ShipIndex
		dc.w BSLZ_Recover-BossStarLight_ShipIndex
		dc.w BSLZ_Escape-BossStarLight_ShipIndex
; ===========================================================================

; loc_189B8:
BSLZ_ShipStart:
		move.w	#-$100,obVelX(a0) 			; start moving to the left
		cmpi.w	#boss_slz_x+$120,obBossX(a0) 		; have we reached our left bound?
		bhs.s	BSLZ_ShipUpdate 			; no, keep moving
		addq.b	#2,ob2ndRout(a0) 			; advance object routine index, so now we go to ShipMove

; loc_189CA:
BSLZ_ShipUpdate:
		bsr.w	BossMove
		move.b	BossStarLight_SineCounter(a0),d0
		addq.b	#2,BossStarLight_SineCounter(a0) 	; increment sine counter by 2 (to iterate through the sine table)
		jsr	(CalcSine).l 				; unlike GHZ, this starts at 2 instead of 0
		asr.w	#6,d0 					; shift right 6 bits (divide by 64), keeping signed number status
		add.w	obBossY(a0),d0 				; offset Y position with sine value
		move.w	d0,obY(a0) 				; set the Y to the "bob" that was calculated
		move.w	obBossX(a0),obX(a0)			; copy X position
		bra.s	BSLZ_StatusUpdate
; ===========================================================================

; loc_189EE:
BSLZ_MoveUpdate:
		bsr.w	BossMove
		move.w	obBossY(a0),obY(a0)
		move.w	obBossX(a0),obX(a0)

; loc_189FE:
BSLZ_StatusUpdate:
		cmpi.b	#6,ob2ndRout(a0) 			; are we exploding?
		bhs.s	.exit 					; yes, exit

		static_assert (status_defeated_bit=7),ASSERT_BIT_EQ_7

		tst.b	obStatus(a0)				; has Eggman's defeated flag been set (bit 7)?
		bmi.s	BSLZ_Defeated				; if yes (negative number) branch
		tst.b	obColType(a0)				; is the boss hittable?
		bne.s	.exit					; if not, leave
		tst.b	obBossFlash(a0)				; is this a non-zero value (collision disabled if so, must mean boss is already flashing)
		bne.s	.flash					; we are flashing already, skip ahead
		move.b	#$20,obBossFlash(a0)			; set number of times to flash
		move.w	#sfx_HitBoss,d0
		jsr	(QueueSound2).l				; play boss damage sound

; loc_18A28:
.flash:
		lea	(v_palette+$22).w,a1 			; load 2nd palette, 2nd entry
		moveq	#0,d0					; move 0 (black) to d0
		tst.w	(a1)        				; is the color here black? This is a cool trick, since tst will set its flags based on if the value is 0. What color is black? All 0s!
		bne.s	.writeColor   				; if not black, already white, so branch
		move.w	#cWhite,d0				; move 0EEE (white) to d0

; loc_18A36:
.writeColor:
		move.w	d0,(a1)					; load color stored in d0
		subq.b	#1,obBossFlash(a0) 			; subtract 1 from flash timer
		bne.s	.exit 					; keep flashing if obBossFlash is not 0
		move.b	#col_48x48|col_boss,obColType(a0) 	; restore collision, the timer has hit 0

; locret_18A44:
.exit:
		rts
; ===========================================================================

; loc_18A46:
BSLZ_Defeated:
		moveq	#100,d0
		bsr.w	AddPoints
		move.b	#6,ob2ndRout(a0)			; set object routine to BSLZ_Recover
		move.b	#120,BossStarLight_GenericTimer(a0)     ; set the boss timer
		clr.w	obVelX(a0)				; stop moving horizontally
		rts
; ===========================================================================

; loc_18A5E:
BSLZ_ShipMove:
		move.w	obBossX(a0),d0 				; move boss position for later comparison
		move.w	#$200,obVelX(a0)			; set X velocity (moving right)
		btst	#status_xflip_bit,obStatus(a0)		; is our X flipped?
		bne.s	.checkRight				; if yes, branch
		neg.w	obVelX(a0)				; reverse direction
		cmpi.w	#boss_slz_x+8,d0			; have we reached the left bound?
		bgt.s	.dropSetup				; no, keep moving
		bra.s	.flip					; yes, flip
; ===========================================================================

; loc_18A7C:
.checkRight:
		cmpi.w	#boss_slz_x+$138,d0			; have we reached this right bound?
		blt.s	.dropSetup				; no, keep moving to the right

; loc_18A82:
.flip:
		bchg	#status_xflip_bit,obStatus(a0)		; set X flip bit to 0

; loc_18A88:
.dropSetup:
		move.w	obX(a0),d0				; get current X position

; This line sets d1 to $FFFFFFFF (2s complement for -1). The reason they do this is because when we looked through the object RAM for the level
; and found seesaws, we only stored their addresses as words, meaning the top 2 bytes were not stored.
; Now, the full address can be rebuilt by adding $FFFF with the lower two bytes that were stored in a2, since that is where it lives in RAM.

		moveq	#-1,d1
		moveq	#2,d2					; set number of seesaws to 3
		lea	BossStarLight_SeesawList(a0),a2		; load seesaw list
		moveq	#$28,d4					; set up seesaw pixel offset
		tst.w	obVelX(a0)				; are we moving to the right?
		bpl.s	.findSeesaw				; if yes, skip ahead
		neg.w	d4					; if no, flip to negative. this is the logic that determines what side of the seesaw the ball is dropped on depending on direction
; loc_18A9E:
.findSeesaw:
		move.w	(a2)+,d1				; grab seesaw address and put it into d1
		movea.l	d1,a3					; move seesaw into a3 as a full address
		btst	#status_on_object_bit,obStatus(a3)	; is Sonic on this object?
		bne.s	.skip					; if yes, branch
		move.w	obX(a3),d3				; get the x position of the seesaw
		add.w	d4,d3					; add the offset to the seesaw
		sub.w	d0,d3					; remove the boss x
		beq.s	.prepDrop				; are we aligned over the drop point of the seesaw? if yes, branch

; loc_18AB4:
.skip:
		dbf	d2,.findSeesaw

		move.b	d2,obSubtype(a0)			; fell through after looping through all 3 seesaws, no seesaw met the conditions during this check
		bra.w	BSLZ_ShipUpdate
; ===========================================================================

; loc_18AC0:
.prepDrop:
		move.b	d2,obSubtype(a0)			; store whichever seesaw we are over and is valid in a0
		addq.b	#2,ob2ndRout(a0)			; increment routine to MakeBall
		move.b	#40,BossStarLight_GenericTimer(a0)	; wait 40 frames
		bra.w	BSLZ_ShipUpdate
; ===========================================================================

; BossStarLight_MakeBall:
BSLZ_MakeBall:
		cmpi.b	#40,BossStarLight_GenericTimer(a0)	; have we waited 40 frames?
		bne.s	.subtractTime				; no, come back later
		moveq	#-1,d0					; set d0 to $FFFFFFFF
		move.b	obSubtype(a0),d0			; move seesaw subtype
		ext.w	d0					; sign extend lower byte of d0 into upper byte (the word)
		bmi.s	.abortDrop				; check bit 15. is there a seesaw here? if so, it would be a non negative value. (potential failsafe?)
		subq.w	#2,d0					; subtract 2 from d0
		neg.w	d0					; negate d0 to get back to a positive value
		add.w	d0,d0					; multiply by 2 to get the correct offset in the seesaw list (since each entry is a word)
		lea	BossStarLight_SeesawList(a0),a1		; load lists of found and valid seesaws into a1
		move.w	(a1,d0.w),d0				; get the address of the seesaw number we are over by using the index we just made in d0, and put it back in d0
		movea.l	d0,a2					; move the address of the seesaw into a2
	if FixBugs
		lea	(v_lvlobjspace).w,a1			; load level object space address
		moveq	#(v_lvlobjend-v_lvlobjspace)/object_size-1,d1 ; number of objects to scan
	else
		lea	(v_objspace+object_size*1).w,a1 ; Nonsensical starting point, since dynamic object allocations begin at v_lvlobjspace.
		moveq	#(v_objspace_end-(v_objspace+object_size*1))/object_size/2-1,d1	; Nonsensical length, it only covers the first half of object RAM.
	endif

; loc_18AFA:
.checkForBall:
		cmp.l	BossSpikeball_SeesawPtr(a1),d0 		; has any previously scanned object already pointed to this seesaw address? (on first loop, no! so this won't be true)
		beq.s	.abortDrop				; if yes, branch
		adda.w	#object_size,a1				; move the pointer forward one object size ($40 bytes, this means scanning all of the lvlobjspace to look for seesaws with balls)
		dbf	d1,.checkForBall

		move.l	a0,-(sp)				; store boss object pointer on the stack and decrement (stack goes backwards!)
		lea	(a2),a0					; move seesaw into a0
		jsr	(FindNextFreeObj).l			; now look for a free slot after the seesaw object
		movea.l	(sp)+,a0				; restore boss object pointer and increment stack
		bne.s	.abortDrop				; did we find a free slot from FindNextFreeObj? was the Z flag set by NFree_Loop (beq)? if not, branch
		move.b	#id_BossSpikeball,obID(a1) 		; load spiked ball object
		move.w	obX(a0),obX(a1)				; set x and y of object to x and y of boss
		move.w	obY(a0),obY(a1)
		addi.w	#$20,obY(a1)				; offset y so that it comes out of the ball launcher
		move.b	obStatus(a2),obStatus(a1)		; copy seesaw status to ball
		move.l	a2,BossSpikeball_SeesawPtr(a1)		; store seesaw's address so that seesaw and ball are now linked

; loc_18B36:
.subtractTime:
		subq.b	#1,BossStarLight_GenericTimer(a0)	; subtract time
		beq.s	.abortDrop				; are we 0? time to start moving again
		bra.w	BSLZ_StatusUpdate
; ===========================================================================

; loc_18B40:
.abortDrop:
		subq.b	#2,ob2ndRout(a0)			; go back in the routine index to ShipMove
		bra.w	BSLZ_ShipUpdate
; ===========================================================================

; loc_18B48:
BSLZ_Explode:
		subq.b	#1,BossStarLight_GenericTimer(a0)	; are we done exploding?
		bmi.s	.transition				; yes, start transitioning to next routine/state (Recover)
		bra.w	BossDefeated
; ===========================================================================

; loc_18B52:
.transition:
		addq.b	#2,ob2ndRout(a0)			; advance routine to Recover
		clr.w	obVelY(a0)				; stop vertical movement
		bset	#status_xflip_bit,obStatus(a0)		; set the X flip bit so we are facing right
		bclr	#status_defeated_bit,obStatus(a0)	; clear the defeated flag
		clr.w	obVelX(a0)				; stop horizontal movement
		move.b	#-24,BossStarLight_GenericTimer(a0)	; set a timer for 24 frames
		tst.b	(v_bossstatus).w			; has boss been marked as defeated?
		bne.s	.skip					; yes, skip
		move.b	#1,(v_bossstatus).w			; no, mark it as defeated but not capsule opened

; loc_18B7C:
.skip:
		bra.w	BSLZ_StatusUpdate
; ===========================================================================

; loc_18B80:
BSLZ_Recover:
		addq.b	#1,BossStarLight_GenericTimer(a0)	; increment timer
		beq.s	.doneFalling				; if the timer has hit 0, branch here
		bpl.s	.timerPositive				; if the timer has hit a positive value, branch here
		addi.w	#$18,obVelY(a0)				; make Eggman fall a little faster
		bra.s	.exit
; ===========================================================================

; loc_18B90:
.doneFalling:
		clr.w	obVelY(a0)				; set velocity to 0, we are done falling
		bra.s	.exit
; ===========================================================================

; loc_18B96:
.timerPositive:
		cmpi.b	#32,BossStarLight_GenericTimer(a0)	; is the timer below 32?
		blo.s	.rise					; if yes, start to rise
		beq.s	.playMusic				; stop and play music
		cmpi.b	#42,BossStarLight_GenericTimer(a0)	; is the timer below 42?
		blo.s	.exit					; if yes, come back later (we are still going to recover)
		addq.b	#2,ob2ndRout(a0)			; increment routine to Escape
		bra.s	.exit
; ===========================================================================

; loc_18BAE:
.rise:
		subq.w	#8,obVelY(a0)				; slow down, eventually causing him to rise upwards (gives a smooth motion)
		bra.s	.exit
; ===========================================================================

; loc_18BB4:
.playMusic:
		clr.w	obVelY(a0)				; stop rising
		move.w	#bgm_SLZ,d0
		jsr	(QueueSound1).l				; play SLZ music

; loc_18BC2:
.exit:
		bra.w	BSLZ_MoveUpdate
; ===========================================================================

; loc_18BC6:
BSLZ_Escape:
		move.w	#$400,obVelX(a0)			; move to the right quickly
		move.w	#-$40,obVelY(a0)			; move up a little bit
		cmpi.w	#boss_slz_end,(v_limitright2).w		; have we finished scrolling to the right (reached level bounds)?
		bhs.s	.checkOffScreen				; if yes, branch
		addq.w	#2,(v_limitright2).w			; keep unlocking the bounds of the screen by 2 pixels
		bra.s	.flee
; ===========================================================================

; loc_18BE0:
.checkOffScreen:

		static_assert (sprite_rendered_bit=7),ASSERT_BIT_EQ_7

		tst.b	obRender(a0)				; has Eggman left the screen (is bit 7 clear)?
	if FixBugs
		bpl.s	BossStarLight_PopAndDelete		; yes, bit 7 is cleared, so we can delete the object (this leverages signed numbers!)
	else
		bpl.w	BossStarLight_Delete			; yes, bit 7 is cleared, so we can delete the object (this leverages signed numbers!)
	endif

; loc_18BE8:
.flee:
		bsr.w	BossMove
		bra.w	BSLZ_ShipUpdate

	if FixBugs
BossStarLight_PopAndDelete:
		; Avoid returning to BossStarLight_ShipMain to prevent a
		; display-and-delete bug.
		addq.l	#4,sp
		bra.w	BossStarLight_Delete
	endif
; ===========================================================================

BossStarLight_FaceMain:	; Routine 4
		moveq	#0,d0
		moveq	#1,d1					; set facenormal1 animation
		movea.l	BossStarLight_ParentObj(a0),a1		; load the main boss controller
		move.b	ob2ndRout(a1),d0			; load boss phase into d0
		cmpi.b	#6,d0					; are we in routine Explode or beyond?
		bmi.s	.checkHitState				; if not, boss is active, so branch
		moveq	#$A,d1					; set defeated animation
		bra.s	.writeAnim
; ===========================================================================

; loc_18C06:
.checkHitState:
		tst.b	obColType(a1)				; is the boss currently being hit?
		bne.s	.checkSonicState			; if not, check Sonic's state
		moveq	#5,d1					; set animation to facehit
		bra.s	.writeAnim
; ===========================================================================

; loc_18C10:
.checkSonicState:
		cmpi.b	#4,(v_player+obRoutine).w		; is Sonic in his hurt state?
		blo.s	.writeAnim				; if not, branch
		moveq	#4,d1					; set animation to facelaugh

; loc_18C1A:
.writeAnim:
		move.b	d1,obAnim(a0)				; move animation state into obAnim
		cmpi.b	#$A,d0					; are we currently in Escape state (d0 contains ob2ndRout from above)?
		bne.s	.skip					; if not, branch
		move.b	#6,obAnim(a0)				; set animation state to facepanic

		static_assert (sprite_rendered_bit=7),ASSERT_BIT_EQ_7

		tst.b	obRender(a0)				; has Eggman's face left the screen?
		bpl.w	BossStarLight_Delete			; if so, branch

; loc_18C32:
.skip:
		bra.s	BossStarLight_Animate
; ===========================================================================

BossStarLight_FlameMain:; Routine 6
		move.b	#8,obAnim(a0)				; set animation state to 8
		movea.l	BossStarLight_ParentObj(a0),a1		; load main boss controller
		cmpi.b	#$A,ob2ndRout(a1)			; are we currently in Escape state?
		bne.s	.checkMove				; if not, branch

		static_assert (sprite_rendered_bit=7),ASSERT_BIT_EQ_7

		tst.b	obRender(a0)				; has the flame left the screen?
		bpl.w	BossStarLight_Delete			; if so, branch
		move.b	#$B,obAnim(a0)				; set flame to escape flame
		bra.s	BossStarLight_Animate
; ===========================================================================

; loc_18C56:
.checkMove:
		cmpi.b	#8,ob2ndRout(a1)			; are we past the Recover state?
		bgt.s	BossStarLight_Animate			; if yes, keep flame1
		cmpi.b	#4,ob2ndRout(a1)			; are we before MakeBall state?
		blt.s	BossStarLight_Animate			; if yes, keep flame1
		move.b	#7,obAnim(a0)				; we are not moving, hide the flame

; loc_18C6C:
BossStarLight_Animate:
		lea	(Ani_Eggman).l,a1
		jsr	(AnimateSprite).l

; loc_18C78:
BossStarLight_Display:
		movea.l	BossStarLight_ParentObj(a0),a1 		; load main boss controller
		move.w	obX(a1),obX(a0)				; move positions to rendered positions of boss
		move.w	obY(a1),obY(a0)
		move.b	obStatus(a1),obStatus(a0)		; move object status to boss object status
		moveq	#status_xflip|status_yflip,d0 		; move first 2 bits into d0
		and.b	obStatus(a0),d0 			; AND with obStatus so now d0 contains X and Y logical flip bits only
		andi.b	#~(sprite_xflip|sprite_yflip),obRender(a0) ; clear the X and Y flip

		static_assert (sprite_xflip=status_xflip),ASSERT_CONSTANTS_EQ
		static_assert (sprite_yflip=status_yflip),ASSERT_CONSTANTS_EQ

		or.b	d0,obRender(a0) 			; OR the two together, so now DisplaySprite has X and Y orientation and above render bits
		jmp	(DisplaySprite).l
; ===========================================================================

BossStarLight_PipeMain:	; Routine 8
		movea.l	BossStarLight_ParentObj(a0),a1		; load main boss controller
		cmpi.b	#$A,ob2ndRout(a1)			; are we currently in Escape state?
		bne.s	.skip					; if not, branch

		static_assert (sprite_rendered_bit=7),ASSERT_BIT_EQ_7

		tst.b	obRender(a0)				; has the widepipe left the screen?
		bpl.w	BossStarLight_Delete			; if so, branch

; loc_18CB8:
.skip:
		move.l	#Map_BossItems,obMap(a0)		; load item mappings
		move.w	#ArtTile_Eggman_Weapons|Tile_Pal2,obGfx(a0)	; load weapons and pick the palette line
		move.b	#3,obFrame(a0)				; set frame to widepipe (SLZ boss weapon, found in Boss Items.asm)
		bra.s	BossStarLight_Display


; ===========================================================================
; ---------------------------------------------------------------------------
; Object 7B - exploding spike balls that Eggman drops (SLZ)
; ---------------------------------------------------------------------------

BossSpikeball:
		moveq	#0,d0
		move.b	obRoutine(a0),d0			; copy object routine
		move.w	BossSpikeball_Index(pc,d0.w),d0		; use the object routine index and BossSpikeball_Index to calculate our offset
		jsr	BossSpikeball_Index(pc,d0.w)		; jump into the table and use our offset to pick a routine in the index to go to
		out_of_range.w	BossStarLight_Delete,obBossX(a0),1 ; contains a (redundant) bmi check
		jmp	(DisplaySprite).l
; ===========================================================================
BossSpikeball_Index:
		dc.w BossSpikeball_Main-BossSpikeball_Index
		dc.w BossSpikeball_Fall-BossSpikeball_Index
		dc.w BossSpikeball_Bounce-BossSpikeball_Index
		dc.w BossSpikeball_HitBoss-BossSpikeball_Index
		dc.w BossSpikeball_Explode-BossSpikeball_Index
		dc.w BossSpikeball_MoveFrag-BossSpikeball_Index
; ===========================================================================

BossSpikeball_SeesawY:		equ objoff_34			; offset to store seesaw Y
BossSpikeball_SeesawPtr:	equ objoff_3C			; offset used to keep a pointer of the seesaw that the ball is tied to


BossSpikeball_Main:	; Routine 0
		move.l	#Map_SSawBall,obMap(a0)			; load mappings and art
		move.w	#ArtTile_Eggman_Spikeball,obGfx(a0)
		move.b	#1,obFrame(a0)				; set frame
		ori.b	#sprite_cam_field,obRender(a0)		; keep all other bits, set render mode to playfield coordinate mode
		move.b	#4,obPriority(a0)			; set render priority (on the lower side)
		move.b	#col_16x16|col_hurt,obColType(a0)	; set collision type
		move.b	#24/2,obActWid(a0)			; set radius of object in pixels (used for hiding sprites when off-screen)
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		move.w	obX(a1),obBossX(a0)			; copy seesaw X to ball's base X
		move.w	obY(a1),BossSpikeball_SeesawY(a0)	; store seesaw Y
		bset	#status_xflip_bit,obStatus(a0)		; flip ball on horizontal axis
		move.w	obX(a0),d0				; copy ball's X
		cmp.w	obX(a1),d0				; is the ball's X greater than the seesaw's X?
		bgt.s	.skip					; if yes, branch
		bclr	#status_xflip_bit,obStatus(a0)		; no, so remove flip
		move.b	#2,BossStarLight_SeesawSide(a0)		; set XXXXX to 2

; loc_18D68:
.skip:
		addq.b	#2,obRoutine(a0)			; increment routine counter (now at the routine below)

BossSpikeball_Fall:	; Routine 2
		jsr	(ObjectFall).l
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		lea	(BossSpikeball_SeesawYOffset).l,a2	; load table for calculating what part of seesaw is pointing up/down
		moveq	#0,d0
		move.b	obFrame(a1),d0				; move current seesaw frame into d0
		move.w	obX(a0),d1				; move spikeball x position into d1
		sub.w	obBossX(a0),d1				; subtract boss position from spikeball x, creating an offset
		bcc.s	.calculateOffset			; if the ball is at or to the right of the target, branch
		addq.w	#2,d0					; increment (use the left side offset for the table)

; loc_18D8E:
.calculateOffset:
		add.w	d0,d0					; add to create word-based index into the table
		move.w	BossSpikeball_SeesawY(a0),d1		; copy Y value originally stored at this offset
		add.w	(a2,d0.w),d1				; calculate table offset using word-based index and store
		cmp.w	obY(a0),d1				; has the spikeball reached the seesaw?
		bgt.s	.exit					; if not, branch and come back later
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		moveq	#2,d1
		btst	#status_xflip_bit,obStatus(a0)		; are we horizontally flipped (facing the right?)
		beq.s	.landed					; if so, branch
		moveq	#0,d1

; loc_18DAE:
.landed:
		move.w	#240,obSubtype(a0)			; initialize timer for ball countdown, obSubtype offset from here and below is now a timer
		move.b	#10,obDelayAni(a0)			; set frame duration to 10 frames for ball flicker
		move.b	obDelayAni(a0),obTimeFrame(a0)		; copy
		bra.w	BossSpikeball_LaunchSonic
; ===========================================================================

; locret_18DC4:
.exit:
		rts
; ===========================================================================

; loc_18DC6:
BossSpikeball_Bounce: ; Routine 4
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		moveq	#0,d0
		move.b	BossStarLight_SeesawSide(a0),d0		; move spike ball's side value
		sub.b	BossStarLight_SeesawSide(a1),d0		; subtract seesaw's side value with spike ball's value
		beq.s	BossSpikeball_CalcPos			; if equal, the ball hasn't left the saw, so branch
		bcc.s	.calcLaunch				; if no carry (2-0), the ball has been launched, so branch
		neg.b	d0					; ball was on opposite side but has been launched, so negate, this is just calculating absolute value

; loc_18DDA:
.calcLaunch:
		move.w	#-$818,d1				; set up initial velocity values
		move.w	#-$114,d2
		cmpi.b	#1,d0					; is the seesaw perfectly flat?
		beq.s	.launch					; if so, branch
		move.w	#-$960,d1				; increase velocity values
		move.w	#-$F4,d2
		cmpi.w	#$9C0,see_landspeed(a1)			; is Sonic's landing speed greater than or equal to $9C0 (offset from object 5E)
		blt.s	.launch					; if not, branch
		move.w	#-$A20,d1				; increase velocity values
		move.w	#-$80,d2

; loc_18E00:
.launch:
		move.w	d1,obVelY(a0)				; copy values to actual velocity
		move.w	d2,obVelX(a0)
		move.w	obX(a0),d0				; move x position
		sub.w	obBossX(a0),d0				; subtract seesaw's x position
		bcc.s	.skip					; is the ball on the right side of the saw? if so, branch
		neg.w	obVelX(a0)				; flip velocity, ball is on left side traveling right

; loc_18E16:
.skip:
		move.b	#1,obFrame(a0)				; set frame
		move.w	#32,obSubtype(a0)			; set ball explosion countdown
		addq.b	#2,obRoutine(a0)			; increment routine counter
		bra.w	BossSpikeball_HitBoss
; ===========================================================================

; loc_18E2A:
BossSpikeball_CalcPos:
		lea	(BossSpikeball_SeesawYOffset).l,a2	; load seesaw y offset table
		moveq	#0,d0
		move.b	obFrame(a1),d0				; move current seesaw frame
		move.w	#40,d2					; set a 40 pixel offset from seesaw center to use later
		move.w	obX(a0),d1				; copy ball position
		sub.w	obBossX(a0),d1				; subtract with position relative to seesaw to create offset
		bcc.s	.setPos					; if on right side of seesaw, branch
		neg.w	d2					; left side of seesaw, negate
		addq.w	#2,d0					; set index in order to account for left side

; loc_18E48:
.setPos:
		add.w	d0,d0					; add to create word-based index into the table
		move.w	BossSpikeball_SeesawY(a0),d1		; copy seesaw Y position
		add.w	(a2,d0.w),d1				; index into the table using calculated offset and Y position of seesaw
		move.w	d1,obY(a0)				; set ball position based on seesaw index calculated
		add.w	obBossX(a0),d2				; add seesaw position plus 40 pixel offset
		move.w	d2,obX(a0)				; move ball position to offset
		clr.w	obSubpixelY(a0)				; clear sub pixels
		clr.w	obSubpixelX(a0)
		subq.w	#1,obSubtype(a0)			; has the timer reached 0?
		bne.s	BossSpikeball_CheckFlicker		; if not, branch
		move.w	#32,obSubtype(a0)			; reset timer
		move.b	#8,obRoutine(a0)			; advance to explode routine
		rts
; ===========================================================================

; loc_18E7A:
BossSpikeball_CheckFlicker:
		cmpi.w	#120,obSubtype(a0)		        ; has two seconds passed?
		bne.s	.mediumFlicker				; if not, branch
		move.b	#5,obDelayAni(a0)			; set animation delay to 5 frames for flicker

; loc_18E88:
.mediumFlicker:
		cmpi.w	#60,obSubtype(a0)			; has three seconds passed?
		bne.s	.fastFlicker				; if not, branch
		move.b	#2,obDelayAni(a0)			; set animation delay to 2 frames for flicker

; loc_18E96:
.fastFlicker:
		subq.b	#1,obTimeFrame(a0)			; subtract frame timer in order to increment flicker
		bgt.s	.exit					; is there still time left? if yes, leave early
		bchg	#0,obFrame(a0)				; flip the frame
		move.b	obDelayAni(a0),obTimeFrame(a0)		; copy

; locret_18EA8:
.exit:
		rts
; ===========================================================================

; loc_18EAA:
BossSpikeball_HitBoss:	; Routine 6
	if FixBugs
		lea	(v_lvlobjspace).w,a1
	else
		lea	(v_objspace+object_size*1).w,a1 ; Nonsensical starting point, since dynamic object allocations begin at v_lvlobjspace.
	endif
		moveq	#id_BossStarLight,d0
		moveq	#object_size,d1
	if FixBugs
		moveq	#(v_lvlobjend-v_lvlobjspace)/object_size-1,d2
	else
		moveq	#(v_objspace_end-(v_objspace+object_size*1))/object_size/2-1,d2	; Nonsensical length, it only covers the first half of object RAM.
	endif

; loc_18EB4:
.findBoss:
		cmp.b	obID(a1),d0				; is the current index the boss object?
		beq.s	BossSpikeball_CheckCollision		; if yes, branch
		adda.w	d1,a1					; add object size to level object space (increment index via word)
		dbf	d2,.findBoss				; decrement based on amount of objects in level and loop

		bra.s	BossSpikeball_CheckCollision.checkPhysics ; no boss found, branch

; ===========================================================================
; ---------------------------------------------------------------------------
; Subroutine to check that the center of the ball is within Eggman's collision in order to trigger a hit.
; All 4 conditions must be met by calculating offsets based on X position and collision sizes before a hit can be activated.
; ---------------------------------------------------------------------------

; loc_18EC0:
BossSpikeball_CheckCollision:
		move.w	obX(a1),d0				; copy boss position
		move.w	obY(a1),d1
		move.w	obX(a0),d2				; copy ball position
		move.w	obY(a0),d3
		lea	BossSpikeball_BossHitbox(pc),a2		; load boss hitbox
		lea	BossSpikeball_BallHitbox(pc),a3		; load ball hitbox

; check left side of Eggman's collision box in comparison to right side of ball

		move.b	(a2)+,d4				; copy first value into d4 (LEFT side of Eggman's hitbox) and increment address
		ext.w	d4					; sign extend into a word (due to hitboxes being byte sized, must be extended to prevent pixel boundary overflows in level)
		add.w	d4,d0					; add left side hitbox with X position of boss
		move.b	(a3)+,d4				; copy first value into d4 (RIGHT side of ball hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d2					; add right side hitbox with X position of ball
		cmp.w	d0,d2					; is the left side of Eggman colliding with the right side of the ball?
		blo.s	.checkPhysics				; if not, branch

; check left side of ball's collision box in comparison to right side of Eggman

		move.b	(a2)+,d4				; copy second value into d4 (RIGHT side of Eggman's hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d0					; add right side hitbox with X position of boss
		move.b	(a3)+,d4				; copy second value into d4 (LEFT side of ball hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d2					; add left side hitbox with X position of ball
		cmp.w	d2,d0					; is the left side of the ball colliding with the right side of Eggman?
		blo.s	.checkPhysics				; if not, branch

; check top side of Eggman's collision box in comparison to bottom side of ball

		move.b	(a2)+,d4				; copy third value into d4 (TOP side of Eggman's hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d1					; add top side hitbox with Y position of Eggman
		move.b	(a3)+,d4				; copy third value into d4 (BOTTOM side of ball's hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d3					; add bottom side hitbox with Y position of ball
		cmp.w	d1,d3					; is the top side of Eggman colliding with the bottom side of the ball?
		blo.s	.checkPhysics				; if not, branch

; check top side of ball's collision box in comparison to bottom side of Eggman

		move.b	(a2)+,d4				; copy fourth value into d4 (BOTTOM side of Eggman's hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d1					; add bottom side hitbox with Y position of Eggman
		move.b	(a3)+,d4				; copy fourth value into d4 (TOP side of ball's hitbox) and increment address
		ext.w	d4					; sign extend into a word
		add.w	d4,d3					; add top side hitbox with Y position of ball
		cmp.w	d3,d1					; is the top side of the ball colliding with the bottom side of Eggman?
		blo.s	.checkPhysics				; if not, branch
		addq.b	#2,obRoutine(a0)			; increment object routine
		clr.w	obSubtype(a0)				; clear explosion timer
		clr.b	obColType(a1)				; disable boss collision
		subq.b	#1,obBossHits(a1)			; subtract hits
		bne.s	.checkPhysics				; if there are more hits, branch
		bset	#status_defeated_bit,obStatus(a1)	; set boss flag to defeated
		clr.w	obVelX(a0)				; stop moving
		clr.w	obVelY(a0)

; loc_18F38:
.checkPhysics:
BossSpikeball_CheckCollision.checkPhysics: ; asm68k compatibility
		tst.w	obVelY(a0)				; is the ball currently falling?
		bpl.s	BossSpikeball_FallingDown		; if yes, branch
		jsr	(ObjectFall).l
		move.w	BossSpikeball_SeesawY(a0),d0		; copy seesaw Y
		subi.w	#$2F,d0					; subtract 47 pixels
		cmp.w	obY(a0),d0				; is the ball resting on the seesaw?
		bgt.s	BossSpikeball_Land			; if not, branch
		jsr	(ObjectFall).l				; lower seesaw since now we landed on the opposite seesaw side

BossSpikeball_Land:
		bra.w	BossSpikeball_CheckFlicker
; ===========================================================================

; loc_18F5C:
BossSpikeball_FallingDown:
		jsr	(ObjectFall).l
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		lea	(BossSpikeball_SeesawYOffset).l,a2	; load seesaw Y offset table
		moveq	#0,d0
		move.b	obFrame(a1),d0				; copy seesaw frame
		move.w	obX(a0),d1				; copy spikeball X position
		sub.w	obBossX(a0),d1				; subtract seesaw X position
		bcc.s	.checkSawCol				; is the ball on the right side of the seesaw? if so, branch
		addq.w	#2,d0					; ball is on left side, increment index by 2

; loc_18F7E:
.checkSawCol:
		add.w	d0,d0					; add to create word-based index into the table
		move.w	BossSpikeball_SeesawY(a0),d1		; copy seesaw Y
		add.w	(a2,d0.w),d1				; index into the table using calculated offset and Y position of seesaw
		cmp.w	obY(a0),d1				; has the spikeball reached the seesaw?
		bgt.s	BossSpikeball_Land			; if not, branch and come back later
		movea.l	BossSpikeball_SeesawPtr(a0),a1		; copy offset address, a1 now contains the seesaw that this ball is tied to
		moveq	#2,d1
		tst.w	obVelX(a0)				; is the ball currently moving to the left?
		bmi.s	.setExplode				; if yes, branch
		moveq	#0,d1

; loc_18F9C:
.setExplode:
		move.w	#0,obSubtype(a0)			; set explosion timer to 0

; loc_18FA2l:
BossSpikeball_LaunchSonic:
		move.b	d1,BossStarLight_SeesawSide(a1)		; tell seesaw what side ball is on
		move.b	d1,BossStarLight_SeesawSide(a0)		; update ball
		cmp.b	obFrame(a1),d1				; is the seesaw already pushed down?
		beq.s	.noLaunch				; if yes, seesaw can't flip, so skip
		bclr	#status_on_object_bit,obStatus(a1)	; is Sonic currently standing on the seesaw?
		beq.s	.noLaunch				; if not, branch (Z flag was set to 0 because bit 3 was already 0!)
		clr.b	ob2ndRout(a1)
		move.b	#2,obRoutine(a1)			; change seesaw routine state to 2
		lea	(v_player).w,a2				; load Sonic's object RAM
		move.w	obVelY(a0),obVelY(a2)			; copy falling ball's velocity to Sonic's velocity
		neg.w	obVelY(a2)				; negate so now velocity will force Sonic upwards
		cmpi.b	#1,obFrame(a1)				; was the seesaw perfectly flat before launch?
		bne.s	.applyLaunch				; if not, branch
		asr.w	obVelY(a2)				; if yes, divide Y velocity by 2

; loc_18FDC:
.applyLaunch:
		bset	#status_in_air_bit,obStatus(a2)		; set Sonic to air state
		bclr	#status_on_object_bit,obStatus(a2)	; clear Sonic's standing on object state
		clr.b	jumping(a2)				; clear jump flag
		move.l	a0,-(sp)				; copy spikeball address to stack and decrement stack
		lea	(a2),a0					; load Sonic's object RAM into a0
		jsr	(Sonic_ChkRoll).l			; check roll, Sonic must be in a0 for this
		movea.l	(sp)+,a0				; restore a0 and increment the stack
		move.b	#2,obRoutine(a2)			; set Sonic's routine state to airbourne control
		move.w	#sfx_Spring,d0
		jsr	(QueueSound2).l				; play "spring" sound

; loc_19008:
.noLaunch:
		clr.w	obVelX(a0)				; stop ball movement
		clr.w	obVelY(a0)
		addq.b	#2,obRoutine(a0)			; increment ball's state to _HitBoss
		bra.w	BossSpikeball_CheckFlicker

; ===========================================================================
BossSpikeball_SeesawYOffset:
		; Y offset between a falling spike ball and the target seesaw's side,
		; depending on the current slanting state of the seesaw.
		; Entries 1-3 are read if ball falls on left side, 3-5 if on right.
		dc.w -8				; left - seesaw is raised
		dc.w -$1C			; left - seesaw is flat
		dc.w -$2F			; shared - seesaw is lowered
		dc.w -$1C			; right - seesaw is flat
		dc.w -8				; right - seesaw is raised
		even

BossSpikeball_BossHitbox:
		dc.b -$18, $18+$18		; left to right
		dc.b -$18, $18+$18		; top to bottom
		even

BossSpikeball_BallHitbox:
		dc.b 8,	-8-8			; right to left
		dc.b 8, -8-8			; bottom to top
		even
; ===========================================================================

BossSpikeball_Explode:	; Routine 8
		move.b	#id_Explosion,obID(a0)		; set object ID of ball to explosion
		clr.b	obRoutine(a0)			; clear routine counter to 0
		cmpi.w	#32,obSubtype(a0)		; is this the first explosion frame?
		beq.s	BossSpikeball_MakeFrag		; if yes, branch
		rts
; ===========================================================================

BossSpikeball_MakeFrag:
		move.w	BossSpikeball_SeesawY(a0),obY(a0)
		moveq	#3,d1				; set up loop to loop 4 times
		lea	BossSpikeball_FragSpeed(pc),a2

BossSpikeball_Loop:
		jsr	(FindFreeObj).l			; look for a free object slot
		bne.s	.loop
		move.b	#id_BossSpikeball,obID(a1) 	; load shrapnel object
		move.b	#$A,obRoutine(a1)		; set routine to routine 10 (below)
		move.l	#Map_BSBall,obMap(a1)		; set mappings
		move.b	#3,obPriority(a1)		; set priority (to appear in front of background)
		move.w	#ArtTile_Eggman_Spikeball,obGfx(a1) ; set art
		move.w	obX(a0),obX(a1)			; copy position of fragment to ball
		move.w	obY(a0),obY(a1)
		move.w	(a2)+,obVelX(a1)		; pull X and Y velocity from the table and move fragements
		move.w	(a2)+,obVelY(a1)
		move.b	#col_8x8|col_hurt,obColType(a1) ; set 8x8 collision box
		ori.b	#sprite_cam_field,obRender(a1)	; set render mode to camera playfield mode
		bset	#sprite_rendered_bit,obRender(a1) ; set to display immediately
		move.b	#24/2,obActWid(a1)		; set object radius for off-screen hiding purposes

; loc_1909A:
.loop:
		dbf	d1,BossSpikeball_Loop		; repeat sequence 3 more times

		rts					; no free slots found, leave
; ===========================================================================
BossSpikeball_FragSpeed:
		dc.w -$100, -$340	; horizontal, vertical
		dc.w -$A0, -$240
		dc.w $100, -$340
		dc.w $A0, -$240
; ===========================================================================

BossSpikeball_MoveFrag:	; Routine $A
		jsr	(SpeedToPos).l			; add calculated velocity values to X and Y
		move.w	obX(a0),obBossX(a0)		; copy X and Y positions
		move.w	obY(a0),BossSpikeball_SeesawY(a0)
		addi.w	#$18,obVelY(a0)			; start pulling the fragments downwards
		moveq	#4,d0				; set up to use the third bit
		and.w	(v_vblank_word).w,d0		; AND with the global vblank frame counter to get the status of the 3rd bit AKA every 4 frames
		lsr.w	#2,d0				; shift that bit all the way to the right
		move.b	d0,obFrame(a0)			; set frame to value from above calculation, allowing graphics frame to alternate every 4 frames

		static_assert (sprite_rendered_bit=7),ASSERT_BIT_EQ_7

		tst.b	obRender(a0)
	if FixBugs
		; Avoid returning to BossSpikeball to prevent a display-and-delete bug.
		bmi.s	.return
		addq.l	#4,sp
		bra.w	BossStarLight_Delete
	else
		bpl.w	BossStarLight_Delete
	endif

.return:
		rts
; ===========================================================================

Map_BSBall:	include	"_maps/SLZ Boss Spikeball.asm"
