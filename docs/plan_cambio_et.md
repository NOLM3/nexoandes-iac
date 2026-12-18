# Plan del cambio controlado: Portal versión et (Examen Transversal)

Declarado antes de ejecutar. Contexto: AWS Academy Learner Lab, cuenta 9438••••0153, región us-east-1.

## Base de partida
- Commit de partida: `501e9c3` (main). Restaurada desde la terminal el 2026-12-16, registrada aparte (evidencias/examen/r1_*, r2_*).
- ASG `na-u3-c50-a006-asg`: mínimo 2, máximo 4, deseada 2, Launch Template versión 1.
- Instancias: i-05b41e9a8e0e2abca (us-east-1a) e i-0933bf99e1cbeace8 (us-east-1b), ambas healthy.
- Portal: versión v1, build 94daaa192fc9, /api/check con functional true.

## Cambio (commit 5c53ffa, rama feature/examen-et)
- `app_version` pasa de v1 a et. `build_ref` lo calcula el pipeline: SHA del último commit que cambió la plantilla o variables.tf.
- ASG: mínimo 2, máximo 3. Política de seguimiento sobre la CPU promedio del grupo con objetivo 40 %.
- El nombre del ASG incluye versión y build. Una versión nueva crea un ASG nuevo (create_before_destroy).

## Impacto por contexto
- AWS: nueva versión del Launch Template, ASG nuevo con su política, actualización del panel. Red, ALB, target group, bucket de control y security groups no cambian.
- Azure: sin cambios. La definición v1 está en `azure/`, con root y state separados, y no se ejecuta.

## Alternativas
- Rolling con Instance Refresh: descartada. La SCP de AWS Academy deniega autoscaling:StartInstanceRefresh (evidencia U2, evidencias/e05_intento1_error_scp.txt).
- Cambiar solo el Launch Template: descartada. Las instancias existentes no se reemplazan y quedarían en v1.
- Blue-green por reemplazo del ASG (elegida, heredada de U2): Terraform crea el grupo nuevo, espera 2 destinos sanos en el ALB (min_elb_capacity = 2, hasta 15 min) y recién entonces destruye el anterior. El endpoint no cambia.

## Capacidad (límite del curso: 6 EC2 en us-east-1 y us-west-2)
- Inventario externo: 0 EC2 y 0 ASG fuera de la solución (evidencias/examen/e01_inventario.txt).
- Actualización: 2 del grupo anterior + 2 del nuevo = 4. Sin carga durante el cambio. Reserva de 2 = 6.
- Demanda: máximo del ASG 3 + reserva de reemplazo 2 = 5.
- Falla: 2 + 1 sustituta transitoria = 3.

## Observación y tiempos
- Monitor HTTP: GET /api/check por el ALB cada 2 s, timeout 5 s, sin reintentos, desde un runner de GitHub.
- Monitor del controlador: grupos, instancias, versión del Launch Template, salud de destinos y actividades cada 30 s.
- Métrica: AWS/EC2 CPUUtilization promedio del grupo, periodo 60 s (monitoreo detallado). Calentamiento 300 s y gracia de salud 300 s.
- Ventana de la actualización: desde 60 s antes del apply hasta 120 s después de que se destruya el grupo anterior.

## Aceptación de la actualización
- Cero fallos funcionales: ningún timeout, error, HTTP distinto de 200 ni respuesta con alumno, curso o versión incorrectos.
- Durante la transición se aceptan v1 y et. Al terminar, solo et con el build calculado por el pipeline.
- En cada consulta del controlador, al menos 2 destinos healthy.
- Estabilización: grupo anterior destruido, 2 instancias nuevas healthy y respuestas et desde ambas.

## Detención y contingencia
- Se detiene si hay menos de 2 destinos healthy, 3 fallos funcionales seguidos o más de 6 EC2.
- Si el grupo nuevo no queda sano en 15 min, Terraform falla y el grupo anterior sigue atendiendo.
- Retorno: revertir el commit (app_version v1) por rama, revisión y pipeline. Versión recuperable: commit 501e9c3, build 94daaa192fc9.

## Ensayos posteriores (separados)
- Demanda: carga del Portal en una instancia, aumento a 3 y retorno a 2, observando hasta 40 min.
- Falla: una sola falla controlada en la instancia A. Detección, reemplazo por B y /api/check de B por el ALB con versión et.

## Ensayo de demanda E04 (declarado antes de ejecutar)
- Restricción: el Portal admite un solo ensayo activo y carga solo la instancia receptora (máximo 2 procesos al 70 % de una CPU). En t3.micro (2 vCPU) la receptora llega a ~70 % y la CPU media del grupo de 2 a ~36 % (35,5 % medido en U3), bajo el objetivo de 40 %.
- Se mantiene la configuración exigida (objetivo 40 %, mínimo 2, máximo 3); sin adaptación autorizada no se modifica.
- Ensayo e04-demanda: 2 procesos, 70 %, 300 s en la instancia receptora; observación de 40 min. Resultado esperado: media ~36 %, sin aumento automático. Se registra el resultado real sin repetir el control.

## Reanudación tras el corte de sesión (registrada antes del ensayo de falla)
- Al terminar la sesión del Learner Lab se perdieron las instancias. Al retomar (2026-12-18T17:44:04Z): 0 EC2, ASG con deseada 2 y 0 instancias, ALB con 503.
- El ASG reintentó a las 16:34, 17:07 y 17:39 UTC, siempre con "Client.InternalError: Client error on launch", con la sesión inactiva o recién iniciada. La llave aws/ebs estaba habilitada y la AMI disponible.
- Prueba de lanzamiento con la misma Launch Template a las 17:50:22Z: running, sin error; se terminó de inmediato. El grupo se recupera con su reintento automático, sin cambios de configuración.

## Ensayo de falla E05 (declarado antes de ejecutar)
- Condición previa: 2 instancias InService y healthy, ambas con más de 300 s desde InService (gracia), sin otro ensayo activo, inventario ≤ 3 EC2.
- Acción: una sola falla controlada desde el Portal en la instancia A (la receptora), con confirmación FALLA <id>. A responde 503 en /health y /api/check.
- Esperado: el ALB marca A no saludable tras 2 chequeos fallidos (menos de 1 minuto); el ASG (salud ELB) termina A y lanza B con otro ID; B queda healthy en menos de 10 minutos.
- Aceptación: B pertenece al grupo, está healthy y responde /api/check por el ALB identificándose como B, con versión et, build 5c53ffaf1b5f y functional true; capacidad final de 2 destinos sanos. Se acepta degradación parcial mientras A falla.
- Observación: monitores HTTP y del controlador durante 30 minutos. No se reinicia ni repara A a mano.
