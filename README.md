# lehackit virtual gamepad

turns phone into xbox 360 controller for pc games and steam

## how it works
- mobile app (flutter) reads screen touch and joysticks
- sends input states via udp packets over wifi to server
- server receives udp packets
  - on windows: server uses vigemclient to simulate virtual xbox controller
  - on linux: server spawns python uinput script to create virtual gamepad

## how to run on windows

### 1. install vigembus driver
you MUST install the vigembus driver first or windows wont recognize virtual controllers.
download it here: [vigembus releases](https://github.com/ViGEm/ViGEmBus/releases)

### 2. run the server
open server folder and run:
```bash
cd server
npm install
npm run dev
```
*important: do not run npm install with --ignore-scripts on windows or the native vigem library wont compile and it will run in no-op mode*

---

## how to run on linux

### 1. load uinput module
you need uinput kernel module:
```bash
sudo modprobe uinput
```

### 2. install python evdev
the server uses python bridge to map inputs on linux:
```bash
pip install evdev
```

### 3. run the server
run npm install ignoring native scripts (since vigem is windows only):
```bash
cd server
npm install --ignore-scripts
npm run dev
```

---

## how to run the phone client (android)

### 1. connect and install
make sure developer options and usb debugging are enabled on your phone. plug it in and run:
```bash
cd mobile
docker compose run --rm flutter-env flutter run
```

### 2. connect to server
once running tap wifi icon in top left. it will auto scan the network and display running servers. tap on your computer name to connect automatically.
