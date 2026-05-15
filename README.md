# Sunset Monitor

FiveM resource สำหรับแอดมินที่ต้องการดูผู้เล่นแบบ spectate และดู input keyboard/mouse ของผู้เล่นผ่าน NUI monitor

## Features

- Spectate ผู้เล่นแบบแยกโหมด โดยไม่เปิด input monitor
- Input capture อย่างเดียว โดยแสดง keyboard/mouse monitor ให้แอดมิน
- Spectate พร้อม input capture ในคำสั่งเดียว
- แสดง instructional button `Exit Spectate` ระหว่าง spectate
- รองรับ routing bucket: ย้ายแอดมินไป bucket ของ target ตอนเริ่ม spectate และคืน bucket เดิมตอนจบ
- ปิด state ให้อัตโนมัติเมื่อ target disconnect หรือ resource stop
- รองรับ integration events สำหรับเรียกเริ่ม/หยุด spectate จาก resource อื่น

## Installation

1. วางโฟลเดอร์ resource นี้ไว้ใน `resources`
2. เพิ่มใน `server.cfg`

```cfg
ensure sunset_monitor
```

3. ตั้งค่า admin identifiers ใน `config.server.lua`
4. Restart resource หรือ restart server

## Commands

ค่าเริ่มต้นของคำสั่งอยู่ใน `config.server.lua`

| Command | Description |
| --- | --- |
| `/spec {playerId}` | Spectate ผู้เล่นอย่างเดียว |
| `/inputcap {playerId}` | ดู input keyboard/mouse อย่างเดียว |
| `/specmon {playerId}` | Spectate พร้อมดู input keyboard/mouse |
| `/specoff` | หยุด spectate |
| `/inputcapoff` | หยุด input capture |
| `/monitoroff` | หยุดทั้ง spectate และ input capture |

## Integration Events

ใช้ event เหล่านี้จาก client/resource อื่นเมื่อต้องการเรียก spectate โดยไม่ผ่าน command

```lua
TriggerServerEvent('sunset_monitor:spectate:start', targetPlayerId)
TriggerServerEvent('sunset_monitor:spectate:end')
```

- `sunset_monitor:spectate:start` เริ่ม spectate ผู้เล่นตาม `targetPlayerId`
- `sunset_monitor:spectate:end` หยุด spectate และ monitor ของแอดมิน
- Event เหล่านี้ใช้ permission, target validation, routing bucket handling และ cleanup ชุดเดียวกับ command ปกติ

## Server Config

ตั้งค่าฝั่ง server ใน `config.server.lua`

```lua
Config.ServerDebug = true

Config.AdminIdentifiers = {
    'discord:123456789012345678',
    'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
}

Config.Commands = {
    spectate = 'spec',
    inputCapture = 'inputcap',
    spectateMonitor = 'specmon',
    spectateOff = 'specoff',
    inputCaptureOff = 'inputcapoff',
    monitorOff = 'monitoroff',
}
```

ถ้าต้องการเปลี่ยนชื่อคำสั่ง ให้เปลี่ยนเฉพาะค่าใน `Config.Commands` เช่น:

```lua
Config.Commands.spectate = 'adminspec'
```

หลังเปลี่ยน config ให้ restart resource เพื่อ register command ใหม่

## Shared/Client Config

ตั้งค่าทั่วไปใน `config.lua`

- `Config.Debug`: เปิด debug ทั่วไป
- `Config.InputDiagnostics`: เปิด log การส่ง input
- `Config.NotifyPrefix`: prefix ข้อความแจ้งเตือนใน chat
- `Config.BrowserKeys`: รายชื่อปุ่ม keyboard ที่ NUI จะ capture
- `Config.MouseButtons`: รายชื่อปุ่ม mouse ที่ NUI จะ capture

## Notes

- `/spec` ไม่แสดง keyboard/mouse monitor
- `/inputcap` แสดง monitor แต่ไม่เปลี่ยนกล้องหรือตำแหน่งแอดมิน
- `/specmon` เปิดทั้ง spectate และ input monitor
- ระหว่าง spectate จะแสดงปุ่ม `Exit Spectate`; ปุ่มนี้ใช้ control `194` และจะส่ง `TriggerServerEvent('sunset_monitor:spectate:end')`
- หาก target disconnect ระบบจะหยุด session ที่เกี่ยวข้องและแจ้งแอดมิน
- หาก resource stop ระบบจะสั่ง client ออกจาก spectate, ซ่อน monitor และปิด input capture

## Troubleshooting

- ใช้ command ไม่ได้: ตรวจว่า identifier ของแอดมินอยู่ใน `Config.AdminIdentifiers`
- UI monitor ไม่ขึ้น: ต้องใช้ `/inputcap` หรือ `/specmon`; `/spec` เป็น spectate อย่างเดียว
- เปลี่ยนชื่อ command แล้วใช้ไม่ได้: restart resource และตรวจว่า key ใน `Config.Commands` สะกดถูก
- Input ไม่อัปเดต: ตรวจ `Config.BrowserKeys`, `Config.MouseButtons` และเปิด `Config.InputDiagnostics`
- Spectate target ไม่ติด: ตรวจว่า target online และอยู่ในพื้นที่ที่ client สามารถ stream entity ได้
