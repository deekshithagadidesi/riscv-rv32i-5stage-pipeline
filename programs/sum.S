.globl _start
_start:
    li   x1, 0
    li   x2, 1
    li   x3, 101
loop:
    add  x1, x1, x2
    addi x2, x2, 1
    bne  x2, x3, loop
end:
    j    end
