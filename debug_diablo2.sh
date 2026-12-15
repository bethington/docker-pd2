#!/bin/bash
# debug_diablo2.sh - Wrapper script for debugging Diablo 2 with GDB

echo "=== Diablo 2 GDB Debugging Wrapper ==="
echo ""

# Configuration
GAME_DIR="/game/pd2/ProjectD2"
GAME_EXE="Game.exe"
GDB_PORT="${GDB_PORT:-4444}"
DEBUG_MODE="${DEBUG_MODE:-gdb}"
LOG_FILE="/memory_dumps/debug_session_$(date +%Y%m%d_%H%M%S).log"

# Copy gdbinit to user home
cp /.gdbinit /root/.gdbinit 2>/dev/null || cp /game/.gdbinit /root/.gdbinit 2>/dev/null

cd "$GAME_DIR"

echo "Game Directory: $GAME_DIR"
echo "Executable: $GAME_EXE"
echo "Debug Mode: $DEBUG_MODE"
echo "Log File: $LOG_FILE"
echo ""

# Function to wait for Wine process to start
wait_for_wine_process() {
    echo "Waiting for Wine process to initialize..."
    for i in {1..30}; do
        WINE_PID=$(pgrep -f "$GAME_EXE" | head -1)
        if [ -n "$WINE_PID" ]; then
            echo "✅ Wine process found: PID=$WINE_PID"
            return 0
        fi
        sleep 1
        echo -n "."
    done
    echo ""
    echo "❌ Wine process not found after 30 seconds"
    return 1
}

# Function to find game process PID
find_game_pid() {
    pgrep -f "Game.exe" | head -1
}

case "$DEBUG_MODE" in
    "winedbg")
        echo "🍷 Starting with winedbg (Wine's built-in debugger)..."
        echo "Connect with: winedbg --gdb"
        echo ""
        # Start winedbg with GDB server mode
        winedbg --gdb --no-start wine "$GAME_EXE" -ns -3dfx 2>&1 | tee "$LOG_FILE" &
        DEBUG_PID=$!
        echo "Winedbg process started: PID=$DEBUG_PID"
        ;;
        
    "gdbserver")
        echo "🔧 Starting with gdbserver (remote debugging)..."
        echo "Connect from host with: gdb -ex 'target remote localhost:$GDB_PORT'"
        echo ""
        # Start game first, then attach gdbserver
        wine "$GAME_EXE" -ns -3dfx 2>&1 | tee "$LOG_FILE" &
        GAME_PID=$!
        
        if wait_for_wine_process; then
            WINE_PID=$(find_game_pid)
            echo "Attaching gdbserver to PID $WINE_PID on port $GDB_PORT..."
            gdbserver --attach :$GDB_PORT $WINE_PID 2>&1 | tee -a "$LOG_FILE" &
            GDB_SERVER_PID=$!
            echo "GDB server attached: PID=$GDB_SERVER_PID"
            echo "Ready for remote debugging on port $GDB_PORT"
        else
            echo "❌ Failed to attach gdbserver"
        fi
        ;;
        
    "gdb")
        echo "🐛 Starting with GDB (interactive/local debugging)..."
        echo ""
        # Create GDB command script
        GDB_SCRIPT="/tmp/gdb_commands.txt"
        cat > "$GDB_SCRIPT" << 'EOF'
set wine-path /game/pd2
set solib-search-path /game/pd2:/game/pd2/ProjectD2
handle SIGSEGV nostop noprint pass
handle SIGTRAP nostop noprint pass
echo === GDB attached to Wine process ===\n
echo Available commands:\n
echo   c           - Continue execution\n
echo   bt          - Show backtrace\n
echo   wine-info   - Show Wine process info\n
echo   break-d2game - Set breakpoints in D2GAME.dll\n
echo\n
echo Type 'c' to continue or set breakpoints before continuing\n
run -ns -3dfx
EOF
        
        # Run Wine through GDB
        gdb -x "$GDB_SCRIPT" --args wine "$GAME_EXE" 2>&1 | tee "$LOG_FILE"
        ;;
        
    "gdb-remote")
        echo "🌐 Starting GDB in remote server mode (non-interactive)..."
        echo "Connect from host with: gdb -ex 'target remote localhost:$GDB_PORT'"
        echo ""
        
        # Start gdbserver with wine and the game
        gdbserver :$GDB_PORT wine "$GAME_EXE" -ns -3dfx 2>&1 | tee "$LOG_FILE" &
        GDB_SERVER_PID=$!
        echo "GDB server started: PID=$GDB_SERVER_PID on port $GDB_PORT"
        echo "Waiting for debugger connection..."
        
        # Keep script running
        wait $GDB_SERVER_PID
        ;;
        
    "attach")
        echo "📎 Waiting to attach GDB to running process..."
        echo "First, start the game normally, then this will attach GDB"
        echo ""
        
        if wait_for_wine_process; then
            WINE_PID=$(find_game_pid)
            echo "Attaching GDB to PID $WINE_PID..."
            
            # Create attach script
            GDB_ATTACH="/tmp/gdb_attach.txt"
            cat > "$GDB_ATTACH" << EOF
attach $WINE_PID
source /root/.gdbinit
echo === GDB attached to running Wine process PID=$WINE_PID ===\n
c
EOF
            
            gdb -x "$GDB_ATTACH" 2>&1 | tee "$LOG_FILE"
        else
            echo "❌ Could not find Wine process to attach"
        fi
        ;;
        
    *)
        echo "❌ Unknown DEBUG_MODE: $DEBUG_MODE"
        echo "Valid modes: winedbg, gdbserver, gdb, gdb-remote, attach"
        exit 1
        ;;
esac

echo ""
echo "=== Debug session ended ==="
echo "Log saved to: $LOG_FILE"
