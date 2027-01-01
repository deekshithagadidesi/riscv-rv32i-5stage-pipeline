.globl _start
_start:
    li   x10, 5
    jal  ra, double
    jal  ra, double
    li   x11, 99
end:
    j    end
double:
    add  x10, x10, x10
    ret
