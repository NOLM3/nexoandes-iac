# NexoAndes — Portal Operacional (Fase 3: monitoreo, autoescalamiento y remediación automática)

Infraestructura como código del Portal Operacional NexoAndes para la Evaluación Sumativa U3 de IC106TICL — Automatización de Infraestructura con IaC. Continúa el repositorio, los módulos, el state remoto y el pipeline de las fases U1 y U2.

- **Autor:** Martín López Speer
- **Identidad de laboratorio:** X = 6, alumno `a006`, curso `c50`
- **Prefijos:** `na-u3-c50-a006` para los recursos nuevos de la U3; `na-u2-c50-a006` para los recursos heredados de la U2, que conservan su nombre (ver Convenciones)
- **Repositorio:** https://github.com/NOLM3/nexoandes-iac

## Arquitectura

![Diagrama de implementación U3](docs/diagrama_u3.svg)

El Portal U3 corre en AWS (`us-east-1`), en la VPC `10.6.0.0/16` heredada de la U2, con la subred A `10.6.10.0/24` (us-east-1a) y la subred B `10.6.20.0/24` (us-east-1b). El tráfico entra por el Application Load Balancer `na-u2-c50-a006-alb` (HTTP 80), que reparte las solicitudes entre las instancias sanas del target group `na-u2-c50-a006-tg`. La salud se comprueba en `/health` cada 10 segundos: dos respuestas fallidas seguidas marcan el destino como no saludable.

Las instancias las crea el Auto Scaling Group `na-u3-c50-a006-asg` (mínimo y capacidad inicial 2, máximo 4) desde el Launch Template `na-u2-c50-a006-lt`, con Ubuntu Server 24.04 LTS (`ami-014035e58e83d7505`), `t3.micro`, IMDSv2 obligatorio, disco gp3 cifrado, monitoreo detallado de 60 segundos y el perfil autorizado `LabInstanceProfile`. El ASG usa la salud del ALB (`health_check_type = "ELB"`, gracia de 300 s), así que reemplaza automáticamente una instancia que deja de responder en `/health`. Una política de seguimiento de objetivo mantiene la CPU promedio del grupo cerca del 25 %.

Las instancias se coordinan en el bucket privado `na-u3-c50-a006-control-<cuenta>`, distinto del backend de Terraform, bajo el prefijo `na-u3-c50-a006/control/`. CloudWatch guarda las métricas, las dos alarmas que AWS crea para la política, una alarma informativa sin acciones (`na-u3-c50-a006-alarm-destinos-no-saludables`) y el panel `na-u3-c50-a006-panel`.

Las instancias salen a Internet por el Internet Gateway con su IP pública: el bootstrap descarga paquetes de Ubuntu y `boto3==1.43.123` desde PyPI, y el Portal consulta las APIs de AWS. No se usa NAT Gateway, así que esa salida no tiene costo fijo. A cambio, las instancias tienen IP pública y su protección depende del security group, que solo admite HTTP desde el ALB.

**Azure:** se conserva la definición conceptual heredada de la U2, sin despliegue. Ningún cambio de la U3 afecta ese contexto.

## Estructura del repositorio

```
.
├── .github/workflows/
│   ├── terraform.yml        # Pipeline: controles, plan, gate «produccion», apply y destroy
│   └── monitor.yml          # Monitores independientes de los ensayos (ramas monitor/*)
├── modules/
│   ├── network/             # VPC, subredes, IGW, rutas y SG por defecto sin reglas (heredado)
│   └── portal_aws/
│       ├── alb.tf           # ALB, target group (salud /health) y listener
│       ├── security.tf      # Security groups del ALB y de las instancias
│       ├── compute.tf       # Launch Template, ASG y política de seguimiento de CPU
│       ├── control.tf       # Bucket S3 de coordinación (CLI) y su configuración
│       └── monitoring.tf    # Alarma informativa y panel de CloudWatch
├── templates/
│   ├── user_data_u3.sh.tpl  # Artefacto docente U3, sin modificar
│   └── user_data_u2.sh.tpl  # Artefacto docente U2 (histórico)
├── tests/u3.tftest.hcl      # 8 pruebas con proveedor simulado
├── scripts/
│   ├── monitor_http.sh      # GET /api/check cada 2 s, timeout 5 s, sin reintentos
│   ├── monitor_asg.sh       # Capacidad, instancias, destinos, actividades y CPU cada 30 s
│   └── diagrama_u3.py       # Genera docs/diagrama_u3.svg
├── docs/
│   ├── plan_ensayos_u3.md   # Señales, plan previo, límites, aceptación y contingencia
│   └── diagrama_u3.svg      # Diagrama de implementación (generado por scripts/diagrama_u3.py)
├── evidencias/u3/           # Registros de base, ensayos, eventos del Portal y limpieza
├── backend.tf  locals.tf  main.tf  outputs.tf  provider.tf  variables.tf  versions.tf
├── .tflint.hcl
└── .terraform.lock.hcl
```

## Convenciones

Los recursos nuevos de la U3 usan el prefijo `na-u3-c50-a006` y la etiqueta `fase = "U3"`: bucket de control, ASG, política, alarma, panel, y las instancias y volúmenes que crea el ASG. Los recursos heredados de la U2 (red, ALB, target group, security groups y Launch Template) conservan el prefijo `na-u2-c50-a006` y la etiqueta `fase = "U2"`, porque la evaluación pide no renombrar recursos solo por cambiar de fase. Todos llevan `proyecto = "NexoAndes"`, `alumno = "a006"`, `curso = "c50"` y `proveedor = "aws"`.

El state de la U3 está en el mismo bucket de backend de las fases anteriores, con su propia clave: `u3/terraform.tfstate`, cifrado y con bloqueo (`use_lockfile`).

## Requisitos

- Sesión activa del AWS Academy Learner Lab y sus credenciales temporales en `~/.aws/credentials`.
- Las mismas credenciales como secrets del repositorio (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` y `AWS_SESSION_TOKEN`), renovados en cada sesión sin mostrarlos:

```bash
gh secret set AWS_ACCESS_KEY_ID --body "$(aws configure get aws_access_key_id)"
gh secret set AWS_SECRET_ACCESS_KEY --body "$(aws configure get aws_secret_access_key)"
gh secret set AWS_SESSION_TOKEN --body "$(aws configure get aws_session_token)"
```

- Environment `produccion` en GitHub con aprobación obligatoria (gate del apply y del destroy).
- Inventario revisado: ninguna otra EC2 ni otro ASG con capacidad deseada positiva en `us-east-1` y `us-west-2`, y el perfil `LabInstanceProfile` disponible.

## Despliegue

El despliegue se hace solo por pipeline, en dos etapas, porque el Portal no arranca si el token del operador no está cargado en el bucket antes de lanzar las instancias.

1. **Etapa 1** (`habilitar_asg = false`): rama, PR y merge. El pipeline crea la red, el ALB, el bucket de control, el Launch Template, la alarma y el panel, sin instancias.
2. **Token del operador**, fuera del pipeline y fuera de Git:

```bash
umask 077
python3 -c 'import secrets, json; print(json.dumps({"token": secrets.token_urlsafe(32)}))' > ~/.nexoandes_operator.json
aws s3 cp ~/.nexoandes_operator.json s3://<bucket_de_control>/na-u3-c50-a006/control/operator.json --sse AES256
```

3. **Etapa 2** (`habilitar_asg = true` en `variables.tf`): rama, PR y merge. El pipeline crea el ASG y la política, y espera a que las 2 instancias estén sanas en el ALB.
4. **Comprobación funcional** desde un observador independiente:

```bash
curl -sS --max-time 5 -w '\nHTTP %{http_code}\n' "http://<alb_dns_name>/api/check"
```

Debe devolver HTTP 200 con `"functional": true`, la identidad `a006`/`c50`/`x: 6`, la versión `v1` y el build desplegado.

Cada merge a `main` ejecuta controles (fmt, validate, test, TFLint y Checkov), plan, gate y apply del plan aprobado. `build_ref` es el SHA del último commit que modificó `templates/user_data_u3.sh.tpl` o `variables.tf`.

## Monitoreo y control automático

Las señales, sus umbrales y las decisiones asociadas están en [`docs/plan_ensayos_u3.md`](docs/plan_ensayos_u3.md). En resumen:

- **Demanda:** CPU promedio del ASG (`AWS/EC2 CPUUtilization`, promedio, 60 s). La política de seguimiento de objetivo al 25 % ajusta la capacidad deseada entre 2 y 4. AWS crea y administra sus dos alarmas: aumento y reducción.
- **Salud:** health check del ALB en `/health`. El ASG, con salud ELB, reemplaza la instancia no saludable.
- **Aviso:** alarma `UnHealthyHostCount > 0`, informativa y sin acciones.
- **Comprobación funcional:** `/api/check` desde el observador independiente. Verifica el servicio y no dispara acciones.

Terraform administra el mínimo, el máximo, el Launch Template y la política. La capacidad deseada la ajusta el controlador: está en `ignore_changes`, así que un apply posterior no deshace un escalamiento legítimo.

## Ensayos

1. **Monitores independientes:** subir una rama `monitor/<etiqueta>` inicia el workflow «Monitor U3» en runners de GitHub durante 40 minutos (HTTP cada 2 s y controlador cada 30 s). Los registros quedan como artefactos.
2. **Demanda:** en el Portal, con el token y la confirmación previa, «Generar carga» con 2 procesos al 70 % durante 300 s. Se observa el aumento, la reducción y el retorno a 2, y se cierra con «Cerrar ensayo tras verificar».
3. **Falla:** con la base restablecida y la gracia cumplida desde `InService`, «Iniciar falla controlada» con la confirmación `FALLA <id>`. El ASG detecta la salud ELB y reemplaza la instancia; se comprueba la sustituta y se cierra el ensayo.

## Adaptaciones y restricciones

- **SCP sobre object lock.** El Learner Lab deniega `s3:GetBucketObjectLockConfiguration`, que el recurso `aws_s3_bucket` consulta en cada lectura. El bucket de control se crea y se elimina con la CLI de AWS desde el pipeline (`terraform_data`), y su bloqueo de acceso público, cifrado y propietario se administran con recursos Terraform. El intento fallido se retiró del state con `terraform state rm` y el bucket existente se reutilizó.
- **Permisos del venv de la plantilla.** La plantilla crea `/opt/nexoandes/venv` como root con `umask 027`, y el servicio, que corre como `nexoandes`, fallaba con `status=203/EXEC`. Terraform agrega al final del script de la plantilla, sin modificar el archivo `.tpl`, una corrección que da al grupo `nexoandes` lectura y ejecución sobre el venv y reinicia el servicio. Un primer intento con user data MIME multiparte se descartó: cloud-init no logró escribir la parte de la plantilla, que contiene caracteres UTF-8.
- **Sesión del laboratorio.** Con el laboratorio apagado, el ASG intentó reponer sus instancias y AWS rechazó los lanzamientos (`Client.InternalError`). Al reiniciar la sesión, el siguiente intento automático restableció la base, antes de los ensayos.
- **Orígenes del ALB.** El ALB acepta HTTP 80 desde Internet, sin TLS, porque los monitores independientes corren en runners de GitHub con IP variable y el laboratorio no tiene dominio ni certificado. Las acciones del Portal exigen el token del operador.
- **Autorización docente.** El plan de los ensayos se envió al docente antes de ejecutarlos, sin respuesta antes del ensayo.

## Limpieza

Antes de destruir se descargan los registros de los monitores y los eventos del Portal desde el bucket, sin `operator.json`. La limpieza se hace por pipeline:

```bash
gh workflow run terraform.yml --ref main -f accion=destroy
```

Después de aprobar el gate, se comprueba en `us-east-1` y `us-west-2` que no queden EC2, ASG, ALB, target groups, Launch Templates, alarmas, paneles ni VPC de la solución, y que el bucket de control esté eliminado. El bucket del backend se conserva.

## Evidencias

`evidencias/u3/` contiene la base operativa (`e03_base.txt`), la base previa a la falla (`e06_base_previa.txt`), los registros de los monitores de ambos ensayos (`e05-demanda_*`, `e06-falla_*`), los eventos del Portal (`eventos_portal/`) y la verificación de limpieza (`e08_limpieza.txt`). La interpretación de cada familia, de E01 a E08, está en la ficha de evidencias U3.

## Referencias

AWS. (s. f.-a). *Health checks for instances in an Auto Scaling group*. Amazon EC2 Auto Scaling User Guide. https://docs.aws.amazon.com/autoscaling/ec2/userguide/health-checks-overview.html

AWS. (s. f.-b). *Set the health check grace period for an Auto Scaling group*. Amazon EC2 Auto Scaling User Guide. https://docs.aws.amazon.com/autoscaling/ec2/userguide/health-check-grace-period.html

AWS. (s. f.-c). *Target tracking scaling policies for Amazon EC2 Auto Scaling*. Amazon EC2 Auto Scaling User Guide. https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-scaling-target-tracking.html

AWS Academy. (2025). *AWS Academy Learner Lab: Student guide* [Guía del curso, actualizada el 24 de junio de 2025].

HashiCorp. (s. f.-a). *base64gzip function*. Terraform Documentation. https://developer.hashicorp.com/terraform/language/functions/base64gzip

HashiCorp. (s. f.-b). *Manage AWS Auto Scaling Groups*. HashiCorp Developer. https://developer.hashicorp.com/terraform/tutorials/aws/aws-asg

## Uso de inteligencia artificial

Se usó Claude (Anthropic) como asistente para explicar conceptos, proponer el código Terraform y los scripts, diagnosticar los errores del despliegue y redactar la documentación. El alumno ejecutó todos los comandos y despliegues en su terminal y en el pipeline, revisó cada cambio antes de aplicarlo y verificó los resultados en AWS.
