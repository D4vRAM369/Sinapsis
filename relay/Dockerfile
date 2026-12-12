# Relay de salas online (D-034/D-036): Godot headless con solo project.godot y relay.gd.
# Render lo construye desde render.yaml; el contexto es la raíz del repo.
FROM debian:bookworm-slim
ARG GODOT=4.7.2-stable
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 \
 && curl -fsSL -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/${GODOT}/Godot_v${GODOT}_linux.x86_64.zip \
 && unzip /tmp/godot.zip -d /opt && mv /opt/Godot_v${GODOT}_linux.x86_64 /usr/local/bin/godot \
 && rm /tmp/godot.zip && apt-get purge -y curl unzip && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
WORKDIR /srv/game
COPY game/project.godot game/relay.gd ./
RUN useradd -m relay && chown -R relay /srv/game
USER relay
# Render da el puerto en PORT y termina TLS delante: el juego conecta por wss://<servicio>.onrender.com
CMD ["godot", "--headless", "--path", ".", "--script", "relay.gd"]
