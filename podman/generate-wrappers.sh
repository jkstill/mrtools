#!/usr/bin/env bash

for cmd in mr1011 mrcrop mrkey mrprof mrprofk mrskew mrwhen; do
  sudo tee /usr/local/bin/$cmd >/dev/null <<'EOF'
#!/usr/bin/env bash
# pass exported MRTOOLS_* variables (e.g. MRTOOLS_DEBUG, MRTOOLS_ARRAYSIZE) into the container
# MRTOOLS_RCPATH is excluded, as it must point to container paths (set below)
# if the current directory is home, then -v "$HOME/":"$HOME/":z is redundant, and podman will raise and error
# Docker does not have this issue, but we use podman for rootless containers, so we need to handle this case
# podmen devs will not fix this, as they consider it a user error
# https://github.com/podman-container-tools/podman/issues/4217

env_args=()
for v in $(compgen -e); do
  [[ $v == MRTOOLS_* && $v != MRTOOLS_RCPATH ]] && env_args+=(-e "$v")
done

# manually dedup the HOME and PWD mounts, as podman will error if the same mount is specified twice
if [[ "$PWD" == "$HOME" ]]; then
  env_args+=(-v "$HOME/":"$HOME/":z)
else
  env_args+=(-v "$HOME/":"$HOME/":z -v "$PWD":"$PWD":z)
fi

exec podman run --rm -i \
  "${env_args[@]}" \
  -v /usr/share/mrtools:/usr/share/mrtools:ro,z \
  -w "$PWD" \
  -v "$HOME/.mrtools":/home/mruser/.mrtools:z \
  -v "$HOME/.mrskew.rc":/home/mruser/.mrskew.rc:ro,z \
  -v "$HOME/.method-r":/home/mruser/.method-r:z \
  -e HOME=/home/mruser \
  -e USER="$USER" \
  -e MRTOOLS_RCPATH=/home/mruser/.mrtools/rc:/usr/share/mrtools/rc \
  localhost/mrtools-runner \
  /usr/share/mrtools/bin/mrskew "$@"
EOF
  sudo chmod 755 /usr/local/bin/$cmd
done

# GUI tools
#
for cmd in  mrworkbench; do
  sudo tee /usr/local/bin/$cmd >/dev/null <<'EOF'
#!/usr/bin/env bash
# if the current directory is home, then -v "$HOME/":"$HOME/":z is redundant, and podman will raise and error
# Docker does not have this issue, but we use podman for rootless containers, so we need to handle this case
# podmen devs will not fix this, as they consider it a user error
# https://github.com/podman-container-tools/podman/issues/4217

env_args=()

# manually dedup the HOME and PWD mounts, as podman will error if the same mount is specified twice
if [[ "$PWD" == "$HOME" ]]; then
  env_args+=(-v "$HOME/":"$HOME/":z)
else
  env_args+=(-v "$HOME/":"$HOME/":z -v "$PWD":"$PWD":z)
fi

exec nohup podman run --rm -it \\
  "${env_args[@]}" \
  -v /usr/share/mrtools:/usr/share/mrtools:ro,z \\
  -w "\$PWD" \\
  -v "\$HOME/.mrtools":/home/mruser/.mrtools:z \\
  -v "\$HOME/.mrskew.rc":/home/mruser/.mrskew.rc:ro,z \\
  -v "\$HOME/.method-r":/home/mruser/.method-r:z \\
  -e HOME=/home/mruser \\
  -e USER="\$USER" \\
  -e DISPLAY="\$DISPLAY" \\
  -e XAUTHORITY=/home/mruser/.Xauthority \\
  -v "\${XAUTHORITY:-\$HOME/.Xauthority}":/home/mruser/.Xauthority:ro,z \\
  --network host \\
  -e MRTOOLS_RCPATH=/home/mruser/.mrtools/rc:/usr/share/mrtools/rc \\
  localhost/mrtools-runner \\
  /usr/share/mrtools/bin/$cmd "\$@" \\
  2>/dev/null &
EOF
  sudo chmod 755 /usr/local/bin/$cmd
done

