# Francisco López Pizano

## OpenVPN

> Práctica de laboratorio de **Seguridad y Alta Disponibilidad (ASIR)** centrada en el despliegue, configuración, análisis de rutas y verificación de un cliente **OpenVPN** en **Ubuntu 22.04 / 24.04** con perfiles de **VPNBook** (`ca149` y `fr200`), así como el despliegue de un servidor **OpenVPN en Debian 13 (AWS EC2)** con **Easy-RSA** y **Let's Encrypt** (`U2-T3`).

### Prerrequisitos

Antes de ejecutar los scripts de despliegue, el entorno debe cumplir:

- **Sistema operativo:** Ubuntu 22.04 / 24.04 (cliente) y Debian 13 "Trixie" en **AWS EC2** (servidor) con acceso `root` / `sudo`.
- **DNS dinámico (AWS):** dominio `kikomola.ddns.net` apuntando a la IP pública de la instancia EC2 (interfaz `ens5`).
- **Red / Puertos:**
  - `22/TCP` (SSH) restringido a administración (`My IP`).
  - `80/TCP` y `443/TCP` (OpenVPN TCP en VPNBook / validación ACME Let's Encrypt en AWS).
  - `1194/UDP` (Servidor OpenVPN en AWS EC2) y `53/UDP`, `25000/UDP` (VPNBook).
- **Paquetes requeridos:** `openvpn`, `easy-rsa`, `certbot`, `nftables`, `curl`, `dnsutils`, `iproute2`, `tcpdump`.
- **Credenciales activas:** usuario `vpnbook` y contraseña vigente publicada en [vpnbook.com](https://www.vpnbook.com/es/howto/setup-openvpn-on-ubuntu).

### Esquema de infraestructura y servicios

**Leyenda:** 🟣 Importante · 🔵 Aislamiento cliente/local · 🟢 Túnel cifrado · 🟠 Servidor AWS EC2

```text
Infraestructura OpenVPN
├── 🟣 Escenario 1: Cliente Ubuntu (VPNBook)
│   └── Cliente Ubuntu (eno1: 172.26.10.209/16)
│       ├── 🔵 Red local / Sin túnel                     -> IP pública original (80.31.44.195)
│       └── 🟢 Túnel OpenVPN (tun3: 10.102.64.6)         -> Tráfico cifrado TCP 80/443 o UDP 53/25000
│           └── Servidor VPNBook (ca149 / fr200)         -> IP pública enmascarada (5.196.64.200)
│
└── 🟣 Escenario 2: Servidor OpenVPN en AWS EC2 (kikomola.ddns.net)
    └── 🟠 Instancia Debian 13 (ens5 + Security Group: 22/TCP, 80/TCP, 1194/UDP)
        ├── Let's Encrypt (server-le.crt/key)            -> Autenticación pública del servidor
        ├── Easy-RSA PKI (ca.crt + clientes + crl.pem)   -> Autenticación mutua mTLS + <tls-auth>
        └── 🟢 Túnel OpenVPN (tun0: 10.8.0.0/24)         -> nftables (forward + NAT masquerade en ens5)
```

### Índice de contenido

1. [Introducción y definición del proyecto](puntos/01_introduccion.md)
2. [Arquitectura, topología y requisitos](puntos/02_arquitectura_requisitos.md)
3. [Instalación y configuración](puntos/03_instalacion_configuracion.md)
4. [Seguridad, pruebas y verificación](puntos/04_seguridad_verificacion.md)
5. [Despliegue de servidor OpenVPN en AWS](puntos/05_servidor_aws_easyrsa.md)

### Uso rápido

```bash
# 1. Clonar el repositorio
git clone https://github.com/Kiko-flp/VPN.git
cd VPN

# 2. Preparar variables de entorno (opcional, para automatización)
cp .env.example .env

# 3. Instalar dependencias y preparar configuración en /etc/openvpn/client/
sudo ./scripts/setup.sh

# 4. Verificar interfaz TUN, rutas, DNS e IP pública
./scripts/verificar.sh
```

### Capturas de funcionamiento y verificación

1. **IP pública antes de conectar la VPN (`curl ifconfig.me`):** `80.31.44.195`

   ![IP pública antes de conectar](img/captura-1.png)

2. **Interfaces de red antes de conectar (`ip a`):** interfaz física `eno1` (`172.26.10.209/16`) sin interfaz `tun`.

   ![Interfaces de red antes de conectar](img/captura-2.png)

3. **Interfaz virtual `tun3` activa tras establecer el túnel (`ip a`):** `10.102.64.6 peer 10.102.64.5/32`.

   ![Interfaz tun3 activa](img/captura-3.png)

4. **Conexión OpenVPN (`vpnbook-fr200-tcp80.ovpn`) y cambio de IP pública a `5.196.64.200`:**

   ![Conexión OpenVPN y verificación de IP pública](img/captura-4.png)

### Referencias

- Guía oficial de VPNBook para Ubuntu: <https://www.vpnbook.com/es/howto/setup-openvpn-on-ubuntu>
- Documentación del laboratorio: *Configuración y Análisis de OpenVPN en Ubuntu 22.04* (ASIR - Seguridad y Alta Disponibilidad).

### Licencia

Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0 (GPL-3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
