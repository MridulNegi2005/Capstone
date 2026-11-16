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

N, SENT = 0, {}
SLOW = ("M109", "M190", "G28", "G29", "M400")

def framed(n, line):
    body = f"N{n} {line}"
    cs = 0
    for ch in body.encode():
        cs ^= ch
    return f"{body}*{cs}\n".encode()

def send(s, line, log=True):
    """Send one line with a line number and checksum. A garbled or lost line is
    sent again: the printer asks for it (Resend), or we re-send after a silence."""
    global N
    N += 1
    n = N
    SENT[n] = line
    SENT.pop(n - 200, None)
    s.write(framed(n, line))
    t0 = last = time.time()
    skip_ok, received = 0, False          # Marlin answers a rejected line with "Resend: k" and then "ok"
    while True:
        r = s.readline().decode(errors="replace").strip()
        if not r:
            quiet = time.time() - last
            if time.time() - t0 > 900:   # heating waits can be long, but not this long
                raise RuntimeError(f"no answer to: {line}")
            if quiet > 20 and not line.startswith(SLOW):
                print(f"   no answer for {quiet:.0f} s - sending line {n} again", flush=True)
                s.write(framed(n, line)); last = time.time()
            continue
        last = time.time()
        if r.startswith(("Resend:", "rs ")):
            k = int(r.replace("Resend:", "").replace("rs", "").strip().split()[0])
            if k > n:                     # our line arrived; only its reply was lost
                received = True
                continue
            print(f"   printer asked for line {k} again", flush=True)
            skip_ok += 1
            for j in range(k, n + 1):
                if j in SENT:
                    s.write(framed(j, SENT[j]))
            continue
        if r.startswith("ok"):
            if received:                  # the "ok" that follows the Resend for a line it already had
                return
            if skip_ok:
                skip_ok -= 1
                continue
            return
        if r.lower().startswith("error"):
            if any(w in r.lower() for w in ("checksum", "line number", "no line number", "no checksum")):
                continue                 # a Resend follows
            raise RuntimeError(f"printer error after '{line}': {r}")
        if log and not r.startswith(("echo:busy", "busy")):
            print("   printer:", r, flush=True)

def reset_numbers(s):
    global N
    s.write(b"M110 N0\n")
    t0 = time.time()
    while not s.readline().decode(errors="replace").strip().startswith("ok"):
        if time.time() - t0 > 15:
            raise RuntimeError("the printer did not answer; is it switched on?")
    N = 0
    SENT.clear()

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    probe = "--probe" in sys.argv
    port = next((a for a in args if a.upper().startswith("COM")), None) or find_port()
    s = open_port(port)
    print(f"connected on {port}", flush=True)
    reset_numbers(s)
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
