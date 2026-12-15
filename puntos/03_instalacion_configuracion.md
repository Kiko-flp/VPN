# 3. Instalación y configuración

## Despliegue manual paso a paso

Siguiendo la guía oficial de VPNBook para Ubuntu y el guion de laboratorio:

1. **Actualizar repositorios e instalar OpenVPN y utilidades:**

   ```bash
   sudo apt update
   sudo apt install -y openvpn curl dnsutils iproute2 tcpdump
   openvpn --version
   ```

2. **Obtener los perfiles `.ovpn` de VPNBook:**

   Descargar y descomprimir el paquete de perfiles desde la web oficial de VPNBook (en este repositorio ya se incluyen en [`config/perfiles-vpnbook/`](../config/perfiles-vpnbook/)).

3. **Conexión manual en modo interactivo:**

   ```bash
   cd config/perfiles-vpnbook
   sudo openvpn --config vpnbook-fr200-tcp80.ovpn
   ```

   Cuando se soliciten las credenciales:
   - `Enter Auth Username:` `vpnbook`
   - `Enter Auth Password:` `<contraseña_actual_de_vpnbook>`

   > **Nota:** No presionar `Ctrl+C` en esta terminal mientras se realizan las pruebas; abrir una segunda terminal para verificar conectividad y rutas.

### Análisis del log de conexión observado

Durante la ejecución real de `vpnbook-fr200-tcp80.ovpn` se observan los siguientes hitos:

- **Negociación TLS y certificados:**
  `VERIFY OK: depth=1, CN=vpnbook.com` y `VERIFY OK: depth=0, CN=server.vpnbook.com`.
- **Canal de control:**
  `Control Channel: TLSv1.3, cipher TLSv1.3 TLS_AES_256_GCM_SHA384`.
- **Opciones recibidas del servidor (`PUSH_REPLY`):**
  `redirect-gateway def1`, `dhcp-option DNS 1.1.1.1`, `dhcp-option DNS 8.8.8.8`, `ifconfig 10.102.64.6 10.102.64.5`.
- **Creación de interfaz y rutas:**
  `ovpn-dco device [tun3] opened`, `net_addr_ptp_v4_add: 10.102.64.6 peer 10.102.64.5 dev tun3`, `setting DNS using resolvectl` y `net_route_v4_add: 5.196.64.200/32 via 172.26.0.1 dev [NULL]`.
- **Canal de datos:**
  `Data Channel: cipher 'AES-256-GCM', peer-id: 4`.

## Configuración como servicio `systemd` (opcional)

Para ejecutar OpenVPN en segundo plano o al arranque del sistema:

1. Copiar un perfil endurecido a `/etc/openvpn/client/vpnbook.conf` (tomando como referencia [`config/vpnbook-client-hardened.ovpn.example`](../config/vpnbook-client-hardened.ovpn.example)).
2. Crear `/etc/openvpn/client/auth-vpnbook.txt` a partir de [`config/auth-vpnbook.txt.example`](../config/auth-vpnbook.txt.example) con permisos estrictos `chmod 600`.
3. Iniciar y habilitar el servicio:

   ```bash
   sudo systemctl start openvpn-client@vpnbook
   sudo systemctl enable openvpn-client@vpnbook
   ```

## Automatización (`scripts/setup.sh`)

El script [`scripts/setup.sh`](../scripts/setup.sh) automatiza el despliegue del cliente OpenVPN de forma reproducible:

1. **Control de ejecución y ayuda:** usa `set -euo pipefail`, admite `-h`/`--help` y exige privilegios `root` (`EUID -eq 0`).
2. **Carga de configuración (`.env`):** si existe `.env` en la raíz del repositorio, lee `OVPN_PROFILE` (por defecto `vpnbook-fr200-tcp80.ovpn`), `VPN_USER` (`vpnbook`) y `VPN_PASS`.
3. **Instalación de dependencias:** actualiza índices `apt-get` e instala `openvpn`, `curl`, `dnsutils`, `iproute2` y `tcpdump`.
4. **Despliegue del perfil y endurecimiento:** copia el perfil seleccionado desde `config/perfiles-vpnbook/` a `/etc/openvpn/client/vpnbook.conf` con permisos `600` y añade `auth-nocache` para evitar caché de credenciales en RAM.
5. **Gestión de credenciales:** si `VPN_PASS` está definida (distinta del valor de ejemplo), genera `/etc/openvpn/client/auth-vpnbook.txt` con permisos `600` y actualiza `auth-user-pass` para permitir arranque desatendido o mediante `systemd`; en caso contrario, mantiene la solicitud interactiva al conectar.
