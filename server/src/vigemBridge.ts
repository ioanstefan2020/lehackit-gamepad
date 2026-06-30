import type { InputState } from "./types";
import { spawn, ChildProcess } from "node:child_process";
import path from "node:path";

let ClientCtor: any;

try {
  // load this lazily so we can run on non windows
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  ClientCtor = require("vigemclient");
} catch {
  ClientCtor = null;
}

export class ViGEmBridge {
  private client: any;
  private gamepad: any;
  private pythonProcess: ChildProcess | null = null;
  private connected = false;
  private updateCount = 0;
  private readonly debugRaw = process.env.DEBUG_VIGEM_RAW === "1";

  connect(): void {
    if (process.platform === "linux") {
      try {
        const scriptPath = path.resolve(__dirname, "..", "src", "uinput_bridge.py");
        this.pythonProcess = spawn("python3", [scriptPath]);
        
        this.pythonProcess.stdout?.on("data", (data) => {
          const msg = data.toString().trim();
          if (msg === "READY") {
            this.connected = true;
            console.info("[uinput] virtual Xbox controller connected (via Python evdev)");
          }
        });

        this.pythonProcess.stderr?.on("data", (data) => {
          console.error(`[uinput-bridge-stderr] ${data.toString().trim()}`);
        });

        this.pythonProcess.on("close", (code) => {
          console.warn(`[uinput-bridge] Python process closed with code ${code}`);
          this.connected = false;
          this.pythonProcess = null;
        });

        this.pythonProcess.on("error", (err) => {
          console.error("[uinput-bridge] Python spawn error", err);
          this.connected = false;
        });
      } catch (error) {
        this.connected = false;
        console.error("[uinput-bridge] Failed to spawn Linux bridge", error);
      }
      return;
    }

    if (!ClientCtor) {
      console.warn("==================================================");
      console.warn("[warning] vigemclient package is not compiled!");
      console.warn("running in no-op mode (no gamepad will be emulated).");
      console.warn("to fix this on windows, run: npm install");
      console.warn("==================================================");
      return;
    }

    try {
      this.client = new ClientCtor();
      this.client.connect();
      this.gamepad = this.client.createX360Controller();
      this.gamepad.updateMode = "manual";
      this.gamepad.connect();
      this.connected = true;
      console.info("[vigem] virtual Xbox controller connected");
    } catch (error) {
      this.connected = false;
      console.error("==================================================");
      console.error("[error] failed to connect to vigembus driver!");
      console.error("make sure vigembus driver is installed on windows.");
      console.error("download link: https://github.com/ViGEm/ViGEmBus/releases");
      console.error("==================================================");
    }
  }

  private clamp(value: number, min: number, max: number): number {
    return Math.min(max, Math.max(min, value));
  }

  updateInput(input: InputState): void {
    if (!this.connected) {
      return;
    }

    if (process.platform === "linux") {
      if (this.pythonProcess && this.pythonProcess.stdin && this.pythonProcess.stdin.writable) {
        try {
          this.pythonProcess.stdin.write(JSON.stringify(input) + "\n");
        } catch (error) {
          console.error("[uinput-bridge] failed to write to stdin", error);
        }
      }
      return;
    }

    if (!this.gamepad) {
      return;
    }

    try {
      // vigem wants normalized values
      if (this.gamepad.axis) {
        if (this.gamepad.axis.leftX) this.gamepad.axis.leftX.setValue(this.clamp(input.lx, -1, 1));
        if (this.gamepad.axis.leftY) this.gamepad.axis.leftY.setValue(this.clamp(input.ly, -1, 1));
        if (this.gamepad.axis.rightX) this.gamepad.axis.rightX.setValue(this.clamp(input.rx, -1, 1));
        if (this.gamepad.axis.rightY) this.gamepad.axis.rightY.setValue(this.clamp(input.ry, -1, 1));
        if (this.gamepad.axis.leftTrigger) this.gamepad.axis.leftTrigger.setValue(this.clamp(input.leftTrigger, 0, 1));
        if (this.gamepad.axis.rightTrigger) this.gamepad.axis.rightTrigger.setValue(this.clamp(input.rightTrigger, 0, 1));

        const dpadHorz = (input.dpadRight ? 1 : 0) + (input.dpadLeft ? -1 : 0);
        const dpadVert = (input.dpadUp ? 1 : 0) + (input.dpadDown ? -1 : 0);
        if (this.gamepad.axis.dpadHorz) this.gamepad.axis.dpadHorz.setValue(dpadHorz);
        if (this.gamepad.axis.dpadVert) this.gamepad.axis.dpadVert.setValue(dpadVert);
      }

      if (this.gamepad.button) {
        if (this.gamepad.button.A) this.gamepad.button.A.setValue(input.a);
        if (this.gamepad.button.B) this.gamepad.button.B.setValue(input.b);
        if (this.gamepad.button.X) this.gamepad.button.X.setValue(input.x);
        if (this.gamepad.button.Y) this.gamepad.button.Y.setValue(input.y);
        if (this.gamepad.button.START) this.gamepad.button.START.setValue(input.start);
        if (this.gamepad.button.BACK) this.gamepad.button.BACK.setValue(input.back);
        if (this.gamepad.button.LEFT_SHOULDER) this.gamepad.button.LEFT_SHOULDER.setValue(input.leftShoulder);
        if (this.gamepad.button.RIGHT_SHOULDER) this.gamepad.button.RIGHT_SHOULDER.setValue(input.rightShoulder);
        if (this.gamepad.button.LEFT_THUMB) this.gamepad.button.LEFT_THUMB.setValue(input.leftThumb);
        if (this.gamepad.button.RIGHT_THUMB) this.gamepad.button.RIGHT_THUMB.setValue(input.rightThumb);
        if (this.gamepad.button.GUIDE) this.gamepad.button.GUIDE.setValue(input.guide);
      }

      if (this.debugRaw) {
        this.updateCount += 1;
        if (this.updateCount % 20 === 0) {
          const lxRaw = this.gamepad.axis?.leftX?.valueRaw;
          const lyRaw = this.gamepad.axis?.leftY?.valueRaw;
          const rxRaw = this.gamepad.axis?.rightX?.valueRaw;
          const ryRaw = this.gamepad.axis?.rightY?.valueRaw;
          const ltRaw = this.gamepad.axis?.leftTrigger?.valueRaw;
          const rtRaw = this.gamepad.axis?.rightTrigger?.valueRaw;
          const dpadHRaw = this.gamepad.axis?.dpadHorz?.valueRaw;
          const dpadVRaw = this.gamepad.axis?.dpadVert?.valueRaw;
          console.info(
            `[vigem-raw] lx=${lxRaw} ly=${lyRaw} rx=${rxRaw} ry=${ryRaw} lt=${ltRaw} rt=${rtRaw} dpad=(${dpadHRaw},${dpadVRaw})`
          );
        }
      }

      this.gamepad.update();
    } catch (error) {
      console.error("[vigem] input update failed", error);
    }
  }

  disconnect(): void {
    try {
      if (process.platform === "linux") {
        if (this.pythonProcess) {
          this.pythonProcess.stdin?.end();
          this.pythonProcess.kill();
          this.pythonProcess = null;
        }
        return;
      }

      if (this.gamepad) {
        this.gamepad.disconnect();
      }
      if (this.client && typeof this.client.disconnect === "function") {
        this.client.disconnect();
      }
    } catch (error) {
      console.error("[vigem] disconnect failed", error);
    } finally {
      this.connected = false;
    }
  }
}
