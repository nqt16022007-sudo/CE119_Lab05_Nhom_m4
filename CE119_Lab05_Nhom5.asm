
.data
vars:       .word 14, 25, 3, 96, 0, 0, 0, 0   # a=14, b=25, c=3, d=96, e..h=0
code:       .space 512                        

# Bien trang thai trinh bien dich
opt_o1:     .word 0                           # 0 = O1 tat, 1 = O1 bat
src_start:  .word 0                           # dia chi dau chuoi nguon (de tinh cot)
err_code:   .word 0                           # ma loi (0 = OK, 1 = E1, 2 = E2, 3 = E3)
err_col:    .word 0                           # cot loi (dem tu 1)
saved_sp:   .word 0                           # luu $sp tai dau compile de thoat loi

# Bo dem nhap va cac chuoi giao dien (ASCII khong dau)
line_buf:   .space 100
str_prompt: .asciiz "> "
str_o1_0:   .asciiz "O1 = 0\n"
str_o1_1:   .asciiz "O1 = 1\n"
str_eq:     .asciiz " = "
str_nl:     .asciiz "\n"
str_err1:   .asciiz "Loi E"
str_err2:   .asciiz " tai cot "

# Sau cau cua che do demo (#) theo Bang 13 voi OP(4) = '>'
demo_1:     .asciiz "e = a + 5"
demo_2:     .asciiz "e = a + (b - 3)"
demo_3:     .asciiz "f = d - b - c"
demo_4:     .asciiz "g = a + b > d - 70"
demo_5:     .asciiz "h = (a > b) + (c > d) - 1"
demo_6:     .asciiz "e = e + 1"
demo_table: .word demo_1, demo_2, demo_3, demo_4, demo_5, demo_6

.text
.globl main


# main
# Chuc nang : Vong lap giao dien nguoi dung (> , !, #, dong trong, cau gan).
# Tham so   : Khong.
# Ket qua   : Ket thuc bang syscall 10 khi nhap dong trong.
# Thay doi  : $t0-$t9, $a0-$a3, $v0-$v1, $s4-$s5

main:
main_loop:
    # In dau nhac "> "
    la      $a0, str_prompt
    li      $v0, 4
    syscall

    # Doc dong nhap (toi da 80 ky tu + '\n' + '\0')
    la      $a0, line_buf
    li      $a1, 82
    li      $v0, 8
    syscall

    # Kiem tra dong trong (ky tu dau la '\n', '\r' hoac '\0')
    la      $t0, line_buf
    lb      $t1, 0($t0)
    beq     $t1, $zero, main_exit
    li      $t2, 10                     # '\n'
    beq     $t1, $t2, main_exit
    li      $t2, 13                     # '\r'
    beq     $t1, $t2, main_exit

    # Kiem tra lenh '!' (bat/tat O1)
    li      $t2, 33                     # '!'
    bne     $t1, $t2, main_check_demo
    lb      $t3, 1($t0)
    beq     $t3, $zero, main_toggle_o1
    li      $t2, 10
    beq     $t3, $t2, main_toggle_o1
    li      $t2, 13
    beq     $t3, $t2, main_toggle_o1
    j       main_do_stmt

main_toggle_o1:
    lw      $t4, opt_o1
    xori    $t4, $t4, 1
    sw      $t4, opt_o1
    beq     $t4, $zero, main_print_o1_0
    la      $a0, str_o1_1
    li      $v0, 4
    syscall
    j       main_loop

main_print_o1_0:
    la      $a0, str_o1_0
    li      $v0, 4
    syscall
    j       main_loop

main_check_demo:
    # Kiem tra lenh '#' (che do demo 6 cau)
    li      $t2, 35                     # '#'
    bne     $t1, $t2, main_do_stmt
    lb      $t3, 1($t0)
    beq     $t3, $zero, main_run_demo
    li      $t2, 10
    beq     $t3, $t2, main_run_demo
    li      $t2, 13
    beq     $t3, $t2, main_run_demo
    j       main_do_stmt

main_run_demo:
    li      $s4, 0                      # chi so cau demo (0..5)
    la      $s5, demo_table
demo_loop:
    li      $t0, 6
    bge     $s4, $t0, main_loop
    sll     $t1, $s4, 2
    add     $t2, $s5, $t1
    lw      $a0, 0($t2)                 # dia chi chuoi demo thu i

    # In cau demo ra man hinh
    move    $t8, $a0
    li      $v0, 4
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall

    # Bien dich va chay cau demo
    move    $a0, $t8
    jal     process_line

    addi    $s4, $s4, 1
    j       demo_loop

main_do_stmt:
    la      $a0, line_buf
    jal     process_line
    j       main_loop

main_exit:
    li      $v0, 10
    syscall

# process_line
# Chuc nang : Goi compile cho 1 chuoi nguon; neu thanh cong thi in ma may hexa,
#             nhay vao vung code de chay va in ket qua; neu loi thi in thong bao.
# Tham so   : $a0 = dia chi chuoi nguon
# Ket qua   : Khong 
# Thay doi  : $t0-$t9, $a0-$a3, $v0-$v1

process_line:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $s4, 0($sp)

    jal     compile
    bne     $v0, $zero, proc_error

    # Luu chi so bien dich k ($v1) vao $s4
    move    $s4, $v1

    # In ma may trong vung code (den khi gap lenh jr $ra = 0x03E00008)
    la      $t0, code
    li      $t2, 0x03E00008
proc_print_loop:
    lw      $a0, 0($t0)
    move    $t1, $a0
    li      $v0, 34                     # in so nguyen dang hexa
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall
    beq     $t1, $t2, proc_exec
    addi    $t0, $t0, 4
    j       proc_print_loop

proc_exec:
    # Nhay vao vung code de chay ma vua sinh
    la      $a0, vars
    la      $t9, code
    jalr    $t9
    move    $t3, $v0                    # luu ket qua tra ve

    # In ten bien + " = " + gia tri + "\n"
    addi    $a0, $s4, 97                # 'a' + k
    li      $v0, 11
    syscall
    la      $a0, str_eq
    li      $v0, 4
    syscall
    move    $a0, $t3
    li      $v0, 1
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall
    j       proc_done

proc_error:
    # In "Loi E<ma> tai cot <cot>\n"
    move    $t0, $v0                    # ma loi (1, 2 hoac 3)
    la      $a0, str_err1
    li      $v0, 4
    syscall
    move    $a0, $t0
    li      $v0, 1
    syscall
    la      $a0, str_err2
    li      $v0, 4
    syscall
    lw      $a0, err_col
    li      $v0, 1
    syscall
    la      $a0, str_nl
    li      $v0, 4
    syscall

proc_done:
    lw      $s4, 0($sp)
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra


# PHAN 1: BO SINH MA (TV1 - 25521860)

# enc_r
# Chuc nang : Ma hoa lenh MIPS dinh dang R (op = 0, shamt = 0).
# Tham so   : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Ket qua   : $v0 = ma may 32 bit
# Thay doi  : $t0, $v0

enc_r:
    sll     $v0, $a0, 21                # rs << 21
    sll     $t0, $a1, 16                # rt << 16
    or      $v0, $v0, $t0
    sll     $t0, $a2, 11                # rd << 11
    or      $v0, $v0, $t0
    andi    $t0, $a3, 0x3F              # funct (6 bit thap)
    or      $v0, $v0, $t0
    jr      $ra


# enc_i
# Chuc nang : Ma hoa lenh MIPS dinh dang I (ho tro immediate am).
# Tham so   : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua   : $v0 = ma may 32 bit
# Thay doi  : $t0, $v0

enc_i:
    sll     $v0, $a0, 26                # op << 26
    sll     $t0, $a1, 21                # rs << 21
    or      $v0, $v0, $t0
    sll     $t0, $a2, 16                # rt << 16
    or      $v0, $v0, $t0
    andi    $t0, $a3, 0xFFFF            # giu 16 bit thap cua immediate
    or      $v0, $v0, $t0
    jr      $ra


# emit
# Chuc nang : Ghi 1 lenh 32 bit vao vi tri ke tiep trong vung code va tang $s1.
# Tham so   : $a0 = lenh 32 bit
# Ket qua   : Ghi vao 0($s1), $s1 = $s1 + 4
# Thay doi  : $s1

emit:
    sw      $a0, 0($s1)
    addi    $s1, $s1, 4
    jr      $ra


# gen_const
# Chuc nang : Sinh lenh addi TR(d), $zero, n va tang d ($s2).
#             Voi m = 4 (chan), TR(d) = 8 + d.
# Tham so   : $a0 = hang so n (0..32767)
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 + 1
# Thay doi  : $a0-$a3, $t0, $v0, $s1, $s2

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


# gen_var
# Chuc nang : Sinh lenh lw TR(d), 4k($a0) va tang d ($s2).
# Tham so   : $a0 = chi so bien k (0..7 tuong ung a..h)
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 + 1
# Thay doi  : $a0-$a3, $t0, $v0, $s1, $s2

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


# gen_op
# Chuc nang : Sinh lenh TR(d-2) = TR(d-2) op TR(d-1), sau do giam d ($s2).
#             Ho tro toi uu O1 cho '+' va '-' neu lenh vua sinh la addi TR(d-1), $zero, n.
#             Voi m = 4: OP = '>' sinh slt TR(d-2), TR(d-1), TR(d-2) (funct = 0x2A).
# Tham so   : $a0 = ky tu phep toan ('+', '-', hoac '>')
# Ket qua   : Lenh duoc ghi vao code, $s2 = $s2 - 1
# Thay doi  : $a0-$a3, $t0-$t5, $v0, $s1, $s2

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

# gen_end
# Chuc nang : Sinh 3 lenh ket thuc thu tuc:
#               sw  TR(0), 4k($a0)
#               add $v0, TR(0), $zero
#               jr  $ra
# Tham so   : $a0 = chi so bien dich k (0..7)
# Ket qua   : 3 lenh duoc ghi vao code
# Thay doi  : $a0-$a3, $t0, $v0, $s1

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


# PHAN 2: BO PHAN TICH CU PHAP (TV2 - 25521717)

# peek
# Chuc nang : Bo qua dau cach (' ') va tab ('\t'), tra ve ky tu hien tai (chua doc qua).
# Tham so   : Su dung $s0 (src_ptr)
# Ket qua   : $v0 = ma ASCII cua ky tu hien tai, $s0 tro toi ky tu do
# Thay doi  : $s0, $t0, $v0

peek:
    lb      $v0, 0($s0)
    li      $t0, 32                     # ' '
    beq     $v0, $t0, peek_skip
    li      $t0, 9                      # '\t'
    beq     $v0, $t0, peek_skip
    jr      $ra
peek_skip:
    addi    $s0, $s0, 1
    j       peek

# expr
# Chuc nang : Phan tich luat expr -> sum { '>' sum } (tang 3, OP(4) = '>').
#             Khung ngan xep: 4 byte (luu $ra).
# Tham so   : Su dung $s0, $s1, $s2
# Ket qua   : Sinh ma cho bieu thuc, de lai 1 gia tri trong thanh ghi tam
# Thay doi  : $a0-$a3, $t0-$t5, $v0, $s0-$s2

expr:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    jal     sum
expr_loop:
    jal     peek
    li      $t0, 62                     # '>' = OP(4)
    bne     $v0, $t0, expr_done
    addi    $s0, $s0, 1                 # doc qua '>'
    jal     sum
    li      $a0, 62                     # gen_op('>')
    jal     gen_op
    j       expr_loop

expr_done:
    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra


# sum
# Chuc nang : Phan tich luat sum -> factor { '+' factor | '-' factor } (tang 2).
#             Khung ngan xep: 8 byte (luu $ra va ky tu phep toan '+'/'-').
# Tham so   : Su dung $s0, $s1, $s2
# Ket qua   : Sinh ma cho tong/hieu, tinh tu trai sang phai
# Thay doi  : $a0-$a3, $t0-$t5, $v0, $s0-$s2

sum:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)

    jal     factor
sum_loop:
    jal     peek
    li      $t0, 43                     # '+'
    beq     $v0, $t0, sum_op
    li      $t0, 45                     # '-'
    bne     $v0, $t0, sum_done

sum_op:
    sw      $v0, 0($sp)                 # luu dau '+' hoac '-' qua loi goi factor
    addi    $s0, $s0, 1                 # doc qua dau
    jal     factor
    lw      $a0, 0($sp)                 # lay lai dau
    jal     gen_op
    j       sum_loop

sum_done:
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra


# factor
# Chuc nang : Phan tich luat factor -> number | var | '(' expr ')' (tang 1).
#             Kiem tra loi E1 (sai cu phap), E2 (so > 32767), E3 (d >= 8).
#             Khung ngan xep: 4 byte (luu $ra).
# Tham so   : Su dung $s0, $s1, $s2
# Ket qua   : Sinh ma nap toan hang vao TR(d) hoac tinh bieu thuc trong ngoac
# Thay doi  : $a0-$a3, $t0-$t5, $v0, $s0-$s2

factor:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    jal     peek

    # 1. Kiem tra '('
    li      $t0, 40                     # '('
    beq     $v0, $t0, factor_paren

    # 2. Kiem tra chu so '0'..'9'
    li      $t0, 48                     # '0'
    blt     $v0, $t0, factor_check_var
    li      $t0, 57                     # '9'
    ble     $v0, $t0, factor_num

factor_check_var:
    # 3. Kiem tra bien 'a'..'h'
    li      $t0, 97                     # 'a'
    blt     $v0, $t0, factor_err1
    li      $t0, 104                    # 'h'
    bgt     $v0, $t0, factor_err1

    # Hop le la bien: kiem tra E3 (d >= 8) truoc khi sinh ma
    move    $t1, $s0                    # luu vi tri ky tu dau toan hang
    li      $t2, 8
    bge     $s2, $t2, factor_err3

    addi    $a0, $v0, -97               # k = char - 'a'
    addi    $s0, $s0, 1                 # doc qua ten bien
    jal     gen_var
    j       factor_done

factor_num:
    move    $t1, $s0                    # luu vi tri chu so dau tien (cho E2/E3)
    li      $t2, 0                      # n = 0
    li      $t3, 32767                  # gioi han tren
factor_num_loop:
    lb      $t4, 0($s0)
    li      $t0, 48                     # '0'
    blt     $t4, $t0, factor_num_end
    li      $t0, 57                     # '9'
    bgt     $t4, $t0, factor_num_end

    # n = n * 10 + (ch - '0')  (dung dich bit: n*10 = n*8 + n*2)
    sll     $t5, $t2, 3
    sll     $t0, $t2, 1
    add     $t2, $t5, $t0
    addi    $t4, $t4, -48
    add     $t2, $t2, $t4

    # Kiem tra > 32767 ngay sau moi chu so (tranh tran 32-bit)
    bgt     $t2, $t3, factor_err2
    addi    $s0, $s0, 1
    j       factor_num_loop

factor_num_end:
    # Kiem tra E3 (d >= 8)
    li      $t0, 8
    bge     $s2, $t0, factor_err3
    move    $a0, $t2
    jal     gen_const
    j       factor_done

factor_paren:
    addi    $s0, $s0, 1                 # doc qua '('
    jal     expr
    jal     peek
    li      $t0, 41                     # ')'
    bne     $v0, $t0, factor_err1
    addi    $s0, $s0, 1                 # doc qua ')'
    j       factor_done

factor_err1:
    li      $a0, 1                      # E1
    move    $a1, $s0
    j       raise_error

factor_err2:
    li      $a0, 2                      # E2
    move    $a1, $t1                    # cot chu so dau tien
    j       raise_error

factor_err3:
    li      $a0, 3                      # E3
    move    $a1, $t1                    # cot ky tu dau toan hang
    j       raise_error

factor_done:
    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra


# PHAN 3: BIEN DICH VA BAO LOI (TV3 - 25521678)

# compile
# Chuc nang : Bien dich 1 cau gan (stmt -> var '=' expr) thanh ma may trong code.
#             Khong in ra man hinh. Luu $sp tai dau thu tuc de thoat loi an toan.
# Tham so   : $a0 = dia chi chuoi nguon (ket thuc bang 0 hoac '\n')
# Ket qua   : Thanh cong: $v0 = 0, $v1 = chi so bien duoc gan (0..7)
#             Co loi    : $v0 = 1, 2 hoac 3 (theo Bang 9), err_col luu cot loi
# Thay doi  : $a0-$a3, $t0-$t5, $v0-$v1 (bao toan $s0-$s3, $ra, $sp cua ben goi)

compile:
    addi    $sp, $sp, -20
    sw      $ra, 16($sp)
    sw      $s0, 12($sp)
    sw      $s1, 8($sp)
    sw      $s2, 4($sp)
    sw      $s3, 0($sp)

    # Luu $sp de raise_error khoi phuc thang khi gap loi o sau trong de quy
    sw      $sp, saved_sp

    # Khoi tao trang thai trinh bien dich
    sw      $a0, src_start
    sw      $zero, err_code
    sw      $zero, err_col
    move    $s0, $a0                    # src_ptr = dia chi dau chuoi
    la      $s1, code                   # code_ptr = dau vung code
    li      $s2, 0                      # d = 0

    # 1. Doc bien dich (a..h)
    jal     peek
    li      $t0, 97                     # 'a'
    blt     $v0, $t0, compile_err1
    li      $t0, 104                    # 'h'
    bgt     $v0, $t0, compile_err1
    addi    $s3, $v0, -97               # luu chi so bien dich k vao $s3
    addi    $s0, $s0, 1

    # 2. Doc dau '='
    jal     peek
    li      $t0, 61                     # '='
    bne     $v0, $t0, compile_err1
    addi    $s0, $s0, 1

    # 3. Phan tich va sinh ma cho expr
    jal     expr

    # 4. Kiem tra ket thuc dong (khong con ky tu thua)
    jal     peek
    beq     $v0, $zero, compile_finish
    li      $t0, 10                     # '\n'
    beq     $v0, $t0, compile_finish
    li      $t0, 13                     # '\r'
    beq     $v0, $t0, compile_finish
    j       compile_err1

compile_finish:
    # 5. Sinh 3 lenh ket thuc (sw, add $v0, jr $ra)
    move    $a0, $s3
    jal     gen_end

    li      $v0, 0                      # thanh cong
    move    $v1, $s3                    # tra ve chi so bien dich k
    j       compile_return

compile_err1:
    li      $a0, 1
    move    $a1, $s0
    j       raise_error


# raise_error
# Chuc nang : Ghi nhan ma loi va cot loi (dem tu 1), thu hoi toan bo khung ngan
#             xep de quy bang saved_sp va quay ve compile_return.
# Tham so   : $a0 = ma loi (1..3), $a1 = dia chi ky tu gay loi trong chuoi
# Ket qua   : $v0 = ma loi, err_code va err_col duoc cap nhat

raise_error:
    sw      $a0, err_code
    lw      $t0, src_start
    sub     $t1, $a1, $t0
    addi    $t1, $t1, 1                 # cot dem tu 1
    sw      $t1, err_col
    lw      $sp, saved_sp               # thu hoi toan bo khung ngan xep con
    move    $v0, $a0                    # tra ve ma loi trong $v0

compile_return:
    lw      $s3, 0($sp)
    lw      $s2, 4($sp)
    lw      $s1, 8($sp)
    lw      $s0, 12($sp)
    lw      $ra, 16($sp)
    addi    $sp, $sp, 20
    jr      $ra
