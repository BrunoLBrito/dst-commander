#!/bin/bash
set -e

# Comando robusto para evitar o erro de configuração
/opt/steamcmd/steamcmd.sh \
    +@sSteamCmdForcePlatformType linux \
    +login anonymous \
    +force_install_dir /opt/dst \
    +app_update 343050 \
    +quit

# VERIFICAÇÃO: Se o executável não existir, força erro no build
if [ ! -f "/opt/dst/bin64/dontstarve_dedicated_server_nullrenderer" ]; then
    echo "ERRO CRÍTICO: O servidor DST não foi baixado corretamente pelo SteamCMD!"
    exit 1
fi