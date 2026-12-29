; ===========================================================================
; ---------------------------------------------------------------------------
; Macros (assembler-specific)
; ---------------------------------------------------------------------------

; boolean constants for asm68k
TRUE:	equ 1
FALSE:	equ 0

; instructions that were used with 0(a#) syntax
; defined to assemble as they originally did

_move:	macro
	if ZeroOffsetOptimization=0
		pusho
		opt oz-
	endif
	move.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

_clr:	macro
	pusho
	opt oz-
	clr.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

_add:	macro
	if ZeroOffsetOptimization=0
		pusho
		opt oz-
	endif
	add.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

_cmp:	macro
	if ZeroOffsetOptimization=0
		pusho
		opt oz-
	endif
	cmp.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

_cmpi:	macro
	if ZeroOffsetOptimization=0
		pusho
		opt oz-
	endif
	cmpi.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

_tst:	macro
	if ZeroOffsetOptimization=0
		pusho
		opt oz-
	endif
	tst.\0 \_
	if ZeroOffsetOptimization=0
		popo
	endif
	endm

 if TRUE	; set to FALSE to disable static assertion checking
; Define a static_assert macro
; Does build-time testing of a constant expression and produces an error when
; it evaluates to FALSE.
; To be on the safe side, wrap the expr parameter in parentheses, e.g.:
;	static_assert ((const_a=1) & (const_b=2)), "const_a must be 1 and const_b must be 2"
static_assert	macro expr,msg
	if ~(\expr)
		if (narg=2)
		local static_assert_temp
static_assert_temp	equs \msg
		inform 2, "static_assert expr, %s", "\static_assert_temp"
		else
		inform 2, "static_assert expr"
		endif
	endif

	endm
 else		; if disabled, produce a dummy macro that does nothing
static_assert	macro
	endm
 endif

; ASSERT_BIT_EQ_7
;	A bit constant is expected to equal 7. When testing the highest bit in
;	a bitfield (position 7), the following code
;		btst	#7,<ea>
;		beq/bne	<label>
;	can be optimized to
;		tst.b	<ea>
;		bpl/bmi	<label>
;	If the bit constant is not defined as 7, then it must be tested using
;	the btst instruction followed by beq or bne.
ASSERT_BIT_EQ_7 equs "bit constant must equal 7"

; ASSERT_CONSTANTS_EQ
;	Two or more constants are required to have the same value.
ASSERT_CONSTANTS_EQ equs "constants must be equal"

; ASSERT_ORDER
;	The memory locations two or more constants refer to must have a
;	specific order.
ASSERT_ORDER equs "memory locations constants refer to require a specific order"

; ASSERT_ADJACENT
;	Two or more constants must refer to sequential bit positions or memory
;	addresses. This is required when an instruction affects multiple
;	variables at once or a routine iterates through sequential addresses.
ASSERT_ADJACENT equs "constants must refer to adjacent memory locations"
