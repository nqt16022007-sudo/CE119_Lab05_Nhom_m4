# ==============================================================================
# CE119 - Thuc hanh Kien truc May tinh - LAB 05
# MO HINH KIEM THU MOC 1 (GIAI DOAN 1 - BO SINH MA)
#
# Nhom: m = 4 (TV1 - 25521860 phu trach)
# Muc dich : Goi truc tiep gen_var, gen_const, gen_op, gen_end theo Bang 6
#            cho cau e = a + (b - 3), in ma may hexa, chay bang jalr va in $v0.
# Ket qua  : a = 14, b = 25 -> e = 14 + (25 - 3) = 36 (= a + 22).
# ==============================================================================

.data
vars:       .word 14, 25, 3, 96, 0, 0, 0, 0
code:       .space 512
opt_o1:     .word 0                     # O1 tat o Moc 1
str_nl:     .asciiz "\n"
str_res:    .asciiz "e = "

.text
.globl main

main:
    # Khoi tao con tro ghi ma va d = 0
    la      $s1, code
    li      $s2, 0

    # Goi cac thu tuc gen_* dung thu tu Bang 6 cho e = a + (b - 3)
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

# ==============================================================================
# PHAN 1: BO SINH MA (TV1 - 25521860)
# ==============================================================================

# ==============================================================================
# enc_r
# Chuc nang : Ma hoa lenh MIPS dinh dang R (op = 0, shamt = 0).
# Tham so   : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Ket qua   : $v0 = ma may 32 bit
# Thay doi  : $t0, $v0
# ==============================================================================
enc_r:
    sll     $v0, $a0, 21                # rs << 21
    sll     $t0, $a1, 16                # rt << 16
    or      $v0, $v0, $t0
    sll     $t0, $a2, 11                # rd << 11
    or      $v0, $v0, $t0
    andi    $t0, $a3, 0x3F              # funct (6 bit thap)
    or      $v0, $v0, $t0
    jr      $ra

# ==============================================================================
# enc_i
# Chuc nang : Ma hoa lenh MIPS dinh dang I (ho tro immediate am).
# Tham so   : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua   : $v0 = ma may 32 bit
# Thay doi  : $t0, $v0
# ==============================================================================
enc_i:
    sll     $v0, $a0, 26                # op << 26
    sll     $t0, $a1, 21                # rs << 21
    or      $v0, $v0, $t0
    sll     $t0, $a2, 16                # rt << 16
    or      $v0, $v0, $t0
    andi    $t0, $a3, 0xFFFF            # giu 16 bit thap cua immediate
    or      $v0, $v0, $t0
    jr      $ra

# ==============================================================================
# emit
# Chuc nang : Ghi 1 lenh 32 bit vao vi tri ke tiep trong vung code va tang $s1.
# Tham so   : $a0 = lenh 32 bit
# Ket qua   : Ghi vao 0($s1), $s1 = $s1 + 4
# Thay doi  : $s1
# ==============================================================================
emit:
    sw      $a0, 0($s1)
    addi    $s1, $s1, 4
    jr      $ra

# ==============================================================================
# gen_const
# Chuc nang : Sinh lenh addi TR(d), $zero, n va tang d ($s2).
#             Voi m = 4 (chan), TR(d) = 8 + d.
# Tham so   : $a0 = hang so n (0..32767)
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 + 1
# Thay doi  : $a0-$a3, $t0, $v0, $s1, $s2
# ==============================================================================
gen_const:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    move    $a3, $a0                    # immediate = n
    li      $a0, 8                      # op = 8 (addi)
    li      $a1, 0                      # rs = $zero (0)
    addi    $a2, $s2, 8                 # rt = TR(d) = 8 + d
    jal     enc_i
    move    $a0, $v0
    jal     emit
    addi    $s2, $s2, 1                 # d = d + 1

    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra

# ==============================================================================
# gen_var
# Chuc nang : Sinh lenh lw TR(d), 4k($a0) va tang d ($s2).
# Tham so   : $a0 = chi so bien k (0..7 tuong ung a..h)
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 + 1
# Thay doi  : $a0-$a3, $t0, $v0, $s1, $s2
# ==============================================================================
gen_var:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    sll     $a3, $a0, 2                 # offset = 4 * k
    li      $a0, 35                     # op = 35 (lw)
    li      $a1, 4                      # rs = $a0 (4)
    addi    $a2, $s2, 8                 # rt = TR(d) = 8 + d
    jal     enc_i
    move    $a0, $v0
    jal     emit
    addi    $s2, $s2, 1                 # d = d + 1

    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra

# ==============================================================================
# gen_op
# Chuc nang : Sinh lenh TR(d-2) = TR(d-2) op TR(d-1), sau do giam d ($s2).
#             Ho tro toi uu O1 cho '+' va '-' neu lenh vua sinh la addi TR(d-1), $zero, n.
#             Voi m = 4: OP = '>' sinh slt TR(d-2), TR(d-1), TR(d-2) (funct = 0x2A).
# Tham so   : $a0 = ky tu phep toan ('+', '-', hoac '>')
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 - 1
# Thay doi  : $a0-$a3, $t0-$t5, $v0, $s1, $s2
# ==============================================================================
gen_op:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    move    $t5, $a0                    # luu ky tu phep toan
    addi    $t1, $s2, 6                 # TR(d-2) = 8 + (d - 2) = d + 6
    addi    $t2, $s2, 7                 # TR(d-1) = 8 + (d - 1) = d + 7

    # Kiem tra toi uu O1 (chi ap dung cho '+' va '-')
    lw      $t0, opt_o1
    beq     $t0, $zero, gen_op_normal
    li      $t0, 43                     # '+'
    beq     $t5, $t0, gen_op_try_o1
    li      $t0, 45                     # '-'
    bne     $t5, $t0, gen_op_normal

gen_op_try_o1:
    # Doc lenh vua sinh tai -4($s1) va kiem tra co phai addi TR(d-1), $zero, n
    lw      $t3, -4($s1)
    srl     $t4, $t3, 16                # 16 bit cao: op(6) | rs(5) | rt(5)
    ori     $t0, $t2, 0x2000            # mau: op=8 (0x2000), rs=0, rt=TR(d-1)
    bne     $t4, $t0, gen_op_normal

    # Khop mau O1! Xoa lenh cu va sinh addi TR(d-2), TR(d-2), (+n hoac -n)
    andi    $a3, $t3, 0xFFFF            # lay n (0..32767)
    li      $t0, 45                     # '-'
    bne     $t5, $t0, gen_op_o1_emit
    sub     $a3, $zero, $a3             # phep tru -> -n

gen_op_o1_emit:
    addi    $s1, $s1, -4                # xoa lenh addi TR(d-1), $zero, n
    li      $a0, 8                      # op = 8 (addi)
    move    $a1, $t1                    # rs = TR(d-2)
    move    $a2, $t1                    # rt = TR(d-2)
    jal     enc_i
    move    $a0, $v0
    jal     emit
    addi    $s2, $s2, -1                # d = d - 1
    j       gen_op_done

gen_op_normal:
    li      $t0, 43                     # '+'
    beq     $t5, $t0, gen_op_add
    li      $t0, 45                     # '-'
    beq     $t5, $t0, gen_op_sub

    # Truong hop con lai: OP(4) = '>' -> slt TR(d-2), TR(d-1), TR(d-2)
    move    $a0, $t2                    # rs = TR(d-1) (doi cho nguon)
    move    $a1, $t1                    # rt = TR(d-2)
    move    $a2, $t1                    # rd = TR(d-2)
    li      $a3, 0x2A                   # funct = 0x2A (slt)
    j       gen_op_emit_r

gen_op_add:
    move    $a0, $t1                    # rs = TR(d-2)
    move    $a1, $t2                    # rt = TR(d-1)
    move    $a2, $t1                    # rd = TR(d-2)
    li      $a3, 0x20                   # funct = 0x20 (add)
    j       gen_op_emit_r

gen_op_sub:
    move    $a0, $t1                    # rs = TR(d-2)
    move    $a1, $t2                    # rt = TR(d-1)
    move    $a2, $t1                    # rd = TR(d-2)
    li      $a3, 0x22                   # funct = 0x22 (sub)

gen_op_emit_r:
    jal     enc_r
    move    $a0, $v0
    jal     emit
    addi    $s2, $s2, -1                # d = d - 1

gen_op_done:
    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra

# ==============================================================================
# gen_end
# Chuc nang : Sinh 3 lenh ket thuc thu tuc:
#               sw  TR(0), 4k($a0)
#               add $v0, TR(0), $zero
#               jr  $ra
# Tham so   : $a0 = chi so bien dich k (0..7)
# Ket qua   : 3 lenh duoc ghi vao code
# Thay doi  : $a0-$a3, $t0, $v0, $s1
# ==============================================================================
gen_end:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    # 1. sw TR(0), 4k($a0) -> op=43, rs=$a0(4), rt=TR(0)(8), imm=4k
    sll     $a3, $a0, 2                 # offset = 4 * k
    li      $a0, 43                     # op = 43 (sw)
    li      $a1, 4                      # rs = $a0 (4)
    li      $a2, 8                      # rt = TR(0) = $t0 (8)
    jal     enc_i
    move    $a0, $v0
    jal     emit

    # 2. add $v0, TR(0), $zero -> rs=8, rt=0, rd=2, funct=0x20
    li      $a0, 8                      # rs = TR(0) ($t0)
    li      $a1, 0                      # rt = $zero (0)
    li      $a2, 2                      # rd = $v0 (2)
    li      $a3, 0x20                   # funct = 0x20 (add)
    jal     enc_r
    move    $a0, $v0
    jal     emit

    # 3. jr $ra -> rs=31, rt=0, rd=0, funct=0x08
    li      $a0, 31                     # rs = $ra (31)
    li      $a1, 0                      # rt = 0
    li      $a2, 0                      # rd = 0
    li      $a3, 0x08                   # funct = 0x08 (jr)
    jal     enc_r
    move    $a0, $v0
    jal     emit

    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra

