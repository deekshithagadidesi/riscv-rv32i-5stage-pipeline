#!/bin/bash
# regress.sh - run the Spike match + CPI for every program on the 5-stage pipeline
# usage (Ubuntu):  bash /mnt/c/riscv/regress.sh
PROGS="sum logic call branch upper mem2 crc1 crc2 crc3"
mkdir -p ~/riscv
echo "program | Spike match | cycles / CPI"
echo "--------------------------------------------------------------"
for n in $PROGS; do
    cd ~/riscv
    if [ -f /mnt/c/riscv/$n.S ]; then cp /mnt/c/riscv/$n.S ~/riscv/; fi
    if [ ! -f ~/riscv/$n.S ]; then echo "$n | source $n.S not found in ~/riscv or C:\\riscv, skipped"; continue; fi
    bash /mnt/c/riscv/prep2.sh $n > /dev/null 2>&1
    cd /mnt/c/riscv/sim
    tb=$(timeout 300 cmd.exe /c "C:\\riscv\\run_pipe.bat cpu_pipe_lockstep_tb" < /dev/null 2>&1 | tr -d '\r' | grep "^TB:")
    cd ~/riscv
    cmp=$(python3 /mnt/c/riscv/compare.py $n 2>&1 | tail -1)
    echo "$n | $cmp | $tb"
done
echo "--------------------------------------------------------------"
echo "done"
