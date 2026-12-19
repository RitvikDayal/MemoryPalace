#!/bin/bash
# Installs only the terminal part of MemoryPalace (macOS or Linux). Same as: ../install.sh --only shell
exec bash "$(cd "$(dirname "$0")" && pwd)/../install.sh" --only shell "$@"
