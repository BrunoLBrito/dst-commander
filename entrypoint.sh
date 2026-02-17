#!/bin/bash
set -e

echo "--- [1/4] Preparando Named Pipes ---"
mkdir -p /pipes
rm -f /pipes/master.pipe /pipes/caves.pipe
mkfifo /pipes/master.pipe /pipes/caves.pipe
chmod 666 /pipes/master.pipe /pipes/caves.pipe

echo "--- [2/4] Atualizando Jogo via SteamCMD (Protegendo Mods) ---"
# Criar script temporário
cat << EOF > /tmp/dst_update.txt
@sSteamCmdForcePlatformType linux
@ShutdownOnFailedCommand 1
force_install_dir /opt/dst_server
login anonymous
app_update 343050 validate
quit
EOF

# Roda o update ANTES de linkar a pasta de mods do volume.
# Assim o SteamCMD não enxerga seus arquivos personalizados e não os apaga.
su dst -c "export HOME=/data; /opt/steamcmd/steamcmd.sh +runscript /tmp/dst_update.txt"
rm /tmp/dst_update.txt

echo "--- [3/4] Vinculando Pasta de Mods e Configurações ---"
CLUSTER_MODS="/data/DoNotStarveTogether/Cluster_1/mods"
INSTALL_MODS="/opt/dst_server/mods"
UGC_DIR="/data/DoNotStarveTogether/Cluster_1/ugc"

# Criar pastas no volume se não existirem
mkdir -p "$CLUSTER_MODS"
mkdir -p "$UGC_DIR"

# Garantir que o arquivo de setup existe (só cria se não existir)
if [ ! -f "$CLUSTER_MODS/dedicated_server_mods_setup.lua" ]; then
    echo "-- Criando novo arquivo de setup de mods..."
    touch "$CLUSTER_MODS/dedicated_server_mods_setup.lua"
fi

# AGORA SIM fazemos o link. Como o SteamCMD já fechou, seus arquivos estão seguros.
rm -rf "$INSTALL_MODS"
ln -s "$CLUSTER_MODS" "$INSTALL_MODS"

echo "--- [4/4] Ajustando Permissões Finais ---"
chmod -R 777 "$UGC_DIR"
chown -R dst:dst /opt/dst_server /data /opt/steamcmd /pipes

echo "--- Inicialização concluída. Servidor iniciando... ---"
exec "$@"