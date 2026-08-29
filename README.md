# IoT Classroom Lab Server (ESP32 -> InfluxDB -> Grafana)

ระบบ IoT Lab Server แบบ **Multi-Tenant Isolated** สำหรับใช้ในการเรียนการสอนวิชาระบบสมองกลฝังตัวและอินเทอร์เน็ตของสรรพสิ่ง (IoT) รองรับนักศึกษา 25–30 คน โดยข้อมูลของนักศึกษาแต่ละคนจะถูกแยก Organization ขาดจากกัน 100%

```text
ESP32 (Sensors / DHT22)
          ↓ (HTTP POST / Line Protocol)
InfluxDB 2.x (Port 8086 / Individual Org & Bucket)
          ↓ (Flux Query)
Grafana 11.x (Port 3000 / Individual Org & Admin Dashboard)
```

---

## 🌟 จุดเด่นของระบบ (Key Features)

*   **100% Organization Isolation:** นักศึกษาแต่ละคนมี Organization และ Bucket ส่วนตัว ไม่สามารถมองเห็นหรือแก้ไขข้อมูลของเพื่อนในชั้นเรียนได้
*   **Full Admin Privileges:** นักศึกษาแต่ละคนได้รับสิทธิ์ Admin ใน Org ของตนเองบน Grafana สามารถสร้าง Data Source และ Dashboard ได้อย่างอิสระ
*   **Single-Container Deployment:** รันทั้ง InfluxDB 2.7, Grafana 11.x และ Supervisor รวมไว้ใน Docker Container เดียว ประหยัดทรัพยากรเซิร์ฟเวอร์
*   **Automated Credential Generation:** มีระบบ Generate รหัสผ่าน, Token และแปลงเป็นไฟล์ Excel (`student_credentials.xlsx`) ให้ทันที

---

## 📁 โครงสร้างโปรเจกต์ (Project Structure)

```text
.
├── Dockerfile                  # คอนฟิกระบบ InfluxDB + Grafana + Multi-Tenant Script
├── docker-compose.yml          # Compose ไฟล์สำหรับรัน Service
├── setup_fresh_linux.sh        # สคริปต์ติดตั้งระบบอัตโนมัติบนเครื่อง Linux ใหม่
├── student_credentials.xlsx    # ตารางรหัสผ่านและ Influx Token ประจำตัวนักศึกษา (Excel)
├── student_credentials.tsv     # ตารางรหัสผ่านและ Influx Token (TSV)
├── Pro8_DHT11_InfluxDB.ino     # โค้ดตัวอย่างเฟิร์มแวร์ ESP32 C++ (Arduino IDE)
├── IoT_Classroom_Manual.pdf    # เอกสารคู่มือปฏิบัติการฉบับสมบูรณ์ (7 หน้า A4 พอดี)
└── docs/                       # ไฟล์ต้นฉบับ HTML และภาพประกอบคู่มือ
```

---

## 🚀 วิธีการติดตั้งและเริ่มใช้งาน (Quick Start)

### วิธีที่ 1: รันผ่านสคริปต์อัตโนมัติบน Linux Server (Ubuntu/Debian)
```bash
git clone https://github.com/TheerasakPing/iot-classroom-server.git
cd iot-classroom-server
sudo bash setup_fresh_linux.sh
```

### วิธีที่ 2: รันผ่าน Docker Compose ด้วยตนเอง
```bash
# 1. Build และ Start คอนเทนเนอร์
docker compose up --build -d

# 2. รอ 15-20 วินาทีให้ระบบสร้างบัญชีและ Token เสร็จสิ้น
# 3. ดึงไฟล์รหัสผ่านนักศึกษาออกมาใช้งาน
docker cp iot-classroom:/data/iot/student_credentials.tsv ./student_credentials.tsv
```

---

## 🌐 พอร์ตและการเข้าใช้งาน (Endpoints)

*   **Grafana Dashboard:** `http://<SERVER_IP>:3000` *(Login ด้วยรหัสนักศึกษา)*
*   **InfluxDB Console:** `http://<SERVER_IP>:8086` *(Login ด้วยรหัสนักศึกษา)*

---

## 🔑 รูปแบบข้อมูลเข้าใช้งานของนักศึกษา

| รายการ | ค่าที่ใช้ |
|---|---|
| **Username** | รหัสนักศึกษา (เช่น `99999999`) |
| **Password** | รหัสนักศึกษา (เช่น `99999999`) |
| **InfluxDB Organization** | รหัสนักศึกษา |
| **Grafana Organization** | `Org-รหัสนักศึกษา` |
| **Default Bucket** | `student_01` .. `student_25` |

---

## 📄 เอกสารคู่มือปฏิบัติการ
สามารถเปิดดูหรือพิมพ์แจกนักศึกษาได้จากไฟล์:
👉 **`IoT_Classroom_Manual.pdf`**
