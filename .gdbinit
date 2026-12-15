# GDB initialization file for debugging Diablo 2 under Wine
# Place this file in /root/.gdbinit in the Docker container

# Wine-specific settings
set follow-fork-mode child
set detach-on-fork off

# Handle Wine's internal signals gracefully
handle SIGSEGV nostop noprint pass
handle SIGILL nostop noprint pass
handle SIGTRAP nostop noprint pass
handle SIGBUS nostop noprint pass

# But stop on actual crashes we care about
# You can toggle these for actual debugging:
# handle SIGSEGV stop print nopass

# Disable pagination for automated debugging
set pagination off
set print pretty on
set print array on
set print array-indexes on

# Set symbol search paths for Wine DLLs
set solib-search-path /game/pd2:/game/pd2/ProjectD2:/root/.wine/drive_c/windows/system32

# Auto-load safe path for Wine libraries
add-auto-load-safe-path /usr/lib/wine
add-auto-load-safe-path /usr/lib/i386-linux-gnu/wine

# Show more context in backtraces
set backtrace limit 100

# Logging configuration
set logging enabled on
set logging file /memory_dumps/gdb_session.log
set logging overwrite off
set logging redirect off

# Wine process tracking
define wine-info
    info threads
    info sharedlibrary
    info proc mappings
end

# Quick breakpoint helpers for Diablo 2
define break-game-start
    break Game.exe:WinMain
    break Game.exe:main
end

define break-d2game
    break D2GAME.dll:*
end

define show-wine-dlls
    info sharedlibrary d2
end

# Memory inspection helpers
define dump-player-struct
    if $argc == 1
        x/256xb $arg0
    else
        printf "Usage: dump-player-struct <address>\n"
    end
end

# Show current instruction pointer and surrounding code
define context
    x/10i $pc-20
    printf "=> "
    x/1i $pc
    x/10i $pc+1
end

# Custom command to attach to running Wine process
define attach-wine-game
    shell pgrep -f Game.exe > /tmp/game_pid.txt
    source /tmp/game_pid.txt
    # Note: You'll need to run 'attach <PID>' manually after seeing the PID
end

echo .gdbinit loaded for Wine/Diablo 2 debugging\n
echo Available custom commands:\n
echo   wine-info          - Show Wine process information\n
echo   break-game-start   - Set breakpoints at game entry points\n
echo   break-d2game       - Break on D2GAME.dll functions\n
echo   show-wine-dlls     - List Diablo 2 DLLs\n
echo   dump-player-struct - Dump memory at player struct address\n
echo   context            - Show code context around current instruction\n
echo\n
