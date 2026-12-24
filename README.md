# Khutwa · خطوة

*Khutwa means "step" in Arabic.*

Khutwa is an Android assistant for people who are blind or have low vision. It
uses the phone's camera to detect obstacles in the street, describes them out
loud, and can alert emergency contacts. It works in French, English and Arabic.

> **Status: in development.** Khutwa supports a white cane or a guide dog; it does
> not replace them. It misses obstacles, so never rely on it alone.

## What it does

- **Obstacle detection:** a custom YOLOv8n model recognises 24 types of street
  obstacle and says roughly where and how far they are.
- **Voice control:** open the camera, ask what is around, manage contacts or
  change settings by speaking.
- **Emergency alert (SOS):** triggered by voice, a long press, or three presses of
  volume-down while the app is open.
- **Text reading and traffic lights:** reads printed text and light colours.
- **Accessibility:** TalkBack support, high contrast, large buttons, vibration.

## How the emergency alert behaves

1. A countdown gives you time to cancel. **If you don't answer, the alert is sent**,
   because someone who is hurt may not be able to respond.
2. The app looks for your position for a few seconds. If GPS doesn't answer, it
   sends the last known position with its age, or says that none is available.
3. It texts all contacts at once and only says "sent" when Android confirms that
   the text left the phone. This doesn't prove that the contact read it.
4. It then calls the first contact.
5. If it was a mistake, say "false alarm" or tap the button on the main screen.
   After you confirm, everyone who was alerted gets a text saying you're safe.

**Practice mode** (in the settings, or say "practice") rehearses these steps without
texting or calling anyone. A real trigger during practice starts a real alert.

## Limits

- On 1,437 validation images the model reached 0.61 precision, 0.51 recall and
  0.53 mAP50. Recall is 0.89 for crosswalks but only 0.28 for people and 0.29 for
  curbs. Improving this is the next priority.
- Detection runs on the phone. The contact map needs internet, and speech
  recognition may too, depending on the phone.
- Detection and listening stop when the app leaves the screen. The app says so.
- Texts and calls need a SIM card, credit and signal.

## Run it

You need Flutter 3.19 or later, Java 17, the Android SDK and an Android phone
(Android 7 or later).

```bash
cd app
flutter pub get
flutter analyze lib test
flutter test
flutter run
```

## Code map

| Path | Contents |
|---|---|
| `app/lib/controller/` | Coordinates voice, camera, detection and SOS |
| `app/lib/services/` | Detection, location, texts, calls, speech, settings |
| `app/lib/screens/`, `widgets/` | Interface |
| `app/lib/constants/` | Labels in three languages, voice commands, model settings |
| `app/android/` | Texts, calls, volume-key trigger, foreground service |
| `app/assets/models/` | The detection model |

## Credits

Created by Imane Wakrim. Some of the original
code was written with two classmates. The detection model is trained from
Ultralytics YOLOv8n, which is licensed under AGPL-3.0.
