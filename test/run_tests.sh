#!/bin/bash
# al_nand driver test suite — run on target hardware
# Usage: bash run_tests.sh

set -u
PASS=0
FAIL=0
WARN=0

pass() { echo "  [PASS] $1"; PASS=$((PASS+1)); }
fail() { echo "  [FAIL] $1"; FAIL=$((FAIL+1)); }
warn() { echo "  [WARN] $1"; WARN=$((WARN+1)); }

echo "========================================"
echo " al_nand driver test suite"
echo " $(date)"
echo "========================================"
echo

# -----------------------------------------------
echo "--- 1. Module loaded ---"
if lsmod | grep -q al_nand; then
    pass "al_nand module loaded"
else
    fail "al_nand module NOT loaded"
fi
echo

# -----------------------------------------------
echo "--- 2. MTD devices ---"
if [ -e /proc/mtd ]; then
    MTD_COUNT=$(grep -c "mtd" /proc/mtd 2>/dev/null || echo 0)
    if [ "$MTD_COUNT" -gt 0 ]; then
        pass "$MTD_COUNT MTD partitions found"
        cat /proc/mtd | while read l; do
            echo "       $l"
        done
    else
        fail "No MTD partitions"
    fi
else
    fail "/proc/mtd does not exist"
fi
echo

# -----------------------------------------------
echo "--- 3. MTD device nodes ---"
MTD_NODES=$(ls /dev/mtd[0-9]* 2>/dev/null | wc -l)
if [ "$MTD_NODES" -gt 0 ]; then
    pass "$MTD_NODES MTD device nodes in /dev"
else
    fail "No MTD device nodes"
fi
echo

# -----------------------------------------------
echo "--- 4. NAND info via mtdinfo ---"
if command -v mtdinfo &>/dev/null; then
    for dev in /dev/mtd[0-9]; do
        [ -e "$dev" ] || continue
        NAME=$(mtdinfo "$dev" 2>/dev/null | grep "Name:" | awk '{print $2}')
        SIZE=$(mtdinfo "$dev" 2>/dev/null | grep "Total" | awk '{print $NF}')
        TYPE=$(mtdinfo "$dev" 2>/dev/null | grep "Type:" | awk '{print $2}')
        echo "       $dev: $NAME ($SIZE, $TYPE)"
    done
    pass "mtdinfo accessible"
else
    warn "mtdinfo not installed (apt install mtd-utils)"
fi
echo

# -----------------------------------------------
echo "--- 5. NAND read test ---"
# Read first 4096 bytes from mtd0 (non-destructive)
if [ -e /dev/mtd0ro ]; then
    if dd if=/dev/mtd0ro of=/dev/null bs=4096 count=1 2>/dev/null; then
        pass "Read from mtd0 OK"
    else
        fail "Read from mtd0 failed"
    fi
else
    warn "/dev/mtd0ro not found"
fi
echo

# -----------------------------------------------
echo "--- 6. ECC stats ---"
ECC_DIR="/sys/devices/platform/soc"
ECC_FILES=$(find /sys -name "corrected_bits" -path "*mtd*" 2>/dev/null)
if [ -n "$ECC_FILES" ]; then
    echo "$ECC_FILES" | while read f; do
        VAL=$(cat "$f" 2>/dev/null)
        echo "       $f: $VAL"
    done
    pass "ECC stats accessible"
else
    # Try via /sys/class/mtd
    for d in /sys/class/mtd/mtd*/; do
        [ -d "$d" ] || continue
        CORR=$(cat "${d}ecc_failures" 2>/dev/null)
        STATS=$(cat "${d}ecc_stats/corrected" 2>/dev/null)
        NAME=$(cat "${d}name" 2>/dev/null)
        if [ -n "$CORR" ]; then
            echo "       $NAME: failures=$CORR corrected=${STATS:-n/a}"
            if [ "$CORR" -gt 0 ]; then
                warn "$NAME has $CORR ECC failures"
            fi
        fi
    done
    pass "ECC stats via sysfs"
fi
echo

# -----------------------------------------------
echo "--- 7. Kernel NAND info ---"
NAND_INFO=$(dmesg 2>/dev/null | grep -iE "nand|mtd" | grep -v "mtdblock" | tail -10)
if [ -n "$NAND_INFO" ]; then
    pass "NAND info in dmesg"
    echo "$NAND_INFO" | while read l; do
        echo "       $l"
    done
else
    warn "No NAND info in dmesg (may have scrolled out)"
fi
echo

# -----------------------------------------------
echo "--- 8. dmesg errors ---"
NAND_ERRS=$(dmesg 2>/dev/null | grep -iE "al.nand|nand" | grep -iE "error|fail|warn|bug|oops" | tail -5)
if [ -z "$NAND_ERRS" ]; then
    pass "No NAND errors in dmesg"
else
    fail "NAND errors in dmesg:"
    echo "$NAND_ERRS" | while read l; do
        echo "       $l"
    done
fi
echo

# -----------------------------------------------
echo "========================================"
echo " Results: $PASS PASS, $FAIL FAIL, $WARN WARN"
echo "========================================"

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
exit 0
