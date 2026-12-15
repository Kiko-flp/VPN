# 2. Arquitectura, topología y requisitos

## Topología de red y nodos observados

En las pruebas realizadas sobre el equipo cliente (`PC209`), el túnel OpenVPN crea una interfaz virtual punto a punto (`tun3`) sobre la interfaz física `eno1`, redirigiendo todo el tráfico IPv4 hacia el servidor remoto de VPNBook:

| Equipo / Nodo | Rol | Interfaz / IP | Puerto / Protocolo |
| :--- | :--- | :--- | :--- |
| `PC209` (red local) | Cliente Ubuntu (antes de VPN) | `eno1`: `172.26.10.209/16` (IP pública: `80.31.44.195`) | Salida a Internet vía `172.26.0.1` |
| `PC209` (túnel VPN) | Extremo cliente del túnel | `tun3`: `10.102.64.6` (peer `10.102.64.5/32`) | Túnel cifrado `AES-256-GCM` |
| `vpnbook-fr200` | Servidor VPNBook Francia (usado en captura) | `5.196.64.200` | `80/TCP` |
| `vpnbook-ca149` | Servidor VPNBook Canadá (alternativos en `config/`) | `144.217.253.149` | `80/TCP`, `443/TCP`, `53/UDP`, `25000/UDP` |

## Requisitos de software y red

- **Sistema operativo:** Ubuntu 22.04 / 24.04 (o Debian 12/13) con privilegios `sudo` / `root`.
- **Paquetes necesarios:**
  - `openvpn` (cliente probado: OpenVPN `2.7.0` con soporte DCO y OpenSSL `3.5.5`).
  - `iproute2` (`ip a`, `ip route`) para inspección de interfaces y rutas.
  - `curl` para comprobación de IP pública (`ifconfig.me` / `ipinfo.io`).
  - `dnsutils` (`dig`) y `systemd-resolved` (`resolvectl`) para validar DNS.
  - `tcpdump` para captura y análisis de tráfico cifrado en `tun3`.
- **Credenciales VPNBook:** usuario `vpnbook` y contraseña vigente publicada en [vpnbook.com](https://www.vpnbook.com/es/howto/setup-openvpn-on-ubuntu) (rota periódicamente).

## Anatomía de los archivos `.ovpn` utilizados

Los perfiles almacenados en [`config/perfiles-vpnbook/`](../config/perfiles-vpnbook/) incluyen las siguientes directivas clave:

| Directiva | Función |
| :--- | :--- |
| `client` | Configura OpenVPN en modo cliente. |
| `dev tun3` | Crea la interfaz virtual de capa 3 (enrutamiento IP). Alternativa: `tap` (capa 2). |
| `proto tcp` / `proto udp` | Protocolo de transporte. Se prioriza `tcp` en puerto `80` o `443` para atravesar firewalls restrictivos. |
| `remote <IP> <puerto>` | Dirección del servidor VPNBook y puerto destino (`5.196.64.200 80` o `144.217.253.149 80`). |
| `resolv-retry infinite` | Reintenta indefinidamente la resolución DNS si falla temporalmente. |
| `nobind` | No fija un puerto local específico en el cliente. |
| `persist-key` / `persist-tun` | Mantiene claves e interfaz TUN activas ante reinicios de sesión. |
| `auth-user-pass` | Solicita usuario y contraseña (o apunta a un fichero externo con permisos `600`). |
| `cipher AES-256-GCM` / `data-ciphers` | Cifrado autenticado en el canal de datos (recomendado frente a `AES-256-CBC` deprecado). |
| `auth SHA256` | Algoritmo HMAC para integridad de paquetes. |
| `redirect-gateway` | Añade las rutas necesarias para enviar todo el tráfico por el túnel VPN. |
| `<ca>`, `<cert>`, `<key>` | Certificados de la CA, certificado de cliente y clave privada embebidos en formato PEM. |
