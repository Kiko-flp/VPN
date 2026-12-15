# 4. Seguridad, pruebas y verificación

## Medidas de seguridad aplicadas y tratamiento de warnings

Al analizar los perfiles por defecto y los logs de OpenVPN se detectan recomendaciones clave de endurecimiento:

| Warning / Riesgo | Mitigación aplicada |
| :--- | :--- |
| `Compression for receiving enabled` / `comp-lzo` (vulnerable a ataques **VORACLE**) | Sustituir `comp-lzo` por `compress migrate` y `allow-compression no` (o usar perfiles modernos sin compresión como `fr200`). |
| `WARNING: this configuration may cache passwords in memory` | Añadir `auth-nocache` en el `.ovpn` para no retener credenciales en memoria. |
| `WARNING: No server certificate verification method has been enabled` | En entornos de producción propios, añadir `remote-cert-tls server` para evitar suplantación MITM. |
| Algoritmo `cipher AES-256-CBC` (deprecado en `ca149`) | Utilizar `AES-256-GCM` mediante `data-ciphers AES-256-GCM:AES-128-GCM`. |
| Exposición de credenciales en ficheros | Guardar `auth-vpnbook.txt` con permisos `600` (`root:root`) y excluir `.env`, `*.key`, `*.pem` en `.gitignore`. |

## Brechas de seguridad detectadas en este entorno

Al auditar los perfiles `.ovpn` incluidos en `config/perfiles-vpnbook/`, los logs reales de conexión (`captura-4.png`) y la configuración del cliente en Ubuntu, se identifican las siguientes brechas y limitaciones de seguridad:

1. **Clave privada y certificado de cliente compartidos (`<cert>` / `<key>`):** los perfiles públicos de VPNBook reutilizan el mismo certificado y clave privada para todos los usuarios. La autenticación depende únicamente de la pareja usuario/contraseña pública de VPNBook, por lo que no hay identidad criptográfica individual por cliente.
2. **Falta de verificación del certificado del servidor (`MITM`):** en `captura-4.png` aparece `WARNING: No server certificate verification method has been enabled`. Sin `remote-cert-tls server` (o `verify-x509-name`), un atacante con un certificado válido firmado por la misma CA podría suplantar al servidor VPN.
3. **Compresión LZO y cifrado CBC en perfiles `ca149`:** los archivos `vpnbook-ca149-*.ovpn` incluyen `comp-lzo` (vulnerable a ataques **VORACLE** que filtran información por tamaño de paquete) y `cipher AES-256-CBC` (deprecado frente a `AES-256-GCM`).
4. **Retención de credenciales en RAM:** sin `auth-nocache` en el `.ovpn` original, OpenVPN advierte (`may cache passwords in memory`) que mantiene usuario y contraseña en memoria durante la sesión.
5. **Riesgo de fuga DNS en Linux (`block-outside-dns` no soportado):** el servidor envía `block-outside-dns`, pero en `captura-4.png` OpenVPN 2.7.0 devuelve `Options error: Unrecognized option ... block-outside-dns` al ser una opción exclusiva de Windows. Si `systemd-resolved` no aísla correctamente las consultas en `tun3`, podrían filtrarse peticiones DNS por `eno1`.
6. **Ausencia de *Kill Switch* en firewall:** si la sesión OpenVPN se interrumpe, la ruta `default` por `eno1` (`172.26.0.1`) sigue presente y el tráfico vuelve a salir sin cifrar con la IP pública real (`80.31.44.195`) al no existir reglas `nftables`/`ufw` que bloqueen la salida fuera de `tun3`.
7. **Posible fuga de tráfico IPv6:** `redirect-gateway def1` (`0.0.0.0/1` y `128.0.0.0/1`) solo redirige IPv4. En redes con IPv6 habilitado, ese tráfico podría evadir el túnel.
8. **Credenciales en claro en disco al automatizar:** si se utiliza `.env` o `/etc/openvpn/client/auth-vpnbook.txt`, la contraseña permanece en texto plano (mitigado parcialmente mediante `chmod 600` y `.gitignore`).

## Análisis de rutas (`redirect-gateway def1`)

OpenVPN no elimina la ruta `default` original (`default via 172.26.0.1 dev eno1`), sino que aplica dos estrategias complementarias:

1. **División del espacio IPv4 en dos rutas `/1`:**
   - `0.0.0.0/1 via <gateway_tun>` (cubre `0.0.0.0` – `127.255.255.255`).
   - `128.0.0.0/1 via <gateway_tun>` (cubre `128.0.0.0` – `255.255.255.255`).
   Al ser más específicas (`/1` frente a `/0`), tienen prioridad sobre la ruta `default` sin destruirla, facilitando la restauración al desconectar.
2. **Ruta de excepción hacia el servidor VPN:**
   - `5.196.64.200/32 via 172.26.0.1 dev eno1`: evita un bucle infinito enviando los paquetes encapsulados directamente por la puerta de enlace local.

## Comprobación del funcionamiento y evidencias

El script [`scripts/verificar.sh`](../scripts/verificar.sh) automatiza las comprobaciones de red y estado del túnel en seis pasos (cargando `VPN_TUN_IFACE` desde `.env` si existe, por defecto `tun3`):

1. **Binario OpenVPN:** verifica con `openvpn --version` que el cliente está instalado.
2. **Proceso activo:** comprueba mediante `pgrep -x openvpn` si hay una sesión en ejecución.
3. **Interfaz virtual (`tun3`):** valida con `ip link show` e `ip -brief addr show` la creación y dirección IP del túnel.
4. **Tabla de rutas:** busca las rutas `/1` (`0.0.0.0/1` y `128.0.0.0/1`) junto con `default` en `ip route`.
5. **IP pública:** consulta `curl -s --max-time 5 ifconfig.me` para confirmar el cambio de IP de salida.
6. **Conectividad y DNS:** ejecuta `ping -c 2 -W 3 8.8.8.8` y `dig +short @8.8.8.8 google.com` para validar tráfico y resolución de nombres.

También puedes lanzar los comandos manualmente:

```bash
ip a                          # Comprobar interfaz tun3
ip route                      # Comprobar rutas 0.0.0.0/1, 128.0.0.0/1 y excepción /32
curl -s ifconfig.me           # Verificar cambio de IP pública
ping -c 3 8.8.8.8             # Conectividad por IP a través del túnel
dig @8.8.8.8 google.com       # Resolución DNS sin fugas
resolvectl status             # Verificar DNS activos (1.1.1.1 / 8.8.8.8)
sudo tcpdump -i tun3 -n       # Inspeccionar tráfico cifrado del túnel
```

### Evidencias capturadas

1. **IP pública antes de la VPN (`80.31.44.195`):**

   ![IP pública antes de conectar](../img/captura-1.png)

2. **Interfaces de red antes de la VPN (`eno1` sin `tun3`):**

   ![Interfaces de red antes de conectar](../img/captura-2.png)

3. **Interfaz virtual `tun3` creada tras conectar (`10.102.64.6 peer 10.102.64.5/32`):**

   ![Interfaz tun3 activa](../img/captura-3.png)

4. **Log de conexión (`vpnbook-fr200-tcp80.ovpn`) e IP pública tras conectar (`5.196.64.200`):**

   ![Conexión OpenVPN y nueva IP pública](../img/captura-4.png)
