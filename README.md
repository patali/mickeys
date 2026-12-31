<p align="center"><img src="docs/icon.png" width="96" alt="The Mic Keys icon: a Mic Air transmitter on a coral tile"></p>
<h1 align="center">Mic Keys</h1>

Turns the button on an Insta360 wireless microphone into keyboard shortcuts on Windows. Press it
once to start Windows voice typing, press it twice with a pause between for Enter, or bind each
gesture to any shortcut you like.

<p align="center"><img src="docs/screenshots/listening.png" width="480" alt="The Mic Keys window, listening to an Insta360 Mic Air"></p>

It is written in [Blood](https://github.com/anomalyco/blood) with Blood's `ui` toolkit, and is
modelled on [Vibe Mic 3](https://github.com/JosssphZhou/dji-vibe-mic), which does the same for
the DJI Mic 3 on macOS.

## Build and run

You need the Blood toolchain, LLVM (Clang 16 or newer with `lld-link`) and the Visual Studio
Build Tools with the C++ desktop workload and a Windows SDK.

```powershell
.\build.ps1
.\MicKeys.exe
```

`build.ps1` runs `blood check`, `blood test` and `blood build`. It also finds the Visual Studio
build tools when they are installed outside `Program Files`, which a plain `blood build` does not.

## Using it

Plug in the receiver and start the app. The panel at the top shows the transmitter of the
microphone that is connected, names it, and says whether the app is listening. The button of the
transmitter in the picture goes in with every press of the real one, and the line beside it says
what that press sent.

<p align="center"><img src="docs/models.png" width="720" alt="The app's drawings of the Mic Air, Mic Pro and Mic transmitters"></p>

These are the pictures the app draws for each model. Only the Mic Air has been tried with a real
device; see [Limits](#limits).

| Press the button | Default shortcut | What that does |
|---|---|---|
| Once | Win + H | Starts or stops Windows voice typing |
| Twice, a good second apart | Enter | Sends what you dictated |
| Three times, a good second apart | Ctrl + Z | Undoes. Switched off to start with |

The transmitter keeps a quick double press for itself: it switches the microphone's own mode and,
as far as a test showed, sends nothing to the PC. Presses with a pause between them do arrive, one
click each, so that is how the longer gestures are made. In testing two clicks never arrived
less than 0.8 s apart, so leave a good second between presses. Press sooner and the microphone
changes mode instead.

That leaves a choice, made with **Act on every press at once**:

- **Off**, the default: the app waits until the presses stop, then sends the one shortcut for that
  many presses. One press therefore acts only when the pause has run out, 1.5 s by default.
- **On**: every press acts as it arrives. The first sends the One press shortcut, a second within
  the pause sends the Two presses shortcut, and so on. Nothing waits, but two presses send both
  shortcuts. With the defaults that is Win + H and then Enter, which suits "stop dictating, then
  send".

- **Change a shortcut:** click it, then press the keys you want. Modifiers on their own work
  too: hold Ctrl and Win, then let go. Esc, or a click anywhere else, cancels.
- **Tap or Hold:** Tap presses and releases the shortcut. Hold keeps it pressed until you make
  the same press again, for dictation apps that listen while a key is held.
- **Switch a gesture off** with the switch on its row. With two and three presses off, one press
  acts at once, because there is nothing longer to wait for.
- **Pause between presses** is the longest gap that still joins presses into one gesture, from
  0.4 to 2.5 s.
- **Pause** gives the button back to Windows, where it raises the volume.

| Recording a shortcut | Just after two presses | Paused |
|---|---|---|
| <img src="docs/screenshots/recording.png" width="270" alt="The One press shortcut waiting for keys"> | <img src="docs/screenshots/gesture.png" width="270" alt="The window after two presses sent Enter"> | <img src="docs/screenshots/paused.png" width="270" alt="The window while paused"> |

Closing the window keeps the app running in the tray. Click the tray icon to open the window
again, or right-click it to pause or quit.

### Command line

| Flag | Effect |
|---|---|
| `--background` | Start with the window hidden, in the tray |
| `--log PATH` | Write a timestamped trace of button presses and sent shortcuts to `PATH` |

To start it with Windows, put a shortcut to `MicKeys.exe --background` in the folder that
opens when you run `shell:startup`.

Settings are saved to `%APPDATA%\MicKeys\settings.json`.

## How it works

The receiver is a USB device with an audio interface and a HID interface. Each press of the
transmitter button arrives as a HID Consumer Control "Volume Up" click, which Windows turns into a
Volume Up key press.

- The app reads the receiver's reports through Raw Input, so it knows a press came from the
  microphone and not from a keyboard.
- It registers Volume Up as a global hot key, which keeps the key away from Windows so the volume
  does not change.
- A Volume Up that has no press from the receiver behind it came from a real keyboard. The app
  hands that one back to Windows, so the keyboard's volume key keeps working.
- Presses that follow each other within the pause are counted as one gesture, and the bound
  shortcut is sent with `SendInput`.
- The receiver has three more HID channels: a telephony one and two vendor-defined ones. The app
  acts on none of them. With `--log`, whatever they send is written to the trace.

Nothing is written to the receiver, and no driver is installed.

## Limits

- Windows does not let a normal program send keys to a window that runs as administrator. The
  activity line says so when it happens. Running Mic Keys as administrator lifts the limit.
- A keyboard Volume Up pressed at the very moment of a button press can be taken for the button's
  own key and swallowed.
- If another program has already registered Volume Up as a hot key, the app still sends shortcuts,
  but the button changes the volume as well. The status line says when this is the case.
- Shortcut keys are named by their position on a US keyboard.
- Only the Mic Air has been tried. A receiver is recognised by the product name it gives over
  USB, so the Mic Pro and the Mic are named and pictured too, but what their receivers send for a
  press is not known. If it is not the Mic Air's Volume Up click, the app sees nothing, and says
  in its top panel that the model is untested. A trace made with `--log` shows what does arrive.
- The pictures of the transmitters are drawings made by this app, not Insta360's photographs,
  and they leave Insta360's name and logo off.

## Source layout

| File | Contents |
|---|---|
| `main.blood` | Start-up, the window's event loop, and the hand-off between threads |
| `app.blood` | The settings window: state, reactions, layout |
| `look.blood` | Colours, and the switch, slider, buttons and keycaps drawn with them |
| `art.blood` | Each transmitter's picture and the icon, drawn from code at any size |
| `model.blood` | The microphones the app tells apart, and how it names them |
| `engine.blood` | The input thread: Raw Input, the Volume Up hot key, sending shortcuts |
| `tray.blood` | The tray icon and its menu, on a thread of their own |
| `gesture.blood` | Counting presses into gestures of one, two and three |
| `shortcut.blood` | Shortcuts: parsing, naming, the keys to press |
| `record.blood` | Turning key presses in the window into a shortcut |
| `settings.blood` | What is saved, and the settings file |
| `win.blood` | The Win32 calls |
| `icon.blood` | Writes `assets/app.ico`: `blood run mickeys.icon.main` |
