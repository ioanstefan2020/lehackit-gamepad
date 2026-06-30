#!/usr/bin/env python3
import sys
import json
from evdev import UInput, ecodes as e, AbsInfo

def scale_stick(val):
    if val < 0:
        return int(val * 32768)
    else:
        return int(val * 32767)

def main():
    capabilities = {
        e.EV_KEY: [
            e.BTN_A, e.BTN_B, e.BTN_X, e.BTN_Y,
            e.BTN_TL, e.BTN_TR,
            e.BTN_SELECT, e.BTN_START,
            e.BTN_THUMBL, e.BTN_THUMBR,
            e.BTN_MODE,
        ],
        e.EV_ABS: [
            (e.ABS_X, AbsInfo(value=0, min=-32768, max=32767, fuzz=0, flat=0, resolution=0)),
            (e.ABS_Y, AbsInfo(value=0, min=-32768, max=32767, fuzz=0, flat=0, resolution=0)),
            (e.ABS_RX, AbsInfo(value=0, min=-32768, max=32767, fuzz=0, flat=0, resolution=0)),
            (e.ABS_RY, AbsInfo(value=0, min=-32768, max=32767, fuzz=0, flat=0, resolution=0)),
            (e.ABS_Z, AbsInfo(value=0, min=0, max=255, fuzz=0, flat=0, resolution=0)),
            (e.ABS_RZ, AbsInfo(value=0, min=0, max=255, fuzz=0, flat=0, resolution=0)),
            (e.ABS_HAT0X, AbsInfo(value=0, min=-1, max=1, fuzz=0, flat=0, resolution=0)),
            (e.ABS_HAT0Y, AbsInfo(value=0, min=-1, max=1, fuzz=0, flat=0, resolution=0)),
        ]
    }

    try:
        ui = UInput(
            capabilities,
            name="Microsoft X-Box 360 pad",
            vendor=0x045e,
            product=0x028e,
            version=0x110,
            bustype=e.BUS_USB
        )
        print("READY", flush=True)
    except Exception as err:
        print(f"ERROR: {err}", file=sys.stderr, flush=True)
        sys.exit(1)

    btn_map = {
        'a': e.BTN_A,
        'b': e.BTN_B,
        'x': e.BTN_Y,
        'y': e.BTN_X,
        'leftShoulder': e.BTN_TL,
        'rightShoulder': e.BTN_TR,
        'back': e.BTN_SELECT,
        'start': e.BTN_START,
        'leftThumb': e.BTN_THUMBL,
        'rightThumb': e.BTN_THUMBR,
        'guide': e.BTN_MODE,
    }

    for line in sys.stdin:
        try:
            state = json.loads(line)
            
            # sticks
            # invert y coordinate for uinput
            ui.write(e.EV_ABS, e.ABS_X, scale_stick(state.get('lx', 0.0)))
            ui.write(e.EV_ABS, e.ABS_Y, scale_stick(-state.get('ly', 0.0)))
            ui.write(e.EV_ABS, e.ABS_RX, scale_stick(state.get('rx', 0.0)))
            ui.write(e.EV_ABS, e.ABS_RY, scale_stick(-state.get('ry', 0.0)))

            # triggers
            ui.write(e.EV_ABS, e.ABS_Z, int(state.get('leftTrigger', 0.0) * 255))
            ui.write(e.EV_ABS, e.ABS_RZ, int(state.get('rightTrigger', 0.0) * 255))

            # dpad
            dpad_x = (1 if state.get('dpadRight', False) else 0) - (1 if state.get('dpadLeft', False) else 0)
            dpad_y = (1 if state.get('dpadDown', False) else 0) - (1 if state.get('dpadUp', False) else 0)
            ui.write(e.EV_ABS, e.ABS_HAT0X, dpad_x)
            ui.write(e.EV_ABS, e.ABS_HAT0Y, dpad_y)

            # buttons
            for key, code in btn_map.items():
                ui.write(e.EV_KEY, code, 1 if state.get(key, False) else 0)

            ui.syn()
        except Exception as err:
            print(f"Error processing packet: {err}", file=sys.stderr, flush=True)

if __name__ == '__main__':
    main()
