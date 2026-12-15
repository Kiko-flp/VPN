# Francisco López Pizano

## OpenVPN

> Práctica de laboratorio de **Seguridad y Alta Disponibilidad (ASIR)** centrada en el despliegue, configuración, análisis de rutas y verificación de un cliente **OpenVPN** en **Ubuntu 22.04 / 24.04** utilizando perfiles de **VPNBook** (`ca149` y `fr200`).

### Prerrequisitos

Antes de ejecutar los scripts de despliegue, el entorno debe cumplir:

- **Sistema operativo:** Ubuntu 22.04 / 24.04 (o Debian 12/13) con acceso `root` / `sudo`.
- **Red / Puertos:**
  - `22/TCP` (SSH) restringido a administración.
  - `80/TCP` y `443/TCP` (OpenVPN sobre TCP, recomendados para evitar bloqueos de firewall).
  - `53/UDP` y `25000/UDP` (OpenVPN sobre UDP).
- **Paquetes requeridos:** `openvpn`, `curl`, `dnsutils`, `iproute2`, `tcpdump`.
- **Credenciales activas:** usuario `vpnbook` y contraseña vigente publicada en [vpnbook.com](https://www.vpnbook.com/es/howto/setup-openvpn-on-ubuntu).

### Estructura del repositorio

```text
VPN/
├── .github/
│   └── workflows/
│       └── ci.yml                               # Validación automática (estructura, sintaxis Bash y secretos)
├── .env.example                                 # Plantilla de variables de entorno (sin credenciales reales)
├── .gitignore                                   # Exclusión de logs, claves, certificados, backups y temporales
├── LICENSE                                      # Licencia GNU General Public License v3.0 (GPL-3.0)
├── README.md                                    # Índice general, prerrequisitos y guía de uso
├── config/                                      # Perfiles .ovpn y plantillas comentadas de cliente
│   ├── auth-vpnbook.txt.example                 # Plantilla de credenciales para auth-user-pass
│   ├── vpnbook-client-hardened.ovpn.example     # Ejemplo comentado con directivas de endurecimiento
│   └── perfiles-vpnbook/                        # Perfiles oficiales de VPNBook (ca149 y fr200)
├── img/                                         # Capturas de verificación antes y después de la VPN
├── puntos/                                      # Documentación modular por apartados (01 a 04)
└── scripts/                                     # Scripts de despliegue y verificación (setup.sh, verificar.sh)
```

### Índice de contenido

1. [Introducción y definición del proyecto](puntos/01_introduccion.md)
2. [Arquitectura, topología y requisitos](puntos/02_arquitectura_requisitos.md)
3. [Instalación y configuración](puntos/03_instalacion_configuracion.md)
4. [Seguridad, pruebas y verificación](puntos/04_seguridad_verificacion.md)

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

### Esquema de infraestructura y servicios

**Leyenda:** 🟣 Importante · 🔵 Aislamiento cliente local · 🟢 Túnel cifrado

```text
Laboratorio OpenVPN (VPNBook)
└── 🟣 Cliente Ubuntu (eno1: 172.26.10.209/16)
    ├── 🔵 Red local / Sin túnel                       -> IP pública original (80.31.44.195)
    └── 🟢 Túnel OpenVPN (tun3: 10.102.64.6)           -> Tráfico cifrado TCP 80/443 o UDP 53/25000
        └── Servidor VPNBook (ca149 / fr200)           -> IP pública de salida enmascarada (5.196.64.200)
```
