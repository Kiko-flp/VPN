# 1. Introducción y definición del proyecto

## ¿Qué es una VPN?

Una **Red Privada Virtual (VPN, Virtual Private Network)** permite establecer un túnel seguro y cifrado entre un equipo cliente y una red o servidor remoto a través de una red pública como Internet. Sus principales casos de uso son:

- **Confidencialidad:** cifrar todo el tráfico de red frente a interceptaciones en redes no confiables.
- **Acceso remoto seguro:** conectar usuarios o sedes a redes corporativas.
- **Privacidad de origen:** ocultar la dirección IP pública real del cliente (en este laboratorio, de `80.31.44.195` a `5.196.64.200`).
- **Evasión de restricciones de red:** encapsular el tráfico sobre puertos estándar como `80/TCP` o `443/TCP`.

## OpenVPN

**OpenVPN** es una solución VPN de código abierto que implementa túneles seguros de capa 2 (`TAP`) o capa 3 (`TUN`) mediante el protocolo **SSL/TLS** (con OpenSSL):

- Cifrado moderno en canal de control (`TLSv1.3` / `TLS_AES_256_GCM_SHA384`) y canal de datos (`AES-256-GCM`).
- Compatibilidad multiplataforma (Linux, Windows, macOS, Android, iOS).
- Transporte flexible sobre **UDP** (menor latencia) o **TCP** (mayor fiabilidad y menor probabilidad de bloqueo en firewalls).
- Autenticación mediante certificados X.509, usuario/contraseña o ambos.

## Objetivo

El objetivo de esta práctica del módulo **Seguridad y Alta Disponibilidad (ASIR)** es comprender la estructura de los archivos `.ovpn`, desplegar y automatizar un cliente **OpenVPN** en **Ubuntu 22.04 / 24.04** con perfiles de **VPNBook**, analizar el enrutamiento generado (`redirect-gateway def1`) y verificar el funcionamiento real del túnel y su seguridad.

## Alcance

- **Incluye:**
  - Instalación de OpenVPN y utilidades de diagnóstico en Ubuntu.
  - Análisis de directivas de los perfiles oficiales `vpnbook-ca149` y `vpnbook-fr200`.
  - Conexión interactiva y configuración preparada para servicio `systemd` (`openvpn-client@`).
  - Análisis de interfaz `tun3`, tabla de rutas, resolución DNS, cambio de IP pública y capturas reales de verificación.
  - Scripts de despliegue (`scripts/setup.sh`) y comprobación (`scripts/verificar.sh`).
- **Fuera del alcance inicial (mejoras futuras):**
  - Despliegue de un servidor OpenVPN propio con PKI/Easy-RSA.
  - Configuración avanzada de *split-tunneling* o comparativa de rendimiento frente a WireGuard.
