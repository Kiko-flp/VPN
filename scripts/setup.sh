#!/usr/bin/env bash
set -euo pipefail

# Script principal de despliegue y preparación del cliente OpenVPN (VPNBook)
# Uso: sudo ./scripts/setup.sh [--help]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

mostrar_ayuda() {
  cat <<'EOF'
Uso: setup.sh [opciones]

Instala OpenVPN y herramientas de red, y prepara el perfil en /etc/openvpn/client/.

Opciones:
  -h, --help    Muestra esta ayuda y sale
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  mostrar_ayuda
  exit 0
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Este script debe ejecutarse como root (usa sudo)." >&2
  exit 1
fi

if [[ -f "${REPO_DIR}/.env" ]]; then
  # shellcheck disable=SC1091
  source "${REPO_DIR}/.env"
fi

OVPN_PROFILE="${OVPN_PROFILE:-vpnbook-fr200-tcp80.ovpn}"
VPN_USER="${VPN_USER:-vpnbook}"
VPN_PASS="${VPN_PASS:-}"
PROFILE_SRC="${REPO_DIR}/config/perfiles-vpnbook/${OVPN_PROFILE}"
DEST_DIR="/etc/openvpn/client"
DEST_CONF="${DEST_DIR}/vpnbook.conf"
AUTH_FILE="${DEST_DIR}/auth-vpnbook.txt"

if [[ ! -f "${PROFILE_SRC}" ]]; then
  echo "ERROR: No se encontró el perfil ${PROFILE_SRC}" >&2
  exit 1
fi

echo "[*] Actualizando repositorios e instalando paquetes necesarios..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y openvpn curl dnsutils iproute2 tcpdump

echo "[*] Preparando directorio ${DEST_DIR}..."
mkdir -p "${DEST_DIR}"
cp "${PROFILE_SRC}" "${DEST_CONF}"
chmod 600 "${DEST_CONF}"

if ! grep -q '^auth-nocache' "${DEST_CONF}"; then
  sed -i '/^auth-user-pass/a auth-nocache' "${DEST_CONF}"
fi

if [[ -n "${VPN_PASS}" && "${VPN_PASS}" != "cambia_esta_contrasena_por_la_actual" ]]; then
  printf '%s\n%s\n' "${VPN_USER}" "${VPN_PASS}" > "${AUTH_FILE}"
  chmod 600 "${AUTH_FILE}"
  sed -i "s|^auth-user-pass.*|auth-user-pass ${AUTH_FILE}|" "${DEST_CONF}"
  echo "[+] Credenciales guardadas en ${AUTH_FILE} (permisos 600)."
else
  echo "[!] VPN_PASS no configurada en .env; se solicitarán credenciales de forma interactiva."
fi

echo "[+] Despliegue completado."
echo "    Para conectar en modo interactivo: sudo openvpn --config ${DEST_CONF}"
echo "    Para usar systemd (si configuraste credenciales): sudo systemctl start openvpn-client@vpnbook"
