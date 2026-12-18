# NexoAndes — Portal Operacional (IaC)

Infraestructura como código del Portal Operacional de NexoAndes Servicios Digitales SpA, desarrollada en Automatización de Infraestructura con IaC (IC106TICL, IPSS). Alumno a006, curso c50, X = 6.

El repositorio acumula las fases del curso: U1 (IaC modular, Git y pipeline), U2 (multi-cloud, infraestructura inmutable y reemplazo sin corte), U3 (monitoreo, autoescalamiento y remediación) y el Examen Transversal, que publica la versión `et` del Portal sobre la base de U3.

## Examen Transversal: cambio controlado a la versión et

El requerimiento se resolvió cambiando entradas y configuración reproducible, sin desarrollar una aplicación nueva ni tocar máquinas a mano:

- `app_version` pasa de `v1` a `et`. El build (`build_ref`) lo calcula el pipeline: es el SHA del último commit que modificó `templates/user_data_u3.sh.tpl` o `variables.tf`. Para `et` el build es `5c53ffaf1b5f`.
- El ASG queda con mínimo 2 y máximo 3. La política de seguimiento de objetivo usa la CPU promedio del grupo (`ASGAverageCPUUtilization`) con objetivo 40 %.
- El reemplazo usa la estrategia heredada de U2: blue-green del ASG completo sobre el mismo ALB. El nombre del grupo incluye versión y build (`na-u3-c50-a006-asg-et-5c53ffaf1b5f`), así que una versión nueva crea un grupo nuevo con `create_before_destroy`. Terraform espera dos destinos sanos (`min_elb_capacity = 2`, hasta 15 minutos) y recién entonces destruye el grupo anterior. Se usa esta estrategia porque una service control policy de AWS Academy deniega `autoscaling:StartInstanceRefresh`.

El plan del cambio (alternativas, conteo de EC2, criterios de aceptación, contingencia y declaración previa de cada ensayo) está en [`docs/plan_cambio_et.md`](docs/plan_cambio_et.md). Las evidencias están en `evidencias/examen/`.

## Contextos y estados

El repositorio tiene dos roots separados, cada uno con su propio state:

- **AWS (raíz del repositorio):** contexto operativo. Lo ejecuta el pipeline con las credenciales temporales del Learner Lab. State en S3, clave `u3/terraform.tfstate`, cifrado y con bloqueo (`use_lockfile`).
- **Azure (`azure/`):** definición v1 heredada del diseño de U2 (resource group, VNet `172.20.6.0/24`, NSG solo con HTTP 80, IP pública y VM Ubuntu con la plantilla U2 y `provider = azure`). No se despliega, porque el directorio IPSS no permite crear service principals. Se revisa con `terraform -chdir=azure init -backend=false` y `terraform -chdir=azure validate`, sin credenciales ni consultas a Azure. Su state previsto usa otra clave (`azure-u2/terraform.tfstate`).

Ningún módulo ni entrada es compartido entre los dos contextos: un cambio en AWS no altera la definición Azure, y el plan del pipeline solo incluye recursos AWS.

## Estructura del repositorio

```
.
├── .github/workflows/
│   ├── terraform.yml      # Pipeline: controles, plan, gate «produccion», apply y destroy
│   └── monitor.yml        # Monitores independientes de los ensayos (ramas monitor/*)
├── modules/
│   ├── network/           # VPC 10.6.0.0/16, subredes A y B, IGW y rutas
│   ├── portal_aws/        # ALB, target group, security groups, Launch Template, ASG, política, bucket de control, alarma y panel
│   └── portal_azure/      # Definición Azure v1 (no desplegada)
├── azure/                 # Root del contexto Azure, separado del de AWS
├── templates/             # Artefactos docentes U3 (AWS) y U2 (Azure), sin modificar
├── tests/u3.tftest.hcl    # 9 pruebas de plan con proveedor simulado
├── scripts/               # Monitores HTTP y del controlador
├── docs/                  # Planes de cambio y de ensayos, diagramas
└── evidencias/            # Registros de U2, U3 y del examen
```

## Pipeline

Cada pull request hacia `main` ejecuta los controles y el plan. El merge a `main` repite controles y plan, espera la aprobación manual del environment `produccion` y aplica exactamente el plan aprobado.

1. Formato: `terraform fmt -check -recursive`.
2. Validación: `terraform validate`.
3. Pruebas IaC: `terraform test` (9 pruebas, incluidas las de versión y nombre del ASG).
4. Lint: TFLint.
5. Seguridad: Checkov, con excepciones justificadas en el código.

El destroy se ejecuta por `workflow_dispatch` con la acción `destroy` y la misma aprobación.

## Requisitos

- Sesión activa del AWS Academy Learner Lab y sus credenciales temporales en `~/.aws/credentials`.
- Las mismas credenciales como secrets del repositorio, renovadas en cada sesión sin mostrarlas:

```bash
gh secret set AWS_ACCESS_KEY_ID --body "$(aws configure get aws_access_key_id)"
gh secret set AWS_SECRET_ACCESS_KEY --body "$(aws configure get aws_secret_access_key)"
gh secret set AWS_SESSION_TOKEN --body "$(aws configure get aws_session_token)"
```

- Inventario revisado: el límite del curso es de seis EC2 en `us-east-1` y `us-west-2`, incluidas las externas al grupo y las que están lanzándose o terminando.

## Despliegue desde cero

El Portal no arranca sin el token del operador en el bucket de coordinación, por eso el despliegue tiene dos etapas:

1. **Etapa 1** (`habilitar_asg = false`): red, ALB, bucket de control, Launch Template, alarma y panel, sin instancias.
2. **Token del operador**, fuera de Git y del pipeline:

```bash
umask 077
python3 -c 'import secrets, json; print(json.dumps({"token": secrets.token_urlsafe(32)}))' > ~/.nexoandes_operator.json
aws s3 cp ~/.nexoandes_operator.json "s3://$(terraform output -raw control_bucket)/$(terraform output -raw control_prefix)/operator.json" --sse AES256
```

3. **Etapa 2** (`habilitar_asg = true`): ASG y política. El apply espera dos instancias sanas en el ALB.
4. **Comprobación** por el ALB: `curl -sS "http://$(terraform output -raw alb_dns_name)/api/check"` debe devolver HTTP 200, `functional: true`, la identidad `a006`/`c50`/`x = 6`, la versión y el build desplegados.

## Operación automática

- **Demanda:** la política mantiene la CPU promedio del grupo cerca del 40 % entre 2 y 3 instancias. Los controles del Portal admiten un solo ensayo activo y cargan solo la instancia receptora (máximo 2 procesos al 70 % de una CPU). En `t3.micro` esa instancia llega a ~70 % y el promedio de un grupo de dos a ~35 %, bajo el objetivo; por eso, con la configuración exigida, el ensayo de demanda no activa el aumento. La restricción y su medición están documentadas en el plan y en las evidencias.
- **Remediación:** el ASG usa salud ELB con gracia de 300 s. Una instancia que responde 503 en `/health` es marcada no saludable por el ALB y el ASG la reemplaza por otra con un ID distinto.
- **Observación:** monitor HTTP de `/api/check` cada 2 s y monitor del controlador cada 30 s, desde runners de GitHub (rama `monitor/<ensayo>`). El monitor del controlador sigue todos los grupos con prefijo `na-u3-c50-a006-asg`, porque en el blue-green conviven dos.

## Convenciones

Los recursos heredados de U2 (red, ALB, target group, security groups y Launch Template) conservan el prefijo `na-u2-c50-a006`; los de U3 y del examen usan `na-u3-c50-a006`. No se renombran recursos solo por cambiar de fase.

## Seguridad

No se versionan credenciales, tokens, claves privadas, archivos de state ni planes binarios. El token del operador vive en `~/.nexoandes_operator.json` con permisos 600 y en el bucket de control cifrado.

## Limpieza

El destroy se ejecuta por el pipeline con aprobación. Después se confirma con consultas independientes que no quedan EC2, ASG, ALB ni bucket de control. El bucket del backend se conserva, porque guarda el state de todas las fases.

## Diagrama del cambio (examen)

![Diagrama del cambio a la versión et](docs/diagrama_examen.png)
