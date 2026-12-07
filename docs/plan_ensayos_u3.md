# Señales y plan previo de los ensayos U3 (AWS)

Plan declarado antes de ejecutar los ensayos y enviado al docente el 5 de diciembre de 2026 a las 21:55, hora de Chile (6 de diciembre, 00:55 UTC), sin respuesta antes del ensayo. Contexto: cuenta AWS Academy Learner Lab, región `us-east-1`, alumno `a006`, curso `c50`, X = 6.

## Componentes y relación entre ellos

El tráfico entra por el ALB `na-u2-c50-a006-alb`, que solo envía solicitudes a los destinos sanos del target group `na-u2-c50-a006-tg`. El ASG `na-u3-c50-a006-asg` mantiene la capacidad, crea las instancias desde el Launch Template y usa la salud del ALB para decidir reemplazos. CloudWatch recibe la CPU de cada instancia cada 60 segundos (monitoreo detallado); la política de seguimiento de objetivo calcula con ese promedio la capacidad deseada del ASG. El Portal de cada instancia lee el token y coordina los ensayos en el bucket `na-u3-c50-a006-control-<cuenta>`, y consulta las APIs de AWS con `LabInstanceProfile`. Un observador independiente (runners de GitHub) consulta el Portal por el ALB y el estado del ASG y del target group por la API, sin depender de las instancias afectadas.

## Clasificación de señales

**Demanda: CPU promedio del grupo.** Fuente: CloudWatch, `AWS/EC2 CPUUtilization`, unidad porcentaje, dimensión `AutoScalingGroupName = na-u3-c50-a006-asg`, estadística `Average`, periodo de 60 s. Condición: política de seguimiento de objetivo con valor objetivo de 25 %; AWS crea la alarma de aumento (sobre el objetivo en 3 periodos de 60 s) y la de reducción (bajo el objetivo durante 15 periodos de 60 s). Decisión: acción automática; el ASG sube o baja la capacidad deseada entre 2 y 4. Criticidad media: una demanda sostenida sin respuesta degrada el tiempo de respuesta, pero no corta el servicio. Impacto operativo: costo y capacidad. Pertinencia: el generador del Portal produce CPU en una instancia, así que una métrica de CPU es la que esa demanda puede mover; una métrica por solicitudes necesitaría otro generador.

**Salud y disponibilidad: health check del ALB.** Fuente: target group, `GET /health`, respuesta esperada HTTP 200, cada 10 s, timeout de 5 s, 2 fallos para marcar no saludable y 2 éxitos para marcar saludable. Decisión: acción automática; el ALB deja de enviar tráfico al destino y el ASG, con `health_check_type = "ELB"` y gracia de 300 s, termina la instancia y lanza una sustituta. Criticidad alta: una instancia que no responde produce errores visibles para los usuarios. Impacto operativo: disponibilidad. Pertinencia: la falla controlada del Portal se manifiesta exactamente como HTTP 503 en `/health`.

**Aviso: destinos no saludables.** Fuente: CloudWatch, `AWS/ApplicationELB UnHealthyHostCount`, unidad cantidad, dimensiones target group y ALB, estadística `Maximum`, periodo de 60 s, condición mayor que 0 en 1 periodo, datos faltantes como no incumplidos. Decisión: alarma informativa sin acciones (`actions_enabled = false`); avisa, pero la corrección la hace el ASG, no la alarma. Criticidad alta como señal, sin efecto propio. Pertinencia: deja registro en CloudWatch de cuándo hubo destinos enfermos.

**Comprobación funcional: `/api/check` por el ALB.** Fuente: observador independiente, HTTP cada 2 s, timeout de 5 s, sin reintentos. Condición de aceptación: HTTP 200, `functional: true`, identidad `a006`/`c50`/`x = 6`, versión `v1` y build esperados. Decisión: verificación, sin acción automática; sirve para aceptar o rechazar el ensayo. Criticidad alta: es lo que ve un usuario. Un 200 en `/health` no la reemplaza, porque `/health` no comprueba la identidad.

## Capacidad y límites

Capacidad inicial y mínima de 2 instancias (una por zona), máxima de 4 y reserva de 2 para reemplazos y rebalanceos: 4 + 2 = 6, el límite del curso, sin otras EC2 en la cuenta. Antes de cada ensayo se revisa el inventario en `us-east-1` y `us-west-2` (EC2 no terminadas y ASG con capacidad deseada positiva), la sesión restante del laboratorio y que la base esté sana. Tipo `t3.micro` (2 vCPU). Consumo estimado de cada ensayo: hasta 3 o 4 instancias `t3.micro` durante unos 30 minutos, más el ALB y el monitoreo detallado; menos de un dólar de crédito del laboratorio.

## Ensayo de demanda

- **Generador:** botón «Generar carga» del Portal, en una instancia, con 2 procesos al 70 % durante 300 s. En una `t3.micro` equivale a cerca del 70 % de esa instancia; con 2 instancias, el promedio esperado del grupo es cercano al 35 %, sobre el objetivo de 25 %.
- **Tiempos:** con datos cada 60 s y 3 periodos sobre el objetivo, el aumento se espera entre el minuto 3 y el 5 de la carga, dentro de los 300 s. Calentamiento de la instancia nueva: 300 s. Reducción esperada unos 15 minutos después de terminar la carga.
- **Aceptación:** la capacidad deseada sube a 3 o más por acción de la política, la instancia nueva queda sana y atiende el Portal, la capacidad vuelve a 2 sin bajar del mínimo, y el monitor HTTP no registra fallos atribuibles al escalamiento.
- **Detención:** fallo funcional repetido, inventario de 6 EC2, sesión insuficiente para observar y cerrar, o error de la consulta del panel. No se modifica la capacidad a mano.

## Ensayo de falla

- **Condición:** «Iniciar falla controlada» en una instancia sana que superó la gracia desde `InService`, con la confirmación `FALLA <id>`; la instancia responde HTTP 503 en `/health` y `/api/check`.
- **Detección esperada:** el ALB la marca no saludable tras 2 fallos (unos 20 s).
- **Controlador y acción:** el ASG, con salud ELB, termina la instancia y lanza una sustituta con otro ID.
- **Límites:** detección en menos de 1 minuto y sustituta sana en menos de 10 minutos.
- **Aceptación:** reemplazo automático, sin reparación manual; capacidad de vuelta en 2 destinos sanos; `/api/check` responde HTTP 200 desde la sustituta con la identidad y versión esperadas; el controlador queda en estado final. Se tolera degradación parcial mientras el ALB detecta la falla: las solicitudes que caigan en la instancia afectada reciben 503 y la otra sigue atendiendo.
- **Contingencia:** si el ASG no reemplaza la instancia en 10 minutos, se detiene el ensayo, se registra el instante y la intervención, y esta se separa de la remediación automática.

## Registro

Cada ensayo tiene su ID, asignado por el Portal al iniciar, y se relaciona con el commit, la ejecución y las horas UTC. Instrumentos: monitor HTTP (CSV con hora, código, función, versión, build e instancia) y monitor del controlador (capacidad, instancias, destinos, actividades del ASG y último dato de CPU cada 30 s), ambos en runners de GitHub durante 40 minutos por ensayo, desde al menos 2 minutos antes de la condición hasta después de la estabilización. Los datos del panel y de CloudWatch se presentan con su hora de muestra; un dato ausente no se interpreta como cero. Los eventos del Portal en S3 se descargan antes de la limpieza.
