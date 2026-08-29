FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
ENV INFLUX_ORG=iot-class
ENV INFLUX_BUCKET=students
ENV INFLUX_ADMIN_USER=admin
ENV INFLUX_ADMIN_PASSWORD=change-me-admin
ENV INFLUX_ADMIN_TOKEN=change-me-influx-admin-token
ENV GF_SECURITY_ADMIN_USER=admin
ENV GF_SECURITY_ADMIN_PASSWORD=change-me-grafana
RUN apt-get update && apt-get install -y ca-certificates curl wget gnupg openssl jq supervisor && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://repos.influxdata.com/influxdata-archive.key | gpg --dearmor -o /usr/share/keyrings/influxdata-archive.gpg
RUN echo 'deb [signed-by=/usr/share/keyrings/influxdata-archive.gpg] https://repos.influxdata.com/ubuntu stable main' > /etc/apt/sources.list.d/influxdata.list
RUN curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor -o /usr/share/keyrings/grafana.gpg
RUN echo 'deb [signed-by=/usr/share/keyrings/grafana.gpg] https://apt.grafana.com stable main' > /etc/apt/sources.list.d/grafana.list
RUN apt-get update && apt-get install -y influxdb2 grafana && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /opt/iot /data /etc/grafana/provisioning/datasources
RUN cat > /opt/iot/student_ids.txt <<'IDS'
99999999
11111111
66992003
66992005
66992007
66992008
66992009
66992011
66992012
66992013
66992014
66992015
66992016
66992017
66992018
66992019
66992020
66992022
66992023
66992025
66992026
66992027
66992029
66992030
66992031
IDS
RUN cat > /opt/iot/start.sh <<'STARTSH'
#!/bin/bash
set -euo pipefail
mkdir -p /data/influx /data/grafana /data/iot /var/lib/grafana

# Start InfluxDB in background
influxd --bolt-path /data/influx/influxd.bolt --engine-path /data/influx/engine --http-bind-address :8086 >/data/iot/influxd.log 2>&1 &

# Prepare Grafana config and start in background
cat > /etc/grafana/grafana.ini <<EOF
[server]
http_addr = 0.0.0.0
http_port = 3000
[security]
admin_user = $GF_SECURITY_ADMIN_USER
admin_password = $GF_SECURITY_ADMIN_PASSWORD
[database]
type = sqlite3
path = /data/grafana/grafana.db
EOF
/usr/sbin/grafana-server --homepath=/usr/share/grafana --config=/etc/grafana/grafana.ini >/data/iot/grafana.log 2>&1 &

# Wait for InfluxDB and Grafana to be ready
for i in $(seq 1 90); do curl -fsS http://127.0.0.1:8086/health >/dev/null 2>&1 && break; sleep 1; done
for i in $(seq 1 90); do curl -fsS http://127.0.0.1:3000/api/health >/dev/null 2>&1 && break; sleep 1; done

# InfluxDB Admin Setup
if ! curl -fsS -H "Authorization: Token $INFLUX_ADMIN_TOKEN" http://127.0.0.1:8086/api/v2/orgs >/dev/null 2>&1; then
  curl -fsS -X POST http://127.0.0.1:8086/api/v2/setup -H 'Content-Type: application/json' -d "{\"username\":\"$INFLUX_ADMIN_USER\",\"password\":\"$INFLUX_ADMIN_PASSWORD\",\"org\":\"$INFLUX_ORG\",\"bucket\":\"$INFLUX_BUCKET\",\"retentionPeriodSeconds\":0,\"token\":\"$INFLUX_ADMIN_TOKEN\"}" >/dev/null
fi
ORG_ID=$(curl -fsS http://127.0.0.1:8086/api/v2/orgs -H "Authorization: Token $INFLUX_ADMIN_TOKEN" | jq -r --arg o "$INFLUX_ORG" '.orgs[]|select(.name==$o)|.id' | head -1)

if [ ! -f /data/iot/student_credentials.tsv ]; then
  printf 'student_no\tstudent_id\tpassword\tinflux_bucket\tinflux_token\n' > /data/iot/student_credentials.tsv
  while IFS= read -r SID; do
    [ -z "$SID" ] && continue
    NO=$(grep -n -F "$SID" /opt/iot/student_ids.txt | cut -d: -f1); printf -v NN '%02d' "$NO"
    PASS="$SID"
    BUCKET="student_${NN}"
    
    # --- InfluxDB Setup (Isolated Org per Student) ---
    # 1. Create InfluxDB User
    USER_ID=$(influx user create -n "$SID" -p "$SID" -t "$INFLUX_ADMIN_TOKEN" --json 2>/dev/null | jq -r '.id' || true)
    
    if [ -n "$USER_ID" ] && [ "$USER_ID" != "null" ] && [ -n "$ORG_ID" ]; then
        # Remove student from default iot-class org to prevent permission errors
        curl -fsS -X DELETE -H "Authorization: Token $INFLUX_ADMIN_TOKEN" http://127.0.0.1:8086/api/v2/orgs/$ORG_ID/members/$USER_ID >/dev/null || true
    fi
    
    # 2. Create Student's Dedicated InfluxDB Organization
    ORG_RES=$(curl -fsS -X POST http://127.0.0.1:8086/api/v2/orgs -H "Authorization: Token $INFLUX_ADMIN_TOKEN" -H "Content-Type: application/json" -d "{\"name\":\"$SID\"}" || echo '{"id":""}')
    STU_ORG_ID=$(echo "$ORG_RES" | jq -r '.id' || echo "")
    
    TOK=""
    if [ -n "$STU_ORG_ID" ] && [ "$STU_ORG_ID" != "null" ] && [ -n "$USER_ID" ]; then
        # 3. Add Student as Owner of their Organization
        curl -fsS -X POST "http://127.0.0.1:8086/api/v2/orgs/$STU_ORG_ID/owners" -H "Authorization: Token $INFLUX_ADMIN_TOKEN" -H "Content-Type: application/json" -d "{\"id\":\"$USER_ID\"}" >/dev/null || true
        
        # 4. Create Initial Bucket in their Organization
        curl -fsS -X POST http://127.0.0.1:8086/api/v2/buckets -H "Authorization: Token $INFLUX_ADMIN_TOKEN" -H 'Content-Type: application/json' -d "{\"orgID\":\"$STU_ORG_ID\",\"name\":\"$BUCKET\",\"retentionRules\":[]}" >/dev/null || true
        BID=$(curl -fsS "http://127.0.0.1:8086/api/v2/buckets?orgID=$STU_ORG_ID&name=$BUCKET" -H "Authorization: Token $INFLUX_ADMIN_TOKEN" | jq -r '.buckets[0].id' || echo "")
        
        # 5. Create Bucket Token
        if [ -n "$BID" ] && [ "$BID" != "null" ]; then
            TOK=$(curl -fsS -X POST http://127.0.0.1:8086/api/v2/authorizations -H "Authorization: Token $INFLUX_ADMIN_TOKEN" -H 'Content-Type: application/json' -d "{\"orgID\":\"$STU_ORG_ID\",\"description\":\"student-$NN-bucket-token\",\"status\":\"active\",\"permissions\":[{\"action\":\"read\",\"resource\":{\"type\":\"buckets\",\"id\":\"$BID\",\"orgID\":\"$STU_ORG_ID\"}},{\"action\":\"write\",\"resource\":{\"type\":\"buckets\",\"id\":\"$BID\",\"orgID\":\"$STU_ORG_ID\"}}]}" | jq -r '.token' || echo "")
        fi
    fi

    # --- Grafana Setup (Isolated Org per Student) ---
    curl -fsS -X POST -H "Content-Type: application/json" -u "admin:$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/admin/users -d "{\"name\":\"$SID\", \"email\":\"$SID@iot.local\", \"login\":\"$SID\", \"password\":\"$SID\"}" >/dev/null || true
    
    # 1. Create Grafana Org for Student
    GF_ORG_RES=$(curl -fsS -X POST -H "Content-Type: application/json" -u "admin:$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/orgs -d "{\"name\":\"Org-$SID\"}" || echo '{"orgId":""}')
    GF_ORG_ID=$(echo "$GF_ORG_RES" | jq -r '.orgId' || echo "")
    
    if [ -n "$GF_ORG_ID" ] && [ "$GF_ORG_ID" != "null" ] && [ "$GF_ORG_ID" != "" ]; then
        # 2. Add user to their Org as Admin
        curl -fsS -X POST -H "Content-Type: application/json" -u "admin:$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/orgs/$GF_ORG_ID/users -d "{\"role\":\"Admin\", \"loginOrEmail\":\"$SID\"}" >/dev/null || true
        
        # 3. Get user ID
        GF_USER_ID=$(curl -fsS -X GET -H "Content-Type: application/json" -u "admin:$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/users/lookup?loginOrEmail=$SID | jq -r '.id' || echo "")
        
        # 4. Remove user from Main Org (Org ID 1)
        if [ -n "$GF_USER_ID" ] && [ "$GF_USER_ID" != "null" ] && [ "$GF_USER_ID" != "" ]; then
            curl -fsS -X DELETE -H "Content-Type: application/json" -u "admin:$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/orgs/1/users/$GF_USER_ID >/dev/null || true
        fi
        
        # (Automatic Data Source Provisioning Removed per user request)
    fi

    printf '%s\t%s\t%s\t%s\t%s\n' "$NN" "$SID" "$PASS" "$BUCKET" "$TOK" >> /data/iot/student_credentials.tsv
  done < /opt/iot/student_ids.txt
  chmod 600 /data/iot/student_credentials.tsv
  echo '=== GENERATED 25 STUDENT CREDENTIALS ==='
  cat /data/iot/student_credentials.tsv
  echo '=== END CREDENTIALS ==='
fi

# Wait for background processes to finish
wait -n
STARTSH
RUN chmod +x /opt/iot/start.sh
RUN cat > /etc/supervisor/conf.d/iot.conf <<'SUPERVISOR'
[supervisord]
nodaemon=true
[program:iot-stack]
command=/opt/iot/start.sh
autorestart=false
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
SUPERVISOR
EXPOSE 3000 8086
VOLUME ["/data"]
CMD ["/usr/bin/supervisord","-c","/etc/supervisor/supervisord.conf"]
