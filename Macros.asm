; ===========================================================================
; ---------------------------------------------------------------------------
; Macros (game-specific)
; ---------------------------------------------------------------------------

; ---------------------------------------------------------------------------
; Generates a VDP command
; input: VDP command type, 16-bit VRAM/CRAM/VSRAM address
; ---------------------------------------------------------------------------

vdpCmd:		function cmd,destination, (cmd|((destination&$3FFF)<<16)+((destination&$C000)>>14))

; ---------------------------------------------------------------------------
; DMA transfer from 68K (ROM/RAM) to the VDP
; input: DMA type, source, destination address
; ---------------------------------------------------------------------------

dmaTransfer:	macro type,source,destination
		lea	(vdp_control_port).l,a5			; load VDP control port
		move.l	#vreg_dmalen|((((source_end-source)>>1)&$FF00)<<8)|(((source_end-source)>>1)&$FF),(a5)	; set DMA length
		move.l	#vreg_dmasrc|(((source>>1)&$FF00)<<8)|((source>>1)&$FF),(a5)	; set DMA source address
		move.w	#vreg_dmamode|((((source>>1)&$FF0000)>>16)&$7F),(a5)	; set DMA mode to transfer and upper byte of source
		move.w	#(vdpCmd(type_dma,destination))>>16,(a5)	; write first half of DMA command to the VDP
		move.w	#(vdpCmd(type_dma,destination))&$FFFF,(v_vdp_buffer2).w	; write second half of DMA command to RAM to get around a bug
		move.w	(v_vdp_buffer2).w,(a5)			; send second half of DMA command to the VDP
		endm

; ---------------------------------------------------------------------------
; DMA fill VRAM with a value
; input: value, destination VRAM address, end VRAM address
; ---------------------------------------------------------------------------

dmaFill:	macro value,destination,end
		lea	(vdp_control_port).l,a5			; load VDP control port
		move.w	#vreg_autoinc|1,(a5)			; set auto-increment to byte size since DMA fills work in bytes
		move.l	#vreg_dmalen|((((end)-(destination)-1)&$FF00)<<8)|(((end)-(destination)-1)&$FF),(a5)	; set DMA length
		move.w	#vreg_dmamode|%10<<6,(a5)		; set DMA mode to fill
		move.l	#vdpCmd(vram_dma,destination),(a5)	; write DMA command to the VDP
		move.w	#(value)|(value)<<8,(vdp_data_port).l	; write 2 pairs of byte values to the VDP
.wait:		move.w	(a5),d1					; get the VDP status
		btst	#vdp_dma_bit,d1				; is the DMA still in progress?
		bne.s	.wait					; if so, wait
		move.w	#vreg_autoinc|2,(a5)			; restore auto-increment to word sized
		endm

; ---------------------------------------------------------------------------
; DMA copy VRAM section to VRAM
; input: source VRAM address, destination VRAM address, end VRAM address
; ---------------------------------------------------------------------------

dmaCopy:	macro source,destination,end
		lea	(vdp_control_port).l,a5			; load VDP control port
		move.w	#vreg_autoinc|1,(a5)			; set auto-increment to byte size since DMA copies work in bytes
		move.l	#vreg_dmalen|((((end)-(destination)-1)&$FF00)<<8)|(((end)-(destination)-1)&$FF),(a5)	; set DMA length
		move.l	#vreg_dmasrc|((source&$FF00)<<8)|(source&$FF),(a5)	; set DMA source address
		move.w	#vreg_dmamode|%11<<6,(a5)		; set DMA mode to copy
		move.l	#vdpCmd($C0,destination),(a5)		; write read/DMA command to the VDP
.wait:		move.w	(a5),d1					; get the VDP status
		btst	#vdp_dma_bit,d1				; is the DMA still in progress?
		bne.s	.wait					; if so, wait
		move.w	#vreg_autoinc|2,(a5)			; restore auto-increment to word sized
		endm

; ---------------------------------------------------------------------------

; ---------------------------------------------------------------------------
; Fill portion of RAM with 0
; input: start, end
; ---------------------------------------------------------------------------

clearRAM:	macro startAddress,endAddress
	if "endAddress"<>""
		.length: := (endAddress)-(startAddress)
	else
		.length: := startAddress_end-startAddress
	endif
		lea	(startAddress).w,a1
		moveq	#0,d0
		move.w	#.length/4-1,d1

.loop:
		move.l	d0,(a1)+
		dbf	d1,.loop

	if (endAddress-startAddress)&2
		move.w	d0,(a1)+
	endif

	if (endAddress-startAddress)&1
		move.b	d0,(a1)+
	endif
		endm

; ---------------------------------------------------------------------------
; Copy a tilemap from 68K (ROM/RAM) to the VRAM without using DMA
; input: source, base VRAM address, X tile position, Y tile position, width [cells], height [cells]
; ---------------------------------------------------------------------------

copyTilemap:	macro source,base,xpos,ypos,xsize,ysize
		lea	(source).l,a1
		move.l	#vdpCmd(vram_write,(base+(xpos*2)+(ypos*(plane_width*2)))),d0
		moveq	#(xsize)-1,d1
		moveq	#(ysize)-1,d2
		bsr.w	TilemapToVRAM
		endm

; ---------------------------------------------------------------------------
; stop the Z80
; ---------------------------------------------------------------------------

stopZ80:	macro
		move.w	#$100,(z80_bus_request).l
		endm

; ---------------------------------------------------------------------------
; wait for Z80 to stop
; ---------------------------------------------------------------------------

waitZ80:	macro
.wait:		btst	#0,(z80_bus_request).l
		bne.s	.wait
		endm

; ---------------------------------------------------------------------------
; reset the Z80
; ---------------------------------------------------------------------------

deassertZ80Reset:	macro
		move.w	#$100,(z80_reset).l
		endm

assertZ80Reset:	macro
		move.w	#0,(z80_reset).l
		endm

; ---------------------------------------------------------------------------
; start the Z80
; ---------------------------------------------------------------------------

startZ80:	macro
		move.w	#0,(z80_bus_request).l
		endm

; ---------------------------------------------------------------------------
; disable interrupts
; ---------------------------------------------------------------------------

disable_ints:	macro
		move.w	#$2700,sr				; disable interrupts
		endm

; ---------------------------------------------------------------------------
; enable interrupts
; ---------------------------------------------------------------------------

enable_ints:	macro
		move.w	#$2300,sr				; enable interrupts
		endm

; ---------------------------------------------------------------------------
; disable display
; ---------------------------------------------------------------------------

disable_display:	macro
		move.w	(v_vdp_buffer1).w,d0			; get buffered copy of vreg_mode2
		andi.b	#%10111111,d0				; clear bit 6 (disable display; fill with background color)
		move.w	d0,(vdp_control_port).l			; write to VDP
		endm

; ---------------------------------------------------------------------------
; enable display
; ---------------------------------------------------------------------------

enable_display:	macro
		move.w	(v_vdp_buffer1).w,d0			; get buffered copy of vreg_mode2
		ori.b	#%01000000,d0				; set bit 6 (enable display)
		move.w	d0,(vdp_control_port).l			; write to VDP
		endm

; ---------------------------------------------------------------------------
; long conditional jumps
; ---------------------------------------------------------------------------

jhi:		macro loc
		bls.s	.nojump
		jmp	loc
.nojump:
		endm

jls:		macro loc
		bhi.s	.nojump
		jmp	loc
.nojump:
		endm

jcc:		macro loc
		bcs.s	.nojump
		jmp	loc
.nojump:
		endm

jhs:		macro loc
		jcc	loc
		endm

jcs:		macro loc
		bcc.s	.nojump
		jmp	loc
.nojump:
		endm

jlo:		macro loc
		jcs	loc
		endm

jne:		macro loc
		beq.s	.nojump
		jmp	loc
.nojump:
		endm

jeq:		macro loc
		bne.s	.nojump
		jmp	loc
.nojump:
		endm

jvc:		macro loc
		bvs.s	.nojump
		jmp	loc
.nojump:
		endm

jvs:		macro loc
		bvc.s	.nojump
		jmp	loc
.nojump:
		endm

jpl:		macro loc
		bmi.s	.nojump
		jmp	loc
.nojump:
		endm

jmi:		macro loc
		bpl.s	.nojump
		jmp	loc
.nojump:
		endm

jge:		macro loc
		blt.s	.nojump
		jmp	loc
.nojump:
		endm

jlt:		macro loc
		bge.s	.nojump
		jmp	loc
.nojump:
		endm

jgt:		macro loc
		ble.s	.nojump
		jmp	loc
.nojump:
		endm

jle:		macro loc
		bgt.s	.nojump
		jmp	loc
.nojump:
		endm

; ---------------------------------------------------------------------------
; check if object moves out of range
; input: location to jump to if out of range, x-axis pos (obX(a0) by default), optional bmi exit
; ---------------------------------------------------------------------------

out_of_range:	macro exit,pos,bmicheck
	if ("pos"<>"")
		move.w	pos,d0					; get object position (if specified as not obX)
	else
		move.w	obX(a0),d0				; get object position
	endif
		andi.w	#$FF80,d0				; round down to nearest $80
		move.w	(v_screenposx).w,d1			; get screen position
		subi.w	#128,d1
		andi.w	#$FF80,d1
		sub.w	d1,d0					; approx distance between object and screen
	if ("bmicheck"<>"")
		; This bmi is in a few out_of_range calls (albeit redundant)
		bmi.w	exit
	endif
		cmpi.w	#128+screen_width+192,d0
		bhi.ATTRIBUTE	exit
		endm

; ---------------------------------------------------------------------------
; bankswitch between SRAM and ROM
; (remember to enable SRAM in the header first!)
; ---------------------------------------------------------------------------

gotoSRAM:	macro
		move.b	#1,(sram_port).l
		endm

gotoROM:	macro
		move.b	#0,(sram_port).l
		endm

; ---------------------------------------------------------------------------
; macro to simplify editing the demo scripts
; (taken from the Sonic 2 disassembly)
; ---------------------------------------------------------------------------

demoinput macro buttons,duration
btns_mask := 0
    irpc btn,"buttons"
      switch "btn"
	case "U"
btns_mask := btns_mask|btnUp
	case "D"
btns_mask := btns_mask|btnDn
	case "L"
btns_mask := btns_mask|btnL
	case "R"
btns_mask := btns_mask|btnR
	case "A"
btns_mask := btns_mask|btnA
	case "B"
btns_mask := btns_mask|btnB
	case "C"
btns_mask := btns_mask|btnC
	case "S"
btns_mask := btns_mask|btnStart
	elsecase
      endcase
    endm
	dc.b	btns_mask,duration-1
 endm

; ---------------------------------------------------------------------------
; macro to emit a linear range of bytes [first..last] inclusive
; input: start, end, increment, (optional) repeat each single step
; ---------------------------------------------------------------------------

range: macro first,last,step,repeat
	set .rep, 1
	if "repeat"<>""
		set .rep, repeat
	endif

	set .val, first
	rept 1+(abs(first-last)/abs(step))
		rept .rep
			dc.b .val
		endr
		set .val, .val+(step)
	endr
	endm

; ---------------------------------------------------------------------------
; compare the size of an index with ZoneCount constant
; (should be used immediately after the index)
; input: index address, element size
; ---------------------------------------------------------------------------

zonewarning:	macro loc,elementsize
    if (MOMPASS=1)
._end:
	if (._end-loc)-(ZoneCount*elementsize)<>0
		warning "Size of loc (\{(._end-loc)/elementsize}) does not match ZoneCount (\{ZoneCount})."
	endif
    endif
		endm

; ---------------------------------------------------------------------------
; produce a packed art-tile
; ---------------------------------------------------------------------------

make_art_tile function addr,pal,pri,((pri&1)<<15)|((pal&3)<<13)|addr

; ---------------------------------------------------------------------------
; incbin compatibility macro for AS
; ---------------------------------------------------------------------------

incbin:		macro path
		binclude path
		endm

; ---------------------------------------------------------------------------
; Macro to binclude something with an end marker
; ---------------------------------------------------------------------------

bincludeEndMarker macro path,{INTLABEL}
__LABEL__:	label	 *
		binclude path
__LABEL___end:	label	 *
		endm
