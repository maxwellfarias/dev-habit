#!/usr/bin/env bash

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Execute este script com sudo: sudo bash scripts/setup-ubuntu-dev.sh"
  exit 1
fi

USERNAME="${SUDO_USER:-${USER:-}}"

if [[ -z "${USERNAME}" ]]; then
  echo "Nao foi possivel identificar o usuario para adicionar ao grupo docker."
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y ca-certificates curl gnupg apt-transport-https

curl -fsSL https://packages.microsoft.com/config/ubuntu/24.04/packages-microsoft-prod.deb -o /tmp/packages-microsoft-prod.deb
dpkg -i /tmp/packages-microsoft-prod.deb

curl -fsSL https://dbeaver.io/debs/dbeaver.gpg.key | gpg --dearmor -o /usr/share/keyrings/dbeaver.gpg
cat >/etc/apt/sources.list.d/dbeaver.list <<'EOF'
deb [signed-by=/usr/share/keyrings/dbeaver.gpg] https://dbeaver.io/debs/dbeaver-ce /
EOF

apt-get update
apt-get install -y postgresql postgresql-client docker.io docker-compose-v2 dotnet-sdk-9.0 dbeaver-ce

systemctl enable --now docker
systemctl enable --now postgresql

if ! id -nG "${USERNAME}" | grep -qw docker; then
  usermod -aG docker "${USERNAME}"
fi

cat <<EOF
Instalacao concluida.

Proximos passos:
1. Encerre e abra a sessao novamente para aplicar o grupo docker ao usuario ${USERNAME}.
2. No repositorio, suba os servicos com: docker compose up -d
3. Rode a API com: dotnet run --project src/DevHabit.Api
4. Abra o DBeaver pelo menu de aplicativos, se quiser gerenciar o banco graficamente.
EOF
