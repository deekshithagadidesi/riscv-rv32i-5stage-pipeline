#!/bin/bash
# usage (from ~/riscv):  bash /mnt/c/riscv/prep2.sh <name>     (uses <name>.S)
D=/mnt/c/riscv
N=$1
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -T $HOME/riscv/link.ld -o $N.elf $N.S || exit 1
riscv64-unknown-elf-objcopy -O binary -j .text $N.elf $N.bin
python3 $D/mkhex.py $N.bin $D/program.hex
timeout -s KILL 10 spike --isa=rv32i -l --log-commits $N.elf < /dev/null 2>&1 | head -n 5000 > $N.spike.log
rm -f $D/rtl.trace
echo "PREP DONE: program.hex written, Spike log has $(grep -c ' 3 0x8' $N.spike.log) instruction lines"
echo "Next: run  C:\\riscv\\run_sim.bat lockstep_tb  in Windows Command Prompt, then:  python3 /mnt/c/riscv/compare.py $N"
