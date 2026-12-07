from xml.sax.saxutils import escape as e
W,H=1900,1150
F="Liberation Sans, Arial, sans-serif"
out=[]
def rect(x,y,w,h,stroke,fill="#ffffff",dash=None,rx=10,sw=2):
    d=f' stroke-dasharray="{dash}"' if dash else ""
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{d}/>')
def text(x,y,s,size=16,color="#1f3442",weight="normal",anchor="start"):
    out.append(f'<text x="{x}" y="{y}" font-family="{F}" font-size="{size}" fill="{color}" font-weight="{weight}" text-anchor="{anchor}">{e(s)}</text>')
def lines(x,y,arr,size=15,color="#1f3442",lh=21):
    for i,s in enumerate(arr): text(x,y+i*lh,s,size,color)
def box(x,y,w,h,title,body,stroke,fill="#ffffff",dash=None,tsize=18,bsize=15,tcolor=None):
    rect(x,y,w,h,stroke,fill,dash)
    text(x+14,y+28,title,tsize,tcolor or stroke,"bold")
    lines(x+14,y+54,body,bsize)
NAVY="#123b57"; ORANGE="#b8601a"; BLUE="#0b7bb8"; GREEN="#2e7d4f"; GRAY="#6b7c88"; RED="#b3261e"; TRAF="#2a6db0"; PURP="#6a3fa0"
COLS=(TRAF,GRAY,RED,GREEN,PURP)
defs="".join(f'<marker id="m{c[1:]}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>' for c in COLS)
def arrow(pts,color=TRAF,dash=None,w=2.2):
    d=f' stroke-dasharray="{dash}"' if dash else ""
    p=" ".join(f"{a},{b}" for a,b in pts)
    out.append(f'<polyline points="{p}" fill="none" stroke="{color}" stroke-width="{w}"{d} marker-end="url(#m{color[1:]})"/>')
text(30,48,"NexoAndes · U3 · Monitoreo, autoescalamiento y remediación automática",30,NAVY,"bold")
text(30,80,"Alumno a006 · curso c50 · X = 6 · recursos nuevos na-u3-c50-a006 · recursos heredados na-u2-c50-a006 · AWS us-east-1",17,"#3a5566")
# Columna izquierda: gestión
box(30,110,410,190,"Repositorio · NOLM3/nexoandes-iac",
    ["Root module + módulos network y portal_aws","Plantilla docente user_data_u3.sh.tpl (sin","modificar) + corrección de permisos del venv","habilitar_asg: despliegue en 2 etapas","PR #10 a #15 hacia main"],NAVY)
box(30,320,410,230,"Pipeline · GitHub Actions «Terraform U3»",
    ["Controles: fmt · validate · test (8) ·","TFLint · Checkov","Plan guardado → gate «produccion» → apply","build_ref = SHA del artefacto (94daaa192fc9)","Etapa 1: red, ALB, S3, LT, alarma, panel","Etapa 2: ASG y política de CPU"],NAVY)
box(30,570,410,140,"State y credenciales",
    ["S3 nexoandes-tfstate-… · clave u3/terraform.tfstate","Cifrado y bloqueo (use_lockfile)","Credenciales temporales del Learner Lab","como secrets del repositorio"],GRAY,tcolor="#4a5d6a")
box(30,730,410,150,"Operador · token del Portal",
    ["operator.json (token aleatorio de 43 caracteres)","cargado con aws s3 cp fuera del pipeline,","antes de la etapa 2; fuera de Git, Terraform,","ZIP y evidencias"],PURP)
arrow([(440,430),(478,430)],GRAY,"7,6")
text(446,418,"API",14,GRAY)
# AWS
rect(480,110,960,940,ORANGE,"#fdf5ee")
text(500,140,"AWS · us-east-1 · cuenta AWS Academy (Learner Lab)",20,ORANGE,"bold")
rect(560,155,440,46,TRAF,"#ffffff",rx=8)
text(780,184,"Internet: usuarios, operador y monitores (HTTP 80)",15,TRAF,"bold","middle")
rect(500,215,600,700,"#c98a52","#fffaf5",rx=10,sw=1.5)
text(516,240,"VPC 10.6.0.0/16 · subredes A 10.6.10.0/24 (1a) y B 10.6.20.0/24 (1b)",14,ORANGE,"bold")
arrow([(990,201),(990,253)],TRAF)
box(520,255,560,120,"ALB na-u2-c50-a006-alb · listener HTTP 80",
    ["Target group na-u2-c50-a006-tg · salud GET /health (200)","cada 10 s · 2 fallos = unhealthy · drenaje 30 s","SG del ALB: HTTP 80 · SG web: solo desde el ALB"],ORANGE,tsize=16,bsize=14)
arrow([(780,375),(780,405)],TRAF)
rect(520,405,560,330,GREEN,"#ffffff")
text(534,432,"ASG na-u3-c50-a006-asg · mín 2 · máx 4 · reserva 2",16,GREEN,"bold")
lines(534,456,["Salud ELB · gracia 300 s · calentamiento 300 s","desired_capacity en ignore_changes (lo ajusta la política)"],14)
for i,(t,s,d) in enumerate((("EC2 · subred A","capacidad base",None),("EC2 · subred B","capacidad base",None),("EC2 adicional","por demanda","7,5"))):
    x=540+i*178
    rect(x,500,166,92,"#e8730c","#fff3e6",dash=d,rx=6,sw=1.5)
    text(x+83,532,t,14,"#8a4a0b","bold","middle")
    text(x+83,554,"t3.micro · Ubuntu 24.04",13,"#5a4030","normal","middle")
    text(x+83,575,s,13,"#5a4030","normal","middle")
lines(534,620,["Launch Template na-u2-c50-a006-lt (versión 4)","AMI ami-014035e58e83d7505 · IMDSv2 · EBS gp3 cifrado","Monitoreo detallado (CPU cada 60 s) · LabInstanceProfile","User data base64gzip: plantilla + corrección del venv"],14)
rect(520,750,560,150,GRAY,"#f6f8f9",dash="7,5")
text(534,776,"Salida del bootstrap (sin NAT Gateway)",15,"#4a5d6a","bold")
lines(534,800,["IP pública + IGW + ruta 0.0.0.0/0","apt (repositorios Ubuntu) · PyPI (boto3 1.43.123)","APIs de AWS: S3, EC2, Auto Scaling, ELB, CloudWatch","Costo adicional: ninguno (no hay NAT Gateway)"],14)
# Servicios regionales
box(1120,215,300,330,"CloudWatch",
    ["Métrica de demanda:","AWS/EC2 CPUUtilization","Average por ASG · 60 s","Política target tracking 25 %","(alarmas de AWS: aumento","y reducción)","Alarma informativa","UnHealthyHostCount > 0","(sin acción)","Panel na-u3-c50-a006-panel"],BLUE,tsize=17,bsize=14)
box(1120,560,300,230,"S3 de coordinación",
    ["na-u3-c50-a006-control-<cuenta>","Prefijo na-u3-c50-a006/control/","operator.json · active.json","stop/ · done/ · events/","SSE AES256 · acceso público","bloqueado · creado con CLI","(SCP sobre object lock)"],PURP,tsize=17,bsize=14)
box(1120,805,300,135,"LabInstanceProfile",
    ["LabRole del Learner Lab: S3,","Describe de EC2, ASG y ELB,","GetMetricStatistics"],GRAY,tsize=17,bsize=14,tcolor="#4a5d6a")
arrow([(1082,530),(1118,530)],BLUE,"6,5")
arrow([(1118,470),(1082,470)],RED)
text(1100,462,"escala",12,RED,"bold","middle")
arrow([(1080,690),(1118,690)],PURP,"6,5")
arrow([(1000,375),(1000,403)],RED)
text(992,396,"reemplazo por salud ELB",13,RED,"bold","end")
# Columna derecha
box(1470,110,400,250,"Observador independiente",
    ["Runners de GitHub · workflow «Monitor U3»","HTTP: GET /api/check cada 2 s,","timeout 5 s, sin reintentos (CSV)","Controlador cada 30 s: capacidad,","instancias, destinos, actividades y CPU","Ramas monitor/e05-demanda y","monitor/e06-falla · 40 min cada una"],GREEN)
box(1470,380,400,230,"Operador · Portal en el navegador",
    ["Generar carga (2 procesos al 70 %, 300 s)","Detener carga · Iniciar falla controlada","(HTTP 503 en /health y /api/check)","Cerrar ensayo tras verificar","Token solo en memoria · POST con","X-Operator-Token · sin credenciales AWS"],PURP)
box(1470,630,400,170,"Azure · contexto heredado",
    ["Definición U2 conservada en el repositorio","como diseño conceptual (sin despliegue)","La U3 no modifica ese contexto ni sus","parámetros: no requiere verificación"],BLUE,fill="#f1f8fc",dash="10,7")
box(1470,820,400,220,"Resultados observados",
    ["Demanda: CPU 35,5 % > 25 % → ASG 2 → 3","(18:39:46 UTC) → 2 (18:56:28 UTC)","Falla: unhealthy en ~22 s → reemplazo a los","63 s → sustituta sana a los 2 min 10 s","Monitor HTTP: 0 fallos en demanda;","8 respuestas 503 en ~14 s durante la falla","Plan posterior: No changes"],GREEN)
arrow([(1470,160),(1002,178)],TRAF,"6,5")
arrow([(1470,470),(1440,470)],PURP)
arrow([(440,805),(465,805),(465,1000),(1110,1000),(1110,770),(1118,770)],PURP,"7,6")
# Leyenda
y=1090
out.append(f'<line x1="30" y1="{y}" x2="90" y2="{y}" stroke="{GRAY}" stroke-width="2.2" stroke-dasharray="7,6" marker-end="url(#m{GRAY[1:]})"/>'); text(100,y+5,"Gestión por API",15,"#3a5566")
out.append(f'<line x1="260" y1="{y}" x2="320" y2="{y}" stroke="{TRAF}" stroke-width="2.2" marker-end="url(#m{TRAF[1:]})"/>'); text(330,y+5,"Tráfico HTTP",15,"#3a5566")
out.append(f'<line x1="470" y1="{y}" x2="530" y2="{y}" stroke="{BLUE}" stroke-width="2.2" stroke-dasharray="6,5" marker-end="url(#m{TRAF[1:]})"/>'); text(540,y+5,"Métricas",15,"#3a5566")
out.append(f'<line x1="650" y1="{y}" x2="710" y2="{y}" stroke="{RED}" stroke-width="2.2" marker-end="url(#m{RED[1:]})"/>'); text(720,y+5,"Acción automática del controlador",15,"#3a5566")
out.append(f'<line x1="990" y1="{y}" x2="1050" y2="{y}" stroke="{PURP}" stroke-width="2.2" stroke-dasharray="6,5" marker-end="url(#m{PURP[1:]})"/>'); text(1060,y+5,"Coordinación y token",15,"#3a5566")
text(30,1130,"Fuente: código y evidencias del repositorio NOLM3/nexoandes-iac (main). Elaboración propia a partir de los anexos D1 a D3 de la evaluación.",13,GRAY)
svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs}</defs><rect width="100%" height="100%" fill="#ffffff"/>{"".join(out)}</svg>'
import sys; open(sys.argv[1] if len(sys.argv)>1 else "diagrama_u3.svg","w").write(svg)
