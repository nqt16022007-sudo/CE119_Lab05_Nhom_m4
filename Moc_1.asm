.data
vars:       .word 14, 25, 3, 96, 0, 0, 0, 0
code:       .space 512
opt_o1:     .word 1                     # O1 tat o Moc 1
str_nl:     .asciiz "\n"
str_res:    .asciiz "e = "

.text
.globl main

main:
    # Khoi tao con tro ghi ma va d = 0
    la      $s1, code
    li      $s2, 0

    # Goi cac thu tuc gen_* cho e = a + (b - 3)
    li      $a0, 0                      # a (k = 0)
    jal     gen_var
    li      $a0, 1                      # b (k = 1)
    jal     gen_var
    li      $a0, 3                      # 3
    jal     gen_const
    li      $a0, 45                     # '-'
    jal     gen_op
    li      $a0, 43                     # '+'
    jal     gen_op
    li      $a0, 4                      # e (k = 4)
    jal     gen_end

    # In tung lenh ma may dang hexa
    la      $t0, code
    li      $t2, 0x03E00008             # jr $ra
moc1_print:
    lw      $a0, 0($t0)
    move    $t1, $a0
    li      $v0, 34
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall
    beq     $t1, $t2, moc1_run
    addi    $t0, $t0, 4
    j       moc1_print

moc1_run:
    # Chay ma vua sinh trong vung code
    la      $a0, vars
    la      $t9, code
    jalr    $t9
    move    $t3, $v0

    # In ket qua: e = 36
    la      $a0, str_res
    li      $v0, 4
    syscall
    move    $a0, $t3
    li      $v0, 1
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall

    li      $v0, 10
    syscall
#----------------------------------------------------------------
# Thu tuc: enc_r
# Tham so: $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Ket qua: $v0 (ma may 32 bit R-type)
# Thanh ghi thay doi: $t0, $t1, $t2, $t3, $v0
#----------------------------------------------------------------
enc_r:
	sll	 $t0, $a0, 21		# rs :    [25..21]
	sll	 $t1, $a1, 16		# rt :    [20..16]
	sll	 $t2, $a2, 11 		# rd :    [15..11]
	andi 	 $t3, $a3, 0x3F		# funct : [5..0]
	or	 $v0, $t0, $t1
	or	 $v0, $v0, $t2
	or 	 $v0, $v0, $t3
	jr 	 $ra

#----------------------------------------------------------------
# Thu tuc: enc_i
# Tham so: $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua: $v0 (ma may 32 bit I-type)
# Thanh ghi thay doi: $t0, $t1, $t2, $t3, $v0
#----------------------------------------------------------------
enc_i:
	sll	 $t0, $a0, 26		# op :    [31..26]
	sll	 $t1, $a1, 21		# rs :    [25..21]
	sll	 $t2, $a2, 16 		# rt :    [20..16]
	andi 	 $t3, $a3, 0xFFFF	# imm :   [15..0]
	or	 $v0, $t0, $t1
	or	 $v0, $v0, $t2
	or 	 $v0, $v0, $t3
	jr 	 $ra
	
#----------------------------------------------------------------
# Thu tuc: emit
# Tham so: $a0 = mot lenh 32 bit
# Ket qua: ghi $a0 vao vi tri hien tai cua vung code, tang con tro $s1 len 4 byte
# Thanh ghi thay doi: $s1
#----------------------------------------------------------------
emit:
	sw	 $a0, 0($s1)		
	addi	 $s1, $s1, 4
	jr	 $ra
	
#----------------------------------------------------------------
# Thu tuc: gen_const
# Tham so: $a0 = n
# Ket qua: sinh lenh addi TR(d), $zero, n, ; ghi vao code va tang d len 1
# Thanh ghi thay doi: $a0, $a1, $a2, $a3, $s2
#----------------------------------------------------------------
gen_const:
	addi	 $sp, $sp, -4
	sw	 $ra, 0($sp)
	
	move	 $a3, $a0		# immedia = n
	li	 $a0, 8			# op = 8 (addi)
	li	 $a1, 0			# rs = 0 (=$zero)
	addi	 $a2, $s2, 8		# rt = TR(d) = 8 + d
	jal	 enc_i
	move	 $a0, $v0
	jal	 emit
	
	addi 	 $s2, $s2, 1		# d = d + 1
	
	lw	 $ra, 0($sp)
	addi	 $sp, $sp, 4
	jr	 $ra

#----------------------------------------------------------------
# Thu tuc: gen_var
# Tham so: $a0 = k
# Ket qua: sinh lenh lw TR(d), 4k($a0) ; ghi vao code va tang d len 1
# Thanh ghi thay doi: $a0, $a1, $a2, $a3, $s2
#----------------------------------------------------------------
gen_var:
	addi	 $sp, $sp, -4
	sw	 $ra, 0($sp)
	
	sll	 $a3, $a0, 2		# offset = 4 * k
	li	 $a0, 35		# op = 35 (lw)
	li 	 $a1, 4			# rs = $a0 (4)
	addi 	 $a2, $s2, 8		# rt = TR(d) = 8 + d
	jal	 enc_i
	move	 $a0, $v0
	jal	 emit
	
	addi 	 $s2, $s2, 1		# d = d + 1
	lw	 $ra, 0($sp)
	addi	 $sp, $sp, 4
	jr	 $ra
	
#----------------------------------------------------------------
# Thu tuc: gen_op
# Tham so: $a0 = ky tu phep toan ( '+', '-' hoac '>' )
# Ket qua: Sinh TR(d - 2) = TR(d - 2) phép TR(d - 1), ghi vao code va giam d xuong 1
# Thanh ghi thay doi: $a0-$a3, $t0-$t5, $v0, $s1, $s2
#----------------------------------------------------------------
gen_op:
	addi	 $sp, $sp, -4
	sw	 $ra, 0($sp)
	
	move	 $t5, $a0
	addi	 $t1, $s2, 6		# TR(2) = 8 + (d - 2) = d + 6
	addi	 $t2, $s2, 7		# TR(2) = 8 + (d - 1) = d + 7
	
# Toi uu O1 
	lw	 $t0, opt_o1
	beq	 $t0, $zero, gen_op_normal
	li	 $t0, 43		# '+'
	beq 	 $t5, $t0, gen_op_try_o1
	li	 $t0, 45		# '-'
	bne	 $t5, $t0, gen_op_normal
	
gen_op_try_o1:
# Doc lenh vua sinh ra và kiem tra co phai la addi TR(d-1), $zero, n
	lw 	 $t3, -4($s1)
	srl	 $t4, $t3, 16		# op | rs | rt
	ori	 $t0, $t2, 0x2000	# addi | $zero | TR(d-1)	
	bne 	 $t4, $t0, gen_op_normal
	
# Xoa lenh cu, sinh ra lenh addi TR(d-2), TR(d-2), +- n
	andi 	 $a3, $t3, 0xFFFF
	li 	 $t0, 45		# '-'
	bne	 $t5, $t0, gen_op_o1_emit	# truong hop +n
	sub 	 $a3, $zero, $a3

gen_op_o1_emit:
	addi 	 $s1, $s1, -4
	li	 $a0, 8			# op = 8 (addi)
	move	 $a1, $t1		# rs = TR(d-2)
	move	 $a2, $t1		# rt = TR(d-2)
	jal	 enc_i
	move	 $a0, $v0
	jal	 emit
	addi 	 $s2, $s2, -1		# d = d - 1
	j	 gen_op_done

gen_op_normal:
	li	 $t0, 43		# '+'
	beq 	 $t5, $t0, gen_op_add
	li	 $t0, 45		# '-'
	beq	 $t5, $t0, gen_op_sub

# Truong hop '>' voi 2 thanh ghi nguon doi cho: slt TR(d-2), TR(d-1), TR(d-2)
	move	 $a0, $t2		# rs = TR(d-1)
	move 	 $a1, $t1		# rt = TR(d-2)
	move	 $a2, $t1		# rd = TR(d-2)
	li	 $a3, 0x2A		# funct: slt = 0x2A
	j	 gen_op_emit_r

gen_op_add:
	move	 $a0, $t1		# rs = TR(d-2)
	move 	 $a1, $t2		# rt = TR(d-1)
	move	 $a2, $t1		# rd = TR(d-2)
	li	 $a3, 0x20		# funct: add = 0x20
	j	 gen_op_emit_r

gen_op_sub:
	move	 $a0, $t1		# rs = TR(d-2)
	move 	 $a1, $t2		# rt = TR(d-1)
	move	 $a2, $t1		# rd = TR(d-2)
	li	 $a3, 0x22		# funct: sub = 0x22
	j	 gen_op_emit_r

gen_op_emit_r:
	jal	 enc_r
	move	 $a0, $v0
	jal 	 emit
	addi	 $s2, $s2, -1 		# d = d - 1
	
gen_op_done:
	lw 	 $ra, 0($sp)
	addi	 $sp, $sp, 4
	jr	 $ra
	
#----------------------------------------------------------------
# Thu tuc: gen_end
# Tham so: $a0 = k
# Ket qua: sinh ra 3 lenh cuoi:  sw 	TR(0), 4k($a0)
#                                add 	$v0, TR(0), $zero
#                                jr 	$ra
# Thanh ghi thay doi: $a0, $a1, $a2, $a3
#----------------------------------------------------------------
gen_end:
	addi	 $sp, $sp, -4
	sw	 $ra, 0($sp)
	
# 1. sw TR(0), 4k($a0)
	sll	 $a3, $a0, 2		# offset = 4 * k
	li	 $a0, 43		# op = 43 (sw)
	li 	 $a1, 4			# rs = $a0 (4)
	li 	 $a2, 8			# rt = TR(0) = 8
	jal	 enc_i
	move	 $a0, $v0
	jal	 emit

# 2. add $v0, TR(0), $zero
	li	$a0, 8			# rs = TR(0) = 8
	li	$a1, 0			# rt = $zero = 0
	li	$a2, 2			# rd = $v0   = 2
	li	$a3, 0x20		# funct: add = 0x20
	jal	 enc_r
	move	 $a0, $v0
	jal	 emit
	
# 3. jr $ra
	li	$a0, 31			# rs = $ra = 31
	li	$a1, 0			# rt = 0
	li	$a2, 0			# rd = 2
	li	$a3, 0x08		# funct: jr = 0x08
	jal	 enc_r
	move	 $a0, $v0
	jal	 emit

	lw	 $ra, 0($sp)
	addi	 $sp, $sp, 4
	jr	 $ra
	
