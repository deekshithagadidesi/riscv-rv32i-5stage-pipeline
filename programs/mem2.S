.globl _start
_start:
    lui  x5, 0x80001
    li   x1, 0x12345678
    sw   x1, 0(x5)
    li   x2, 0x80
    sb   x2, 4(x5)
    li   x3, -2
    sh   x3, 8(x5)
    lw   x10, 0(x5)
    lb   x11, 0(x5)
    lb   x12, 1(x5)
    lbu  x13, 4(x5)
    lb   x14, 4(x5)
    lh   x15, 8(x5)
    lhu  x16, 8(x5)
    lh   x17, 2(x5)
end: j end
