# Used Laptop Test Kit: ASUS ROG Strix G15 (G512LV)

**Listing specs:** i7‑10750H · RTX 2060 6 GB · 16 GB RAM · 1 TB SSD · 15.6" FHD 240 Hz · 66 Wh battery · "Electro Punk" colour.

Plan for **about 90 minutes** with the seller. Do the steps in order. Stop as soon as you hit a ❌ deal‑breaker.

---

## 0. Prepare at home (before you go)

1. Download this repo onto a **USB stick**: **Code → Download ZIP** (or `git clone https://github.com/AnkurKumarShukla/used-laptop-test-kit`).
2. Download the **portable / zip versions** of these tools onto the same USB stick (the seller may not have Wi‑Fi):
   | Tool | What it checks | Link |
   |---|---|---|
   | HWiNFO64 (portable) | temperatures, clocks, throttling, power | https://www.hwinfo.com/download/ |
   | CPU‑Z | CPU, RAM, motherboard | https://www.cpuid.com/softwares/cpu-z.html |
   | GPU‑Z | confirms a genuine RTX 2060 with 6 GB | https://www.techpowerup.com/gpuz/ |
   | CrystalDiskInfo (portable zip) | SSD health, hours, TBW | https://crystalmark.info/en/software/crystaldiskinfo/ |
   | CrystalDiskMark (portable zip) | SSD speed | https://crystalmark.info/en/software/crystaldiskmark/ |
   | Cinebench R23 | CPU stress + score | https://www.maxon.net/en/downloads/cinebench-r23-downloads |
   | FurMark 2 | GPU stress | https://geeks3d.com/furmark/downloads/ |
   | OCCT | combined CPU + GPU power stress | https://www.ocbase.com/download |
   | Unigine Superposition *(optional)* | GPU benchmark | https://benchmark.unigine.com/superposition |
   | 3DMark Time Spy *(optional, Steam)* | standard GPU score | https://store.steampowered.com/app/223850/3DMark/ |
3. Bring: a **phone hotspot**, a **USB pendrive** (to test the USB ports), **earphones with a mic** (3.5 mm), a **USB‑C device** (phone or cable), an **HDMI cable** if you can get a TV or monitor, and a **phone torch**.
4. If the laptop is online, `scripts\2-install-tools.ps1` installs all the tools through winget.

---

## 1. Physical inspection (10 min, laptop OFF)

| # | Check | How | Bad sign |
|---|---|---|---|
| 1.1 | **Serial number** | Flip it over and photograph the sticker (S/N and model **G512LV**). Later compare it with the BIOS serial in the report. | ❌ Sticker missing or different from the BIOS serial (stolen or board swapped) |
| 1.2 | **Warranty / origin** | Enter the S/N at https://www.asus.com/in/support/warranty-status-inquiry/ | Not an India unit (fine, but no service here) or a mismatched model |
| 1.3 | **Screws** | Look at the bottom screws with a torch | Stripped or missing screws mean it has been opened (ask why) |
| 1.4 | **Body** | Corners, palm rest, lid. Look for cracks and dents. | Cracks near the hinges ❌ |
| 1.5 | **Hinges** | Open and close it 10 times with one hand. The screen must stay at any angle. | Creaking, wobble, or a loose base (hinge‑mount breakage is common on G15s) |
| 1.6 | **Swollen battery** | Lay it on a flat table. Does it rock? Does the touchpad stick out? Is the bottom panel bulging? | ❌ Any bulge |
| 1.7 | **Charger** | It must be the original **ASUS 230 W (or 200 W) barrel** adapter, and its label must match | A 120 W or third‑party brick (the GPU will throttle and the battery drains while gaming) |
| 1.8 | **Ports** | Look inside them: 3× USB‑A, 1× USB‑C, HDMI, LAN, 3.5 mm, DC‑in | Bent pins, a loose DC jack |
| 1.9 | **Vents / fans** | Torch into the vents | Thick dust (needs a cleaning and repaste, about ₹800–1,500) |
| 1.10 | **Bill / box** | Ask for the invoice and box | No bill: negotiate harder and keep a written receipt of this sale with the seller's ID |

> ℹ️ The G512 has **no built‑in webcam**. That is normal; don't let anyone sell you a "camera issue" story either way.

---

## 2. Boot + BIOS (5 min)

1. Power on and press **F2** repeatedly to enter the BIOS.
   - It must open **without a password**. ❌ A BIOS password lock is a stolen or repair‑shop risk.
   - Note the **Serial Number** and **BIOS version** (normally G512LV.3xx).
   - Check that it detects the 16 GB of memory and the SSD.
2. Exit. Windows should boot within about 30 s.
3. Make sure the seller's **Microsoft account / PIN can be removed** and that **Find My Device** will be turned off. Otherwise the laptop could be remotely locked later.

---

## 3. Automatic report (5 min)

Plug in the charger. Copy the kit folder from the USB to the Desktop and **double‑click `RUN-ME.bat`**. Click **Yes** on the admin prompt.

You can also run it by hand in an admin PowerShell:

```powershell
cd $env:USERPROFILE\Desktop\used-laptop-test-kit
powershell -ExecutionPolicy Bypass -File .\scripts\1-system-report.ps1
```

It creates `report-<time>\REPORT.txt` and opens it. The **SUMMARY OF FLAGS** at the bottom lists every `[FAIL]` and `[WARN]`. The report checks:

- the model, **BIOS serial** (compare with the sticker) and BIOS version
- the CPU is really an **i7‑10750H with 6 cores / 12 threads**
- the GPU is really an **RTX 2060 with 6144 MB** (through `nvidia-smi`), the driver works, and the max refresh rate is **240 Hz**
- **RAM**: total GB, one stick or two (single channel costs FPS), and the speed
- **SSD**: size, health, **wear %, power‑on hours**, errors
- **Battery**: design vs full capacity, health %, **cycle count**, plus a full `battery-report.html`
- the display panel code (search it to confirm a 240 Hz panel)
- Windows activation and the OEM key in the BIOS, user accounts, BitLocker
- **crash history for 90 days**: WHEA hardware errors, blue screens, unexpected shutdowns, disk errors, GPU driver crashes
- Device Manager errors, Wi‑Fi and Bluetooth present, audio
- **mining software or remote‑access tools** installed

### Manual one‑liners (if you can't run the script)

Open **Command Prompt as admin**:

```bat
:: model + serial
wmic csproduct get name,identifyingnumber
wmic bios get serialnumber,smbiosbiosversion
:: CPU
wmic cpu get name,numberofcores,numberoflogicalprocessors
:: RAM sticks
wmic memorychip get devicelocator,capacity,speed,partnumber
:: disks
wmic diskdrive get model,size,status
:: GPU (real VRAM)
nvidia-smi --query-gpu=name,memory.total,driver_version,power.limit --format=csv
:: battery report -> open the html
powercfg /batteryreport /output "%USERPROFILE%\Desktop\battery.html"
:: Windows activation
slmgr /xv
:: DirectX full dump
dxdiag /t "%USERPROFILE%\Desktop\dxdiag.txt"
```

PowerShell (admin) for SSD health:

```powershell
Get-PhysicalDisk | Get-StorageReliabilityCounter | Select Wear,PowerOnHours,Temperature,ReadErrorsUncorrected,WriteErrorsUncorrected
```

> **About the seller's battery screenshot:** it shows full charge = design = 66,000 mWh at 76 cycles. That is possible but uncommon. **Generate your own report on the spot** (`powercfg /batteryreport`) and **trust the drain test in step 6 more** than any report.

---

## 4. Specs cross‑check with tools (5 min)

| Tool | Look at | Expected |
|---|---|---|
| **CPU‑Z → CPU** | Name / Cores / Threads | i7‑10750H, 6 / 12 |
| **CPU‑Z → Memory** | Channel # / DRAM freq | **Dual** channel, about 1466 MHz (= DDR4‑2933) |
| **GPU‑Z** | Name, Memory Size, Bus Interface, the "Lookup" button | RTX 2060 (Mobile), **6144 MB GDDR6**, PCIe x16. Lookup must match the TechPowerUp database. |
| **CrystalDiskInfo** | Health Status, Power On Hours, Total Host Writes | **Good** (see the table below for what the % means) |
| **Settings → Display → Advanced display** | Refresh rate | **240 Hz** must be in the list |

**CrystalDiskInfo interpretation**

| Health | Meaning |
|---|---|
| Good 90–100 % | ✅ fine |
| Good 70–89 % | ⚠️ ok, but it has been used a lot |
| Caution (yellow) | ❌ reallocated or pending sectors, or heavy wear. Budget about ₹5–6k for a new SSD. |
| Bad (red) | ❌ walk away, or deduct the cost of a new SSD |

Also run **CrystalDiskMark** (default 1 GiB test). A typical 1 TB NVMe in this laptop reaches **SEQ1M Q8T1 read about 1,500–3,500 MB/s**. Under 500 MB/s means a SATA SSD, a failing drive, or a cheap swapped part.

---

## 5. Stress tests + benchmarks (40 min): the most important part

**Setup for all tests:**
- Charger **plugged in** (on battery the scores drop 30–50 %).
- **Armoury Crate → Turbo** mode (or **Fn + F5** until it says Turbo). Run it again in **Performance** mode if you have time.
- Open **HWiNFO64 → Sensors‑only** and keep it on the side. Watch:
  - `CPU Package` temperature, `Core Clocks`, `CPU Package Power`
  - `Thermal Throttling` / `Power Limit Exceeded` = Yes/No
  - `GPU Temperature`, `GPU Hot Spot`, `GPU Power`, `GPU Clock`, `Performance Limit`
  - Fan RPM (both fans must spin up)
- Click the **clock icon** in HWiNFO to reset the min/max before each test.

### 5.1 CPU: Cinebench R23 (≈15 min)

1. Run **CPU (Single Core)** once and note the score.
2. Run **CPU (Multi Core)** once and note the score.
3. Then **File → Advanced benchmark → Minimum test duration: 10 minutes** and run **Multi Core** (the stability and thermal test).

| Result | ✅ Healthy (Turbo, plugged in) | ⚠️ Investigate | ❌ Bad |
|---|---|---|---|
| R23 Multi | **~7,000 – 8,500** | 5,500 – 7,000 (dust, old paste, Silent mode) | < 5,500 or the laptop crashes or shuts down |
| R23 Single | **~1,100 – 1,250** | 950 – 1,100 | < 950 |
| CPU package temp | 80 – 95 °C (normal for the 10750H) | 95 – 100 °C constantly with clocks dropping a lot | Hits 100 °C and clocks collapse below 2.5 GHz, or the laptop shuts off |
| All‑core clock under load | ~3.3 – 4.0 GHz | 2.8 – 3.3 GHz | < 2.8 GHz |

> Cinebench 2024 (if that's what you have): about 450–550 multi and 85–95 single. Use R23 for comparing with reviews.

**High temps but good clocks and score** = acceptable, and a ₹1,000 repaste/clean will help. **Low score + throttling** = take ₹3–5k off the price or walk away.

### 5.2 GPU: FurMark 2 (≈15 min)

1. Open FurMark → **1920×1080**, choose the **NVIDIA RTX 2060** as the device (not Intel UHD) → **Start** (or the *Stress test* button).
2. Run for **15 minutes**. Watch the screen closely.

| What | ✅ Good | ❌ Bad |
|---|---|---|
| Artifacts | none | coloured dots, flickering triangles, lines or checkerboard = **dying GPU/VRAM. Walk away.** |
| Crash / black screen / driver reset | none | any one of these ❌ |
| GPU temp | 70 – 85 °C | > 87 °C sustained (the GPU's limit is about 87 °C; it throttles) |
| GPU power (HWiNFO) | ~90 – 115 W (this model's RTX 2060 is about 115 W TGP incl. boost) | stuck at 60–80 W (wrong charger, or BIOS/vBIOS limited) |
| GPU clock | about 1,300 – 1,600 MHz steady | dropping under 1,000 MHz |

### 5.3 GPU benchmark score (optional, 5 min each)

- **3DMark Time Spy**: RTX 2060 laptop graphics score about **5,500 – 6,500**.
- **Unigine Superposition, 1080p Medium preset**: compare with the same laptop in YouTube or forum results. The point is a big gap (more than 20 % lower) = problem.

### 5.4 Combined CPU + GPU: OCCT (10 min)

OCCT → **Power** test (CPU + GPU at the same time) → **10 min**. This is the worst case for heat and the charger.
- ✅ Finishes with 0 errors, no shutdown.
- ❌ Shutdown or restart = a weak VRM, charger or battery, or a thermal problem.

Optional: OCCT **Memory** test, 10 min (or Windows Memory Diagnostic: `mdsched.exe` → restart now), **0 errors required**.

### 5.5 Real game (if one is installed, 5 min)

Play any game for 5 minutes. Check that the FPS is smooth, there are no stutters or crashes, and the keyboard area doesn't get painfully hot.

---

## 6. Battery drain test (15 min, run while doing step 7)

Unplug the charger, set brightness to 50 %, play a YouTube video, and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\3-battery-drain.ps1 -Minutes 15
```

- ✅ About **5–8 %** used in 15 min on light load (≈ 3–4 h runtime; this is a gaming laptop).
- ⚠️ 10–15 %: weak battery, or the dGPU is stuck active.
- ❌ The percentage jumps suddenly (for example 45 % → 15 %), or it shuts down above 5 %. The battery is bad even if the report says 100 %.

---

## 7. Manual checks (15 min)

| # | Test | How | Pass |
|---|---|---|---|
| 7.1 | **Screen** | Open `tests/screen-test.html` → F11 → click through the colours | No dead or stuck pixels, no major bleed, no flicker when you flex the lid |
| 7.2 | **240 Hz** | Last screen of the screen test (fps counter), or https://www.testufo.com | Shows about 240 fps / 240 Hz when plugged in |
| 7.3 | **Keyboard** | Open `tests/keyboard-test.html`, press every key until all are green | Every key works. Also test **Fn keys**: brightness, volume, mute, the RGB keyboard light (Fn+↑/↓), fan mode (Fn+F5), the Armoury Crate key |
| 7.4 | **Touchpad** | Use the touchpad area in the keyboard test | Click, right‑click, two‑finger scroll, no jumping |
| 7.5 | **RGB + light bar** | Armoury Crate → Aura | The keyboard RGB and the **front light bar** light up |
| 7.6 | **Speakers** | YouTube "stereo test" at 100 % | Both left and right, no crackle or buzz |
| 7.7 | **3.5 mm jack** | Earphones in: does the sound switch? Settings → Sound → Input, test the mic | Audio + mic work |
| 7.8 | **Internal mic** | Windows Voice Recorder | Records clearly |
| 7.9 | **USB‑A ×3** | Plug in your pendrive and open a file on each port | All detected |
| 7.10 | **USB‑C** | Phone or cable. On G512 models it supports data and DisplayPort | Detected |
| 7.11 | **HDMI** | Connect to a TV or monitor if available | Image + sound |
| 7.12 | **LAN** | If a cable is available | Connects |
| 7.13 | **Wi‑Fi + Bluetooth** | Connect to your hotspot (run `speedtest.net`); pair your phone or earbuds over Bluetooth | Both work, stable signal |
| 7.14 | **Charging** | Plug and unplug the charger; the LED and battery icon react; the charge % rises | Charges, no flickering on/off |
| 7.15 | **Fans** | During the stress test, both fans spin, without rattling or grinding | Smooth whoosh only |
| 7.16 | **Sleep / wake** | Close the lid for 30 s, open it | Wakes properly |
| 7.17 | **Shutdown / restart** | Restart once | Clean restart, no errors |

---

## 8. Decision + negotiation cheat‑sheet

**❌ Walk away if:** a BIOS password; a serial mismatch; a swollen battery; GPU artifacts or crashes; any shutdown during a stress test; RTX 2060 not detected; SSD "Bad"; a cracked hinge mount; a seller who refuses to let you run tests.

**Price deductions (approx. India, 2026):**

| Problem | Knock off |
|---|---|
| Battery health < 80 % or a bad drain test | ₹3,000 – 5,000 (replacement battery) |
| High temps, needs a repaste and fan clean | ₹1,000 – 1,500 |
| Single RAM stick (single channel) | ₹1,500 – 2,500 (cost of a matching stick) |
| SSD "Caution" or heavy wear | ₹5,000 – 6,000 |
| Non‑original or low‑watt charger | ₹2,000 – 3,000 |
| Dead keys, broken light bar, cosmetic damage | ₹1,000 – 3,000 |
| No bill / box | ₹2,000 – 4,000 |

> **On price:** a 2020 i7‑10750H + RTX 2060 machine is 6 years old in 2026, and **₹52,000 is on the high side** for it. Check current OLX/Cashify prices for "Strix G15 2060" in your city. Even if every test passes, use the age to negotiate.

**After buying:**
1. Get a signed or written receipt with the seller's name, phone and ID copy, the serial number, the date and the price.
2. The seller signs out of their Microsoft account; turn off **Find My Device**.
3. **Reset this PC → Remove everything** (or a fresh Windows install from a USB stick; it auto‑activates from the BIOS key).
4. Install the **MyASUS / Armoury Crate** drivers from https://www.asus.com/supportonly/G512LV/HelpDesk_Download/ and update the BIOS.

---

## Files

| File | Purpose |
|---|---|
| `RUN-ME.bat` | Double‑click: runs the report as admin and opens the screen + keyboard tests |
| `scripts/1-system-report.ps1` | Full hardware, health and crash‑history report with auto red flags |
| `scripts/2-install-tools.ps1` | Installs HWiNFO, CPU‑Z, GPU‑Z, CrystalDisk*, Cinebench R23, FurMark 2, OCCT, Superposition through winget |
| `scripts/3-battery-drain.ps1` | Real battery drain measurement |
| `tests/screen-test.html` | Dead pixels, backlight bleed, uniformity, refresh‑rate check (offline) |
| `tests/keyboard-test.html` | Every key + touchpad tester (offline) |
| `CHECKLIST.md` | One‑page tick list to use on the spot |

Benchmark ranges are typical figures for this CPU and GPU from public reviews. Expect ±10 % variation by mode, ambient temperature and drivers.
