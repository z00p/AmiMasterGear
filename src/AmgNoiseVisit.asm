; AmgNoiseVisit.asm: 2.2, AMG_NOISEVISIT (both programs): the Paula noise channel's sample after a
; menu visit. Main's InitPSG runs at every start of play (Power ON, Continue, Load Frozen) and
; puts v0.8's Ruido sample on AUD3. AMG_PSG's AmgPsgPlay (Amg10.asm) only gives AUD3 a new sample
; when the game changes between white and periodic noise (AmgPsgMode), so after a visit the noise
; stayed Ruido until the game changed mode, which most games never do: a duller hiss in place of
; white noise, and hiss about 11 dB louder in place of periodic noise's buzz. Since AMG_PSG (2.0).
; Site: InitPSG's MOVE.L #Ruido,$D0(A6) (8 bytes) becomes JSR AmgPsgRuido + NOP, the same size.
; InitPSG runs on the task's stack (before MOVE.L SP,PILA), so the JSR is safe. A hunk of its own,
; the last, so nothing else moves.

	SECTION	AmgNoiseVisit,CODE

; ---- Main's InitPSG, A6 = $DFF000: AUD3 on Ruido, as v0.8, and AmgPsgPlay told that no sample
; of its own is on AUD3 now, so its next frame puts the game's noise (white or periodic) back.
; Keeps every register.
AmgPsgRuido:
	MOVE.L	#Ruido,$D0(A6)
	MOVE.B	#$FF,AmgPsgMode
	RTS
