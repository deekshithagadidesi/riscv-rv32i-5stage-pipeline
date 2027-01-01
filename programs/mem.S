.globl _start
_start:
    li   x1, 0x12345678
    sw   x1, 0(x0)
    lw   x2, 0(x0)
    lb   x3, 0(x0)
    lb   x4, 3(x0)
    li   x5, 0x80
    sb   x5, 4(x0)
    lb   x6, 4(x0)
    lbu  x7, 4(x0)
    li   x8, -2
    sh   x8, 8(x0)
    lh   x9, 8(x0)
    lhu  x10, 8(x0)
end:
    j    end
