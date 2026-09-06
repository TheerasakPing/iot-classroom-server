#!/usr/bin/env python3
"""
สคริปต์ Python สำหรับจำลองการส่งข้อมูลจาก ESP32 ขึ้น InfluxDB 2.x
อ้างอิงโครงสร้างข้อมูลจากไฟล์ Pro8_DHT11_InfluxDB.ino
สำหรับนักศึกษา ID: 11111111
"""

import sys
import time
import random
import urllib.request
import urllib.error

# ==============================================================================
# กำหนดค่าการเชื่อมต่อ (Configuration)
# ==============================================================================
# สามารถเปลี่ยนเป็น IP เซิร์ฟเวอร์ เช่น "http://203.154.91.187:8086" หรือ "http://localhost:8086"
INFLUXDB_URL = "http://203.154.91.135:8086"
if len(sys.argv) > 1:
    INFLUXDB_URL = sys.argv[1].rstrip("/")

# ข้อมูลประจำตัวนักศึกษา ID: 11111111 (สร้างใหม่จากเซิร์ฟเวอร์ 203.154.91.135)
INFLUXDB_ORG = "11111111"
INFLUXDB_BUCKET = "student_02"
INFLUXDB_TOKEN = "LUnhhZRldxZQgOi7j2KauuvY353mHn05g2RgM2P22LZdY9NwzQ1KfKvuwu4K-QTTzUR1eSDODMCj5NKArmB9dg=="

# โครงสร้าง Measurement และ Tag/Field ตามไฟล์ Pro8_DHT11_InfluxDB.ino
MEASUREMENT = "DHT11"
DEVICE_TAG = "ESP32"

def send_data_point(temp_c: float, humi: float):
    """
    ส่งข้อมูล 1 จุดไปยัง InfluxDB v2 Write API ตามมาตรฐาน Line Protocol
    รูปแบบ: DHT11,device=ESP32 Temp=28.5,Humi=65.2
    """
    # สร้างข้อความ Line Protocol
    line_protocol = f"{MEASUREMENT},device={DEVICE_TAG} Temp={temp_c:.2f},Humi={humi:.2f}"
    
    # URL Endpoint สำหรับ Write ข้อมูลใน InfluxDB 2.x
    endpoint = f"{INFLUXDB_URL}/api/v2/write?org={INFLUXDB_ORG}&bucket={INFLUXDB_BUCKET}&precision=s"
    
    headers = {
        "Authorization": f"Token {INFLUXDB_TOKEN}",
        "Content-Type": "text/plain; charset=utf-8"
    }
    
    req = urllib.request.Request(
        url=endpoint,
        data=line_protocol.encode("utf-8"),
        headers=headers,
        method="POST"
    )
    
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            # InfluxDB จะตอบกลับด้วย HTTP 204 No Content เมื่อบันทึกสำเร็จ
            if response.status == 204:
                print(f"[SUCCESS] ส่งข้อมูลสำเร็จ -> Line Protocol: '{line_protocol}'")
                return True
            else:
                print(f"[STATUS] HTTP Code: {response.status}")
                return True
    except urllib.error.HTTPError as e:
        error_body = e.read().decode('utf-8')
        print(f"[ERROR] HTTP {e.code}: {e.reason}")
        print(f"        รายละเอียด: {error_body}")
        return False
    except Exception as e:
        print(f"[ERROR] Connection Failed: {e}")
        return False

def main():
    print("=" * 65)
    print(" 📡 ESP32 Simulator - InfluxDB Data Sender (Python)")
    print("=" * 65)
    print(f" 🌐 Target URL   : {INFLUXDB_URL}")
    print(f" 👤 Student Org  : {INFLUXDB_ORG}")
    print(f" 📦 Bucket       : {INFLUXDB_BUCKET}")
    print(f" 🔑 Token        : {INFLUXDB_TOKEN[:15]}...{INFLUXDB_TOKEN[-10:]}")
    print(f" 📊 Measurement  : {MEASUREMENT} (Fields: Temp, Humi)")
    print("=" * 65)
    print("กด Ctrl+C เพื่อหยุดการทำงาน\n")

    count = 1
    try:
        while True:
            # จำลองค่าอุณหภูมิ (24.0 - 35.0 °C) และความชื้น (45.0 - 85.0 %)
            temp_c = round(random.uniform(25.0, 34.0), 2)
            temp_f = round((temp_c * 1.8) + 32, 2)
            humi = round(random.uniform(50.0, 75.0), 2)
            
            print(f"[{count:03d}] อ่านค่าเซนเซอร์: Temp = {temp_c}°C ({temp_f}°F) | Humi = {humi}%")
            send_data_point(temp_c, humi)
            
            count += 1
            print("⏳ รอ 5 วินาที สำหรับการส่งรอบถัดไป...\n")
            time.sleep(5)
            
    except KeyboardInterrupt:
        print("\n[INFO] หยุดการทำงานเรียบร้อยแล้ว")

if __name__ == "__main__":
    main()
