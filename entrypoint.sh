#!/bin/bash
set -e

echo "--- [1/5] Preparando Named Pipes ---"
mkdir -p /pipes
rm -f /pipes/master.pipe /pipes/caves.pipe
mkfifo /pipes/master.pipe /pipes/caves.pipe
chmod 666 /pipes/master.pipe /pipes/caves.pipe

echo "--- [2/5] Corrigindo pastas de configuração de Mods ---"
# O DST exige que essas pastas existam para salvar as opções que você altera no painel
mkdir -p /data/DoNotStarveTogether/Cluster_1/Master/mod_config_data
mkdir -p /data/DoNotStarveTogether/Cluster_1/Caves/mod_config_data
# Permissão total para evitar o erro "Could not load mod_config_data"
chmod -R 777 /data/DoNotStarveTogether/Cluster_1/Master/mod_config_data
chmod -R 777 /data/DoNotStarveTogether/Cluster_1/Caves/mod_config_data

echo "--- [3/5] Atualizando Jogo via SteamCMD (Protegendo Mods) ---"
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
su dst -c "export HOME=/data; /opt/steamcmd/steamcmd.sh +runscript /tmp/dst_update.txt"
rm /tmp/dst_update.txt

echo "--- [4/5] Vinculando Pasta de Mods e Configurações ---"
CLUSTER_MODS="/data/DoNotStarveTogether/Cluster_1/mods"
INSTALL_MODS="/opt/dst_server/mods"
UGC_DIR="/data/DoNotStarveTogether/Cluster_1/ugc"

mkdir -p "$CLUSTER_MODS"
mkdir -p "$UGC_DIR"

if [ ! -f "$CLUSTER_MODS/dedicated_server_mods_setup.lua" ]; then
    echo "-- Criando novo arquivo de setup de mods..."
    touch "$CLUSTER_MODS/dedicated_server_mods_setup.lua"
fi

# Fazemos o link simbólico para os mods persistirem
rm -rf "$INSTALL_MODS"
ln -s "$CLUSTER_MODS" "$INSTALL_MODS"

echo "--- [5/5] Ajustando Permissões Finais ---"
chmod -R 777 "$UGC_DIR"
# Garante que o usuário dst seja dono de tudo no volume e na instalação
chown -R dst:dst /opt/dst_server /data /opt/steamcmd /pipes

echo "--- Inicialização concluída. Servidor iniciando... ---"
exec "$@"