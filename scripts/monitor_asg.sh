#!/usr/bin/env bash
# Monitor del controlador U3: cada 30 s registra capacidad del ASG, instancias, salud de destinos,
# últimas actividades de escalamiento y el último dato de CPU promedio del grupo en CloudWatch.
# Uso: bash scripts/monitor_asg.sh <nombre_asg> <target_group_arn> <archivo.log>    (Ctrl+C para terminar)
set -u
ASG="$1"; TG="$2"; LOG="$3"
while true; do
  T=$SECONDS
  {
    echo "=== $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "-- Capacidad (mínima, deseada, máxima):"
    aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
      --query 'AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize]' --output text
    echo "-- Instancias (id, zona, ciclo de vida, salud, versión LT):"
    aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
      --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus,LaunchTemplate.Version]' --output text
    echo "-- Destinos del ALB (id, estado):"
    aws elbv2 describe-target-health --target-group-arn "$TG" \
      --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State]' --output text
    echo "-- Últimas actividades del ASG (inicio, estado, descripción):"
    aws autoscaling describe-scaling-activities --auto-scaling-group-name "$ASG" --max-items 3 \
      --query 'Activities[].[StartTime,StatusCode,Description]' --output text
    echo "-- CPU promedio del ASG, último dato de 60 s (hora del dato, %):"
    aws cloudwatch get-metric-statistics --namespace AWS/EC2 --metric-name CPUUtilization \
      --dimensions Name=AutoScalingGroupName,Value="$ASG" --statistics Average --period 60 \
      --start-time "$(date -u -d '-10 min' +%Y-%m-%dT%H:%M:%SZ)" --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --query 'sort_by(Datapoints,&Timestamp)[-1].[Timestamp,Average]' --output text
  } 2>&1 | tee -a "$LOG"
  RESTO=$(( 30 - (SECONDS - T) ))
  [ "$RESTO" -gt 0 ] && sleep "$RESTO"
done
