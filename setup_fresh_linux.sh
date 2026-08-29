#!/bin/bash
# ==============================================================================
# IoT Classroom Server - Complete Setup Script for Fresh Ubuntu/Debian Linux
# ==============================================================================
set -euo pipefail

# Ensure running as root or with sudo
if [ "$EUID" -ne 0 ]; then
  echo "[-] กรุณารันสคริปต์นี้ด้วยสิทธิ์ root หรือ sudo:"
  echo "    sudo bash $0"
  exit 1
fi

echo "=================================================================="
echo "   🚀 เริ่มต้นติดตั้งระบบ IoT Classroom Lab Server บน Linux ใหม่"
echo "=================================================================="

# 1. Update OS Packages
echo "[1/6] กำลังอัปเดตแพ็กเกจระบบปฏิบัติการ..."
apt-get update -y
apt-get install -y ca-certificates curl gnupg lsb-release jq ufw python3 python3-pip python3-pandas python3-openpyxl

# 2. Install Official Docker & Docker Compose
echo "[2/6] กำลังติดตั้ง Docker Engine และ Docker Compose..."
if ! command -v docker &>/dev/null; then
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg

    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

    apt-get update -y
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

systemctl enable --now docker

# 3. Setup Project Directory
TARGET_DIR="/opt/iot-lab-server"
echo "[3/6] กำลังเตรียมไดเรกทอรีโปรเจกต์ที่ $TARGET_DIR..."
mkdir -p "$TARGET_DIR"

# Copy or create files in target directory if running from cloned folder
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$SCRIPT_DIR" != "$TARGET_DIR" ] && [ -f "$SCRIPT_DIR/Dockerfile" ]; then
    cp -r "$SCRIPT_DIR/"* "$TARGET_DIR/"
fi

cd "$TARGET_DIR"

# 4. Open Firewall Ports
echo "[4/6] กำลังตั้งค่า Firewall (UFW)..."
ufw allow 22/tcp comment "SSH" || true
ufw allow 8086/tcp comment "InfluxDB" || true
ufw allow 3000/tcp comment "Grafana" || true
ufw --force enable || true

# 5. Build and Run Docker Container
echo "[5/6] กำลัง Build และ Start Docker Container..."
docker compose down -v 2>/dev/null || true
docker compose up --build -d

echo "[*] กำลังรอระบบเริ่มต้นและสร้างบัญชีนักศึกษา (ประมาณ 15-20 วินาที)..."
for i in $(seq 1 45); do
    if docker exec iot-classroom test -f /data/iot/student_credentials.tsv 2>/dev/null; then
        break
    fi
    sleep 1
done

# 6. Extract Credentials & Generate Excel
echo "[6/6] กำลังดึงรหัสผ่านและสร้างไฟล์ Excel..."
docker cp iot-classroom:/data/iot/student_credentials.tsv "$TARGET_DIR/student_credentials.tsv"

# Convert TSV to XLSX using Python
python3 -c "
import pandas as pd
df = pd.read_csv('$TARGET_DIR/student_credentials.tsv', sep='\t')
df.to_excel('$TARGET_DIR/student_credentials.xlsx', index=False)
" 2>/dev/null || true

# Detect Server IP
SERVER_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "=================================================================="
echo "   ✅ ติดตั้งระบบ IoT Classroom Server เสร็จสมบูรณ์พร้อมใช้งาน!"
echo "=================================================================="
echo " 🌐 ข้อมูลการเข้าใช้งานสำหรับผู้สอนและนักศึกษา:"
echo "    - IP Address เซิร์ฟเวอร์ : $SERVER_IP"
echo "    - Grafana Web UI       : http://$SERVER_IP:3000"
echo "    - InfluxDB Web UI      : http://$SERVER_IP:8086"
echo ""
echo " 📁 ไฟล์รหัสผ่านนักศึกษาทั้งหมด 25 คน:"
echo "    - ไฟล์ Excel (.xlsx)   : $TARGET_DIR/student_credentials.xlsx"
echo "    - ไฟล์ข้อความ (.tsv)    : $TARGET_DIR/student_credentials.tsv"
echo "=================================================================="
