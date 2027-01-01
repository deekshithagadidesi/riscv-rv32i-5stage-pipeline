.globl _start
_start:
    lui   x1, 0x12345
    auipc x2, 0x1
    addi  x3, x1, 0x678
    andi  x4, x3, 0xFF
    ori   x5, x3, 0x700
    xori  x6, x3, -1
    slti  x7, x3, -5
    sltiu x8, x3, -5
    slli  x9, x3, 4
    srli  x10, x3, 4
    lui   x12, 0x80000
    srai  x12, x12, 8
    srli  x13, x12, 28
    add   x14, x12, x3
    sub   x15, x3, x12
end: j end
