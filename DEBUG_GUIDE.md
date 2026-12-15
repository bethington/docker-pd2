# Debugging Diablo 2 with GDB in Docker

This Docker container now supports debugging Project Diablo 2 using GDB with Wine.

## Debug Modes

Set the `DEBUG_MODE` environment variable to enable debugging:

### 1. **gdbserver** (Recommended for Remote Debugging)
```bash
DEBUG_MODE=gdbserver docker-compose up
```
- Starts the game and attaches gdbserver for remote debugging
- Connect from host: `gdb -ex 'target remote localhost:4444'`
- Non-interactive, allows full GDB control from host machine

### 2. **gdb-remote** (Full Remote Control)
```bash
DEBUG_MODE=gdb-remote docker-compose up
```
- Runs gdbserver with Wine from the start
- Most suitable for debugging game startup issues
- Connect from host: `gdb -ex 'target remote localhost:4444'`

### 3. **gdb** (Interactive Local Debugging)
```bash
DEBUG_MODE=gdb docker-compose up
```
- Runs GDB interactively inside the container
- Useful for direct container debugging
- Access via: `docker exec -it diablo2_container bash`

### 4. **winedbg** (Wine's Built-in Debugger)
```bash
DEBUG_MODE=winedbg docker-compose up
```
- Uses Wine's native debugging tools
- Best for Wine-specific issues

### 5. **attach** (Attach to Running Process)
```bash
DEBUG_MODE=attach docker-compose up
```
- Starts game normally, then attaches GDB
- Useful when game must initialize before debugging

### 6. **none** (Default - No Debugging)
```bash
DEBUG_MODE=none docker-compose up
# or simply
docker-compose up
```
- Normal game execution without debugger

## Connecting from Host Machine

### Using GDB Client
```bash
# Install GDB on your host (Windows with MinGW or WSL)
gdb

# Inside GDB, connect to the container
(gdb) target remote localhost:4444
(gdb) continue
```

### Setting Breakpoints
```bash
# Connect to remote GDB
gdb -ex 'target remote localhost:4444'

# Set breakpoints
(gdb) break Game.exe:WinMain
(gdb) break D2GAME.dll:SomeFunction
(gdb) info breakpoints
(gdb) continue
```

### Custom GDB Commands
The container includes a `.gdbinit` file with helpful commands:

- `wine-info` - Show Wine process information
- `break-game-start` - Set breakpoints at game entry points
- `break-d2game` - Break on D2GAME.dll functions
- `show-wine-dlls` - List loaded Diablo 2 DLLs
- `dump-player-struct <addr>` - Dump memory at player structure
- `context` - Show code context around current instruction

## Debugging Workflow

### Example 1: Debug Game Startup
```bash
# Start with gdb-remote mode
DEBUG_MODE=gdb-remote docker-compose up -d

# Connect from host
gdb
(gdb) target remote localhost:4444
(gdb) break WinMain
(gdb) continue

# When breakpoint hits
(gdb) bt
(gdb) info registers
(gdb) step
```

### Example 2: Debug Crash
```bash
# Start with gdbserver mode
DEBUG_MODE=gdbserver docker-compose up -d

# Wait for crash, then check logs
docker logs diablo2_diablo2_1

# If crashed, check debug log
docker exec diablo2_diablo2_1 cat /memory_dumps/debug_session*.log
```

### Example 3: Inspect Running Game
```bash
# Start game normally
docker-compose up -d

# Attach debugger to running process
docker exec -it diablo2_diablo2_1 /bin/bash
cd /game/pd2/ProjectD2
/usr/local/bin/debug_diablo2.sh  # Will auto-attach
```

## Memory Debugging

### Reading Player Data
```bash
(gdb) target remote localhost:4444

# Find D2GAME.dll base address
(gdb) info sharedlibrary d2game

# Calculate player data pointer
(gdb) x/x 0x<D2GAME_BASE>+0x1107B8

# Read player HP (offset +0x490 from player base)
(gdb) x/h 0x<PLAYER_BASE>+0x490
```

## Logs and Output

Debug sessions are logged to:
- `/memory_dumps/gdb_session.log` - Main GDB log
- `/memory_dumps/debug_session_<timestamp>.log` - Individual session logs

Access logs:
```bash
docker exec diablo2_diablo2_1 cat /memory_dumps/gdb_session.log
```

## Troubleshooting

### GDB Can't Attach
- Ensure `privileged: true` in docker-compose.yml
- Check `SYS_PTRACE` capability is enabled
- Verify Wine process is running: `docker exec diablo2_diablo2_1 pgrep -f Game.exe`

### Symbols Not Loading
- Wine DLLs may not have debug symbols
- Use `info sharedlibrary` to check loaded libraries
- Memory addresses work even without full symbols

### Connection Refused on Port 4444
- Check port mapping: `docker ps`
- Verify GDB server started: `docker logs diablo2_diablo2_1`
- Ensure no firewall blocking port 4444

## Compatibility Note

The memory monitoring service (`diablo2_monitor.py`) may conflict with GDB when both try to access process memory. If you experience issues:

1. Disable memory monitoring during debugging sessions
2. Or use `attach` mode to debug after game is running
3. GDB takes priority when attached

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DEBUG_MODE` | `none` | Debug mode (none/gdb/gdbserver/gdb-remote/winedbg/attach) |
| `GDB_PORT` | `4444` | Port for GDB remote debugging |
