#!/usr/bin/env bash
set -euo pipefail

# Script de verificación del cliente OpenVPN, interfaz TUN, rutas, DNS e IP pública
# Uso: ./scripts/verificar.sh [--help]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

mostrar_ayuda() {
  cat <<'EOF'
Uso: verificar.sh [opciones]

Comprueba la instalación de OpenVPN, interfaz TUN, tabla de rutas, DNS e IP pública.

Opciones:
  -h, --help    Muestra esta ayuda y sale
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  mostrar_ayuda
  exit 0
fi

if [[ -f "${REPO_DIR}/.env" ]]; then
  # shellcheck disable=SC1091
  source "${REPO_DIR}/.env"
fi

VPN_TUN_IFACE="${VPN_TUN_IFACE:-tun3}"

echo "[*] 1. Comprobando binario OpenVPN..."
if command -v openvpn >/dev/null 2>&1; then
  openvpn --version | head -n 1
else
  echo "[FAIL] OpenVPN no está instalado."
  exit 1
fi

echo "[*] 2. Comprobando procesos o servicio OpenVPN..."
if pgrep -x openvpn >/dev/null 2>&1; then
  echo "[OK] Proceso openvpn activo."
else
  echo "[WARN] No hay ningún proceso openvpn en ejecución."
fi

echo "[*] 3. Comprobando interfaz virtual (${VPN_TUN_IFACE})..."
if ip link show "${VPN_TUN_IFACE}" >/dev/null 2>&1; then
  ip -brief addr show dev "${VPN_TUN_IFACE}"
else
  echo "[WARN] La interfaz ${VPN_TUN_IFACE} no existe actualmente (túnel no conectado)."
fi

echo "[*] 4. Comprobando rutas VPN (0.0.0.0/1 y 128.0.0.0/1)..."
if ip route | grep -qE '^(0\.0\.0\.0/1|128\.0\.0\.0/1)'; then
  ip route | grep -E '^(0\.0\.0\.0/1|128\.0\.0\.0/1|default)'
else
  echo "[WARN] No se detectan rutas /1 de OpenVPN en la tabla de rutas."
fi

echo "[*] 5. Comprobando IP pública actual..."
if command -v curl >/dev/null 2>&1; then
  PUBLIC_IP="$(curl -s --max-time 5 ifconfig.me || true)"
  echo "    IP pública: ${PUBLIC_IP:-no disponible}"
fi

echo "[*] 6. Comprobando conectividad y resolución DNS..."
if ping -c 2 -W 3 8.8.8.8 >/dev/null 2>&1; then
  echo "[OK] Ping a 8.8.8.8 correcto."
else
  echo "[WARN] Sin respuesta de ping a 8.8.8.8."
fi

if command -v dig >/dev/null 2>&1; then
  DIG_RES="$(dig +short +time=3 +tries=1 @8.8.8.8 google.com | head -n 1 || true)"
  echo "    Resolución DNS (@8.8.8.8 google.com): ${DIG_RES:-sin respuesta}"
fi

echo "[+] Verificación completada."
