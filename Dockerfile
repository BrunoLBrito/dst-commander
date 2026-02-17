FROM debian:bullseye-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV DST_USER=dst
ENV DST_GROUP=dst
ENV DST_USER_DATA_PATH=/data

# 1. Dependências
RUN dpkg --add-architecture i386 && \
  apt-get update && apt-get install -y --no-install-recommends \
  ca-certificates locales wget tar supervisor \
  lib32stdc++6 lib32gcc-s1 libcurl4-gnutls-dev:i386 libstdc++6:i386 \
  && rm -rf /var/lib/apt/lists/*

RUN echo "en_US.UTF-8 UTF-8" > /etc/locale.gen && locale-gen
ENV LANG=en_US.UTF-8

# 2. SteamCMD
RUN mkdir -p /opt/steamcmd && \
  wget https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz -O /tmp/steamcmd.tar.gz && \
  tar -xzf /tmp/steamcmd.tar.gz -C /opt/steamcmd && \
  rm /tmp/steamcmd.tar.gz

# 3. Usuário e Pastas (Damos permissão antecipada)
RUN groupadd ${DST_GROUP} && \
  useradd -g ${DST_GROUP} -d ${DST_USER_DATA_PATH} ${DST_USER} && \
  mkdir -p /opt/dst_server ${DST_USER_DATA_PATH} && \
  chown -R ${DST_USER}:${DST_GROUP} /opt/dst_server ${DST_USER_DATA_PATH} /opt/steamcmd

# 4. Wrapper do Jogo (Garante que o CD funcione para o Lua)
RUN printf '#!/bin/bash\ncd /opt/dst_server/bin\nexec ./dontstarve_dedicated_server_nullrenderer "$@"' > /usr/local/bin/dst_bin && \
  chmod +x /usr/local/bin/dst_bin

# 5. Scripts de Inicialização
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY supervisor.conf /etc/supervisor/supervisord.conf
RUN chmod +x /usr/local/bin/entrypoint.sh

# Definimos que o container vai trabalhar no diretório de dados
WORKDIR /data

ENTRYPOINT [ "/usr/local/bin/entrypoint.sh" ]
CMD ["supervisord", "-c", "/etc/supervisor/supervisord.conf"]