#!/bin/bash
# Interactive GDB Testing Script for Diablo 2 Container

echo "========================================="
echo "  Diablo 2 GDB Interactive Test Suite"
echo "========================================="
echo ""

# Function to check and restart gdbserver if needed
ensure_gdbserver() {
    echo "[*] Checking GDB server status..."
    
    # Find game process
    GAME_PID=$(ps aux | grep 'Game.exe -ns -3dfx' | grep -v grep | head -1 | awk '{print $2}')
    
    if [ -z "$GAME_PID" ]; then
        echo "[!] ERROR: Game.exe not running!"
        return 1
    fi
    
    echo "[+] Game.exe PID: $GAME_PID"
    
    # Check if gdbserver is running
    if ! pgrep -f "gdbserver.*$GAME_PID" > /dev/null; then
        echo "[!] GDBserver not running, starting..."
        pkill -9 gdbserver 2>/dev/null
        sleep 1
        
        # Start gdbserver
        gdbserver --attach :4444 $GAME_PID > /tmp/gdbserver.log 2>&1 &
        GDB_PID=$!
        echo "[+] Started gdbserver (PID: $GDB_PID)"
        sleep 3
    else
        echo "[+] GDBserver is running"
    fi
    
    # Verify port is listening
    if netstat -tuln | grep -q ":4444.*LISTEN"; then
        echo "[✓] Port 4444 is LISTENING"
        return 0
    else
        echo "[✗] Port 4444 is NOT listening!"
        return 1
    fi
}

# Function to run GDB commands
run_gdb_command() {
    local cmd_name="$1"
    local gdb_cmds="$2"
    
    echo ""
    echo ">>> Running: $cmd_name"
    echo "------------------------------------"
    
    # Create temporary GDB script
    cat > /tmp/gdb_cmd.txt << EOF
set pagination off
set confirm off
set height unlimited
target remote localhost:4444
$gdb_cmds
detach
quit
EOF
    
    # Run GDB
    timeout 10 gdb -quiet -batch -x /tmp/gdb_cmd.txt 2>&1 | grep -v "warning:" | grep -v "Reading" | tail -30
    
    echo "------------------------------------"
}

# Main execution
main() {
    # Ensure gdbserver is running
    if ! ensure_gdbserver; then
        echo ""
        echo "[✗] Failed to start GDB server!"
        exit 1
    fi
    
    echo ""
    echo "========================================="
    echo "  Running GDB Tests"
    echo "========================================="
    
    # Test 1: Get program info
    run_gdb_command "Program Information" "info program"
    
    # Test 2: List threads
    run_gdb_command "Thread List" "info threads"
    
    # Test 3: Show registers
    run_gdb_command "CPU Registers" "info registers"
    
    # Test 4: Memory dump at current EIP
    run_gdb_command "Memory at EIP" "x/16xb \$eip"
    
    # Test 5: Stack backtrace
    run_gdb_command "Stack Backtrace" "backtrace 10"
    
    # Test 6: Show loaded libraries
    run_gdb_command "Loaded Shared Libraries" "info sharedlibrary" | grep -i "d2"
    
    echo ""
    echo "========================================="
    echo "  All Tests Complete!"
    echo "========================================="
    echo ""
    echo "GDB server is still running on port 4444"
    echo "You can connect manually with:"
    echo "  gdb -ex 'target remote localhost:4444'"
    echo ""
}

# Run main function
main
