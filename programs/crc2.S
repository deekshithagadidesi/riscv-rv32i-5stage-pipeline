.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000: where the packet lives in data memory
    # ---- setup: write the packet into memory (not part of the parser) ----
    li   t0, 0x09
    sb   t0, 0(s0)
    sb   x0, 1(s0)
    sb   x0, 2(s0)
    li   t0, 0x07
    sb   t0, 3(s0)
    li   t0, 0x01
    sb   t0, 4(s0)
    li   t0, 0x01
    sb   t0, 5(s0)
    sb   x0, 6(s0)
    sb   x0, 7(s0)
    sb   x0, 8(s0)
    sb   x0, 9(s0)
    sb   x0, 10(s0)
    sb   x0, 11(s0)
    sb   x0, 12(s0)
    li   t0, 0x02
    sb   t0, 13(s0)
    li   t0, 0x03
    sb   t0, 14(s0)
    li   t0, 0x51
    sb   t0, 15(s0)
    li   t0, 0x04
    sb   t0, 16(s0)
    li   t0, 0x03
    sb   t0, 17(s0)
    li   t0, 0xa4
    sb   t0, 18(s0)
    li   t0, 0xac
    sb   t0, 19(s0)
    # ---- parser: CRC over the 18 covered bytes, then the hidden byte ----
    li   a1, 0xFFFF          # CRC starts at 0xFFFF
    mv   s1, s0              # s1 = pointer to the current byte
    addi s2, s0, 18          # s2 = end of the covered bytes
loop:
    lbu  a0, 0(s1)           # next byte
    jal  ra, crc_step
    addi s1, s1, 1
    bne  s1, s2, loop
    li   a0, 50              # the hidden CRC_EXTRA byte for HEARTBEAT
    jal  ra, crc_step
    # ---- compare with the checksum that arrived in the packet ----
    lbu  t0, 18(s0)          # received checksum, low byte
    lbu  t1, 19(s0)          # received checksum, high byte
    slli t1, t1, 8
    or   t0, t0, t1
    li   a2, 0               # a2 = result: 0 = bad checksum
    bne  a1, t0, done
    li   a2, 1               # a2 = 1 means checksum OK
done: j done

# crc_step: a0 = new byte, a1 = current CRC  ->  a1 = updated CRC
crc_step:
    andi t0, a1, 0xFF
    xor  t0, a0, t0
    slli t1, t0, 4
    xor  t0, t0, t1
    andi t0, t0, 0xFF
    srli t1, a1, 8
    slli t2, t0, 8
    xor  t1, t1, t2
    slli t2, t0, 3
    xor  t1, t1, t2
    srli t2, t0, 4
    xor  t1, t1, t2
    mv   a1, t1
    ret
