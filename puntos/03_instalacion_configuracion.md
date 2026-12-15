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

## Automatización

Consulta el script [`scripts/setup.sh`](../scripts/setup.sh) para instalar los paquetes requeridos, preparar `/etc/openvpn/client/` con los permisos adecuados y copiar el perfil seleccionado de forma reproducible.
