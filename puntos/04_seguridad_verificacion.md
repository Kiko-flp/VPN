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

## Análisis de rutas (`redirect-gateway def1`)

OpenVPN no elimina la ruta `default` original (`default via 172.26.0.1 dev eno1`), sino que aplica dos estrategias complementarias:

1. **División del espacio IPv4 en dos rutas `/1`:**
   - `0.0.0.0/1 via <gateway_tun>` (cubre `0.0.0.0` – `127.255.255.255`).
   - `128.0.0.0/1 via <gateway_tun>` (cubre `128.0.0.0` – `255.255.255.255`).
   Al ser más específicas (`/1` frente a `/0`), tienen prioridad sobre la ruta `default` sin destruirla, facilitando la restauración al desconectar.
2. **Ruta de excepción hacia el servidor VPN:**
   - `5.196.64.200/32 via 172.26.0.1 dev eno1`: evita un bucle infinito enviando los paquetes encapsulados directamente por la puerta de enlace local.

## Comprobación del funcionamiento y evidencias

Puedes ejecutar [`scripts/verificar.sh`](../scripts/verificar.sh) para automatizar estas comprobaciones, o lanzar los comandos manualmente:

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
