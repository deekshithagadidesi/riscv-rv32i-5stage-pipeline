.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000: the byte stream lives here
    # ---- setup: write the incoming byte stream into memory (stands in for the radio) ----
    sb   x0, 0(s0)
    li   t0, 0x55
    sb   t0, 1(s0)
    li   t0, 0xfd
    sb   t0, 2(s0)
    li   t0, 0x09
    sb   t0, 3(s0)
    sb   x0, 4(s0)
    sb   x0, 5(s0)
    li   t0, 0x07
    sb   t0, 6(s0)
    li   t0, 0x01
    sb   t0, 7(s0)
    li   t0, 0x01
    sb   t0, 8(s0)
    sb   x0, 9(s0)
    sb   x0, 10(s0)
    sb   x0, 11(s0)
    sb   x0, 12(s0)
    sb   x0, 13(s0)
    sb   x0, 14(s0)
    sb   x0, 15(s0)
    li   t0, 0x02
    sb   t0, 16(s0)
    li   t0, 0x03
    sb   t0, 17(s0)
    li   t0, 0x51
    sb   t0, 18(s0)
    li   t0, 0x04
    sb   t0, 19(s0)
    li   t0, 0x03
    sb   t0, 20(s0)
    li   t0, 0xa4
    sb   t0, 21(s0)
    li   t0, 0xac
    sb   t0, 22(s0)
    li   t0, 0x12
    sb   t0, 23(s0)
    li   t0, 0xfd
    sb   t0, 24(s0)
    li   t0, 0x09
    sb   t0, 25(s0)
    sb   x0, 26(s0)
    sb   x0, 27(s0)
    li   t0, 0x08
    sb   t0, 28(s0)
    li   t0, 0x01
    sb   t0, 29(s0)
    li   t0, 0x01
    sb   t0, 30(s0)
    sb   x0, 31(s0)
    sb   x0, 32(s0)
    sb   x0, 33(s0)
    sb   x0, 34(s0)
    sb   x0, 35(s0)
    sb   x0, 36(s0)
    sb   x0, 37(s0)
    li   t0, 0x02
    sb   t0, 38(s0)
    li   t0, 0x03
    sb   t0, 39(s0)
    li   t0, 0x71
    sb   t0, 40(s0)
    li   t0, 0x04
    sb   t0, 41(s0)
    li   t0, 0x03
    sb   t0, 42(s0)
    li   t0, 0x23
    sb   t0, 43(s0)
    li   t0, 0x4e
    sb   t0, 44(s0)
    li   t0, 0xfd
    sb   t0, 45(s0)
    li   t0, 0x09
    sb   t0, 46(s0)
    sb   x0, 47(s0)
    sb   x0, 48(s0)
    li   t0, 0x09
    sb   t0, 49(s0)
    li   t0, 0x01
    sb   t0, 50(s0)
    li   t0, 0x01
    sb   t0, 51(s0)
    sb   x0, 52(s0)
    sb   x0, 53(s0)
    sb   x0, 54(s0)
    sb   x0, 55(s0)
    sb   x0, 56(s0)
    sb   x0, 57(s0)
    sb   x0, 58(s0)
    li   t0, 0x02
    sb   t0, 59(s0)
    li   t0, 0x03
    sb   t0, 60(s0)
    li   t0, 0x51
    sb   t0, 61(s0)
    li   t0, 0x03
    sb   t0, 62(s0)
    li   t0, 0x03
    sb   t0, 63(s0)
    li   t0, 0x36
    sb   t0, 64(s0)
    li   t0, 0x4c
    sb   t0, 65(s0)
    # ---- parser ----
    mv   s1, s0              # s1 = read pointer
    addi s2, s0, 66         # s2 = end of the stream
    li   s3, 0               # s3 (x19) = good packets
    li   s4, 0               # s4 (x20) = bad packets
scan:
    bgeu s1, s2, finished
    lbu  t0, 0(s1)
    addi s1, s1, 1
    li   t1, 0xFD
    bne  t0, t1, scan        # not a start marker: keep looking
    # found 0xFD; s1 now points at the length byte
    sub  t0, s2, s1          # bytes left in the stream
    lbu  s5, 0(s1)           # s5 = payload length
    addi t1, s5, 11          # bytes this packet still needs
    bltu t0, t1, finished    # packet cut off: stop
    lbu  t0, 6(s1)           # message id (3 bytes) must be 0 = HEARTBEAT
    lbu  t1, 7(s1)
    lbu  t2, 8(s1)
    or   t0, t0, t1
    or   t0, t0, t2
    bne  t0, x0, bad
    li   a1, 0xFFFF
    mv   s6, s1              # s6 = pointer for the CRC loop
    addi s7, s1, 9
    add  s7, s7, s5          # s7 = end of the covered bytes
crcloop:
    lbu  a0, 0(s6)
    jal  ra, crc_step
    addi s6, s6, 1
    bne  s6, s7, crcloop
    li   a0, 50              # hidden CRC_EXTRA byte
    jal  ra, crc_step
    lbu  t0, 0(s6)           # checksum that arrived, low byte
    lbu  t1, 1(s6)           # high byte
    slli t1, t1, 8
    or   t0, t0, t1
    bne  a1, t0, bad
    addi s3, s3, 1           # good packet
    addi s1, s6, 2           # skip past the whole packet
    j    scan
bad:
    addi s4, s4, 1           # bad packet: keep scanning just after its start marker
    j    scan
finished: j finished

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
