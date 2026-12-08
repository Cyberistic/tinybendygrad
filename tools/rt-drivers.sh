#!/bin/sh
# Run the 20 runtime gate drivers, one at a time under the bend lock, into a directory.
# usage: tools/rt-drivers.sh <outdir>
set -u
OUT="${1:?usage: tools/rt-drivers.sh <outdir>}"
mkdir -p "$OUT"
cd "$(dirname "$0")/.." || exit 1
for d in amdev memory objc ops_amd ops_cl ops_cpu ops_disk ops_dsp ops_metal \
         ops_npy ops_nv ops_nvme ops_python ops_qcom ops_rdma ops_webgpu \
         support-elf system webgpu_call exec; do
  checks/bendlock.sh -- .venv/bin/python checks/bounded.py --mb 4096 --seconds 600 -- \
    bin/bend "gates/$d-gate.bend" > "$OUT/$d.stdout" 2> "$OUT/$d.stderr"
  printf '%-14s %5s lines  %s\n' "$d" "$(wc -l < "$OUT/$d.stdout" | tr -d ' ')" \
    "$(grep -o 'WITHIN-LIMITS\|KILLED-ON-MEMORY\|TIMED-OUT\|NOT-STARTED\|NO-VERDICT' "$OUT/$d.stderr" | head -1)"
done
