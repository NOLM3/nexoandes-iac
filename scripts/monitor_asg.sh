#!/usr/bin/env bash
# Monitor del controlador: cada 30 s registra todos los ASG cuyo nombre empieza con el prefijo (en el
# blue-green conviven el grupo anterior y el nuevo), sus instancias, la salud de destinos, las últimas
# actividades, la CPU promedio de cada grupo y el total de EC2 no terminadas de la región (límite 6).
# Uso: bash scripts/monitor_asg.sh <prefijo_asg> <target_group_arn> <archivo.log>    (Ctrl+C para terminar)
set -u
PREFIJO="$1"; TG="$2"; LOG="$3"
while true; do
  T=$SECONDS
  {
    echo "=== $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    GRUPOS=$(aws autoscaling describe-auto-scaling-groups \
      --query "AutoScalingGroups[?starts_with(AutoScalingGroupName, '$PREFIJO')].AutoScalingGroupName" --output text)
    echo "-- Grupos: ${GRUPOS:-ninguno}"
    for ASG in $GRUPOS; do
      echo "-- [$ASG] capacidad (mínima, deseada, máxima):"
      aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
        --query 'AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize]' --output text
      echo "-- [$ASG] instancias (id, zona, ciclo de vida, salud, versión LT):"
      aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
        --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus,LaunchTemplate.Version]' --output text
      echo "-- [$ASG] últimas actividades (inicio, estado, descripción):"
      aws autoscaling describe-scaling-activities --auto-scaling-group-name "$ASG" --max-items 3 \
        --query 'Activities[].[StartTime,StatusCode,Description]' --output text
      echo "-- [$ASG] CPU promedio, último dato de 60 s (hora del dato, %):"
      aws cloudwatch get-metric-statistics --namespace AWS/EC2 --metric-name CPUUtilization \
        --dimensions Name=AutoScalingGroupName,Value="$ASG" --statistics Average --period 60 \
        --start-time "$(date -u -d '-10 min' +%Y-%m-%dT%H:%M:%SZ)" --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        --query 'sort_by(Datapoints,&Timestamp)[-1].[Timestamp,Average]' --output text
    done
    echo "-- Destinos del ALB (id, estado):"
    aws elbv2 describe-target-health --target-group-arn "$TG" \
      --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State]' --output text
    echo "-- EC2 no terminadas en la región (límite del curso: 6):"
    aws ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down \
      --query 'length(Reservations[].Instances[])' --output text
  } 2>&1 | tee -a "$LOG"
  RESTO=$(( 30 - (SECONDS - T) ))
  [ "$RESTO" -gt 0 ] && sleep "$RESTO"
done
