#!/bin/sh
# Копирует world_kit, lab_kit и названный скрипт в ReplicatedStorage, чтобы Rojo донёс их до Studio. clean: убрать копии.
D=ReplicatedStorage/Zone/Shared
if [ "$1" = clean ]; then rm -f $D/Tmp_*.luau; exit; fi
for f in world_kit lab_kit "$@"; do cp scripts/studio/$f.luau $D/Tmp_$f.luau; done
sleep 5
