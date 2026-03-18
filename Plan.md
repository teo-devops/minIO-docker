Actúa como arquitecto DevOps senior. Necesito desplegar MinIO en una VM Ubuntu 22.04
usando Docker Compose como almacenamiento de objetos externo para Velero,
que ya tengo configurado en mi cluster Kubernetes.

Soy consciente de que Docker no es la opción recomendada por MinIO para producción,
pero la elijo por uniformidad con mi stack. Aplica todas las mitigaciones necesarias.

Genera la configuración completa incluyendo:

1. PREPARACIÓN DEL DISCO Y DOCKER
   - Instalar Docker Engine (no docker-compose v1, usar plugin v2)
   - Formatear /dev/sdb con XFS, montar en /data/minio via fstab con UUID
   - Crear /data/minio/data y /data/minio/certs con permisos correctos
   - IMPORTANTE: bind mount directo al disco, nunca volumen Docker gestionado

2. DOCKER COMPOSE
   - Imagen: quay.io/minio/minio con tag fijo (no latest), justifica cuál
   - Bind mount: /data/minio/data:/data (no volumen Docker)
   - Variables desde archivo .env (con instrucción chmod 600)
   - Puertos: 9000 (API S3) y 9001 (Console)
   - restart: unless-stopped
   - Healthcheck: curl al endpoint /minio/health/live
   - Límites: mem_limit, cpus
   - Logging: json-file con max-size 100m y max-file 3
   - Comando: server /data --console-address ":9001"

3. TLS CON CERTIFICADO AUTOFIRMADO
   - Generar cert con openssl, SAN con IP 192.168.1.50
   - Montar en el contenedor en la ruta exacta que MinIO espera
   - Nombres exactos de archivo que MinIO requiere: private.key y public.crt
   - Permisos dentro del contenedor

4. CONFIGURACIÓN CON MC (fuera del contenedor)
   - Instalar mc directamente en la VM
   - Crear bucket: velero-backups con versionado habilitado
   - Usuario IAM: velero-user con política mínima para Velero
   - Generar access key y secret key
   - Lifecycle rule: expirar objetos > 60 días

5. RESILIENCIA ESPECÍFICA PARA DOCKER
   - Script cron que detecta si el contenedor está unhealthy y lo reinicia
   - Cómo hacer update de imagen sin downtime (pull + recreate)
   - Cómo hacer backup del /data/minio/data con rsync
   - Alerta de disco si supera 80%

6. VERIFICACIÓN FINAL
   - Confirmar que el contenedor está healthy
   - Endpoint y credenciales listos para configurar en Velero

Entorno:
- VM: Ubuntu 22.04, 4 vCPU, 80GB RAM
- Disco: /dev/sdb 500GB
- IP privada: 192.168.1.50
- Docker Engine 26.x, Compose v2
- Velero ya instalado, solo necesito los datos de conexión al final

Genera todos los archivos listos para usar:
docker-compose.yml, .env.example, el comando openssl completo,
setup-buckets.sh, policy.json, healthcheck-cron.sh, disk-alert.sh
y el Makefile que los orqueste. Comenta cada decisión.