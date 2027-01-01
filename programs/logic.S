.globl _start
_start:
    li   x1, 0xF0F0
    li   x2, 0x0FF0
    and  x3, x1, x2
    or   x4, x1, x2
    xor  x5, x1, x2
    slli x6, x1, 4
    srli x7, x1, 4
    li   x8, -16
    srai x9, x8, 2
    srli x11, x8, 28
    slt  x12, x8, x1
    sltu x13, x8, x1
    sub  x14, x1, x2
end:
    j    end
