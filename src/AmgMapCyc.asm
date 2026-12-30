; AmgMapCyc.asm: AMG_MAPCYC (after 3.2): the cycles of a write to the mapper ($FFFC-$FFFF).
;
; v0.8's LD handlers end in Mapper / Mapper2 when the address is the mapper's, and those charge 4
; whatever the instruction was. Here each handler's JMP comes in at its own length: what is missing
; is charged first (the count may be below 0 already: the last 4 then end the line as they should).

	SECTION	AmgMapCycCode,CODE

	CNOP	0,4
AmgMap7:	SUBQ.W	#7-4,(A3)		; LD (HL),r; LD (BC) / (DE),A
	JMP	Mapper
	CNOP	0,4
AmgMap10:	SUBQ.W	#10-4,(A3)		; LD (HL),n
	JMP	Mapper
	CNOP	0,4
AmgMap13:	SUB.W	#13-4,(A3)		; LD (nn),A
	JMP	Mapper
	CNOP	0,4
AmgMapW16:	SUB.W	#16-4,(A3)		; LD (nn),HL
	JMP	Mapper2
	CNOP	0,4
AmgMapW20:	SUB.W	#20-4,(A3)		; LD (nn),BC / DE / HL / SP / IX / IY
	JMP	Mapper2
	CNOP	0,4
