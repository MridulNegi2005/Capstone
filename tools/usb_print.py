"""Print a G-code file over USB on a Marlin printer (Kobra 2 Neo) without an SD card.

  python tools/usb_print.py <file.gcode> [COMx]      stream a print
  python tools/usb_print.py --probe [COMx]           only connect and print the firmware info
  python tools/usb_print.py --stop [COMx]            heaters and fan off, motors released

While printing, any line written to printing/live_commands.txt is sent between two
print lines and the file is emptied, e.g. "M290 Z-0.05" lowers the nozzle 0.05 mm
during the first layer. "M500" then saves the new Z offset.

Sends one line at a time and waits for "ok". Keep the laptop awake and on mains power;
a lost connection stops the print. Ctrl+C turns the heaters off and stops.
"""
import sys, time, builtins, serial, serial.tools.list_ports as lp
from pathlib import Path
LIVE = Path(__file__).resolve().parents[1] / "printing/live_commands.txt"
LOG = open(Path(__file__).resolve().parents[1] / "printing/last_print.log", "a", encoding="utf-8")
_print = builtins.print
def print(*a, **k):
    _print(*a, **k)
    LOG.write(time.strftime("%H:%M:%S ") + " ".join(str(x) for x in a) + "\n"); LOG.flush()

def find_port():
    usb = [p for p in lp.comports() if "BTHENUM" not in p.hwid]
    if not usb:
        sys.exit("No USB printer found. Connect the USB-C cable and switch the printer on.")
    return usb[0].device

def open_port(port):
    s = serial.Serial(port, 115200, timeout=2)
    time.sleep(2.5)                      # the board resets when the port opens
    s.reset_input_buffer()
    return s

def send(s, line, log=True):
    s.write((line + "\n").encode())
    t0 = time.time()
    while True:
        r = s.readline().decode(errors="replace").strip()
        if not r:
            if time.time() - t0 > 900:   # heating waits can be long, but not this long
                raise RuntimeError(f"no answer to: {line}")
            continue
        if r.startswith("ok"):
            return
        if r.lower().startswith("error"):
            raise RuntimeError(f"printer error after '{line}': {r}")
        if log and not r.startswith(("echo:busy", "busy")):
            print("   printer:", r, flush=True)

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    probe = "--probe" in sys.argv
    port = next((a for a in args if a.upper().startswith("COM")), None) or find_port()
    s = open_port(port)
    print(f"connected on {port}", flush=True)
    if "--stop" in sys.argv:
        for c in ("M104 S0", "M140 S0", "M107", "M84"):
            send(s, c)
        print("heaters and fan off, motors released", flush=True)
        return
    send(s, "M115")
    if probe:
        return
    path = next(a for a in args if not a.upper().startswith("COM"))
    if sys.platform == "win32":                 # stay awake while this process runs
        import ctypes
        k = ctypes.windll.kernel32
        k.SetThreadExecutionState(0x80000000 | 0x00000001)
        h, mode = k.GetStdHandle(-10), ctypes.c_uint()
        if k.GetConsoleMode(h, ctypes.byref(mode)):   # a click in this window must not pause the print
            k.SetConsoleMode(h, (mode.value | 0x80) & ~0x40)
    lines = [l.split(";", 1)[0].strip() for l in open(path, encoding="utf-8", errors="replace")]
    lines = [l for l in lines if l]
    t0, last, baby = time.time(), -1, 0.0
    try:
        LIVE.write_text("")
        for i, l in enumerate(lines):
            send(s, l, log=l.startswith(("M109", "M190")))
            live = LIVE.read_text().strip() if LIVE.exists() else ""
            if live:
                LIVE.write_text("")
                for c in live.splitlines():
                    c = c.strip().upper()
                    if c.startswith("M290") and "Z" in c:       # babystep: never more than 0.30 mm down in one run
                        dz = float(c.split("Z")[1].split()[0])
                        if baby + dz < -0.30:
                            print(f"   live: REFUSED {c} - would lower the nozzle {-(baby + dz):.2f} mm in total (limit 0.30)", flush=True)
                            continue
                        baby += dz
                    print(f"   live: {c}   (total nozzle change this print: {baby:+.2f} mm)", flush=True)
                    send(s, c, log=True)
            pct = int(100 * (i + 1) / len(lines))
            if pct != last:
                last = pct
                el = time.time() - t0
                eta = el / (i + 1) * (len(lines) - i - 1)
                print(f"{pct:3d}%  line {i + 1}/{len(lines)}  elapsed {el / 60:5.1f} min  left ~{eta / 60:5.1f} min", flush=True)
        print("DONE", flush=True)
    except (serial.SerialException, RuntimeError, OSError) as e:
        print(f"STOPPED: {type(e).__name__}: {e}", flush=True)
        print("Run STOP_PRINTER.bat, or switch the printer off, if it is still hot.", flush=True)
    except KeyboardInterrupt:
        print("stopped by user - heaters off", flush=True)
        for c in ("M104 S0", "M140 S0", "M84"):
            s.write((c + "\n").encode())
    finally:
        s.close()

if __name__ == "__main__":
    main()
