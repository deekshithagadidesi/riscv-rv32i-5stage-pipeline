import re, sys
name = sys.argv[1]
SP = re.compile(r'core\s+\d+:\s+\d+\s+0x([0-9a-f]+)\s+\(0x([0-9a-f]+)\)(.*)')
WR = re.compile(r'\bx\s*(\d+)\s+0x([0-9a-f]+)')
M = 0xFFFFFFFF

spike = []
for line in open(name + '.spike.log'):
    m = SP.search(line)
    if not m: continue
    pc = int(m.group(1), 16)
    if pc < 0x80000000: continue            # skip Spike's start-up code
    ins = int(m.group(2), 16)
    w = WR.search(m.group(3))
    wr = (int(w.group(1)), int(w.group(2), 16) & M) if w else None
    spike.append((pc & M, ins, wr))
    if ins == 0x6F: break                   # end-of-program loop

rtl = []
for line in open('/mnt/c/riscv/rtl.trace'):
    p = line.split()
    if len(p) < 2: continue
    wr = (int(p[2][1:]), int(p[3], 16)) if len(p) == 4 else None
    rtl.append((int(p[0], 16), int(p[1], 16), wr))
    if int(p[1], 16) == 0x6F: break

def show(t):
    pc, ins, wr = t
    return "pc=%08x instr=%08x %s" % (pc, ins, ("x%d<=%08x" % wr) if wr else "(no reg write)")

n = min(len(spike), len(rtl))
for i in range(n):
    if spike[i] != rtl[i]:
        print("MISMATCH at instruction #%d" % i)
        for j in range(max(0, i - 3), i):
            print("   ok   :", show(spike[j]))
        print("   SPIKE:", show(spike[i]))
        print("   RTL  :", show(rtl[i]))
        sys.exit(1)
if len(spike) != len(rtl):
    print("LENGTH DIFFERENCE: spike=%d rtl=%d (all %d common instructions match)" % (len(spike), len(rtl), n))
    sys.exit(1)
print("MATCH: all %d instructions identical to Spike" % n)
