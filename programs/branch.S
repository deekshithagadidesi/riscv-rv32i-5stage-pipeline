.globl _start
_start:
    li x1, 5
    li x2, 5
    li x3, -1
    li x4, 1
    li x10, 0
    beq  x1, x2, L1
    addi x10, x10, 100
L1: addi x10, x10, 1
    bne  x1, x2, L2
    addi x10, x10, 2
L2: blt  x3, x4, L3
    addi x10, x10, 100
L3: bge  x3, x4, L4
    addi x10, x10, 4
L4: bltu x4, x3, L5
    addi x10, x10, 100
L5: bgeu x4, x3, L6
    addi x10, x10, 8
L6: bge  x1, x2, L7
    addi x10, x10, 100
L7: blt  x1, x2, L8
    addi x10, x10, 16
L8: beq  x1, x4, L9
    addi x10, x10, 32
L9: nop
end: j end
