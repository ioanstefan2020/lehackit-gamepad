# LeHackIT - Virtual Gamepad (Steam/Xbox)

Project made during the HackIT Hackathon! A mobile app that turns your phone into a Steam/Xbox gamepad controller for your Windows PC. Features standard touch buttons + speech commands (voice control).

## What it is
* Phone as a controller: Emulates an Xbox 360 controller on PC
* Game compatibility: Works with Steam and any PC games supporting XInput
* Voice control: Hold and release buttons using voice commands (e.g., "hold L1", "release L1")
* Touch UI: Analog joysticks, D-Pad, face buttons (A, B, X, Y), and menus

## How it works
* **Mobile Client:** Flutter app that reads user inputs and sends UDP JSON payloads to the PC over Wi-Fi
* **Windows Server:** TypeScript server that listens on UDP port `55555` and maps inputs to a virtual Xbox 360 device using the ViGEmBus driver

## Tech Stack
* **Client:** Flutter (Dart), Speech-to-Text
* **Server:** Node.js, TypeScript, ViGEmClient API, Protobuf, Multicast-DNS

## Requirements
* Windows PC (host)
* [ViGEmBus Driver](https://github.com/ViGEm/ViGEmBus/releases) installed on host Windows
* Local Wi-Fi network (phone and PC must be on the same network)

---

## How to use and start

### 1. Start the Server (on Windows PC)
1. Make sure [ViGEmBus Driver](https://github.com/ViGEm/ViGEmBus/releases) is installed.
2. Open terminal in the `server/` directory:
   ```bash
   cd server
   ```
3. Install dependencies:
   ```bash
   npm install
   ```
4. Build and start the server:
   ```bash
   npm run dev
   ```

### 2. Start the Mobile Client (on Android/iOS Phone)
1. Open terminal in the `mobile/` directory:
   ```bash
   cd mobile
   ```
2. Install packages:
   ```bash
   flutter pub get
   ```
3. Connect your phone via USB and run:
   ```bash
   flutter run
   ```
4. Once running:
   * Tap the **Wi-Fi icon** in the top-left corner.
   * Type in your Windows PC's local IP address and tap **Connect**.
   * Controller is ready to use! Test it in Steam or any game.

---

## Testing / Development on Linux or macOS
* Since ViGEmBus is Windows-only, compiling it on other systems will fail.
* To run tests or compile in development mode on Linux/macOS:
  1. Install dependencies ignoring platform scripts:
     ```bash
     cd server
     npm install --force --ignore-scripts
     ```
  2. Run the test suite:
     ```bash
     npm run test
     ```
  3. Start the dev server:
     ```bash
     npm run dev
     ```
     *(The server will run in "no-op mode"—it won't create a virtual device but will print all received mobile inputs to the terminal console).*
