# Otso

A lightweight macOS menu bar app for voice-to-text transcription using on-device AI. Press a hotkey, speak, and your words are instantly transcribed and pasted.

## Features

- **On-device transcription** - Uses [WhisperKit](https://github.com/argmaxinc/WhisperKit) for fast, private speech recognition with no cloud dependency
- **Global hotkey** - Press `⌘⇧O` from anywhere to start/stop recording
- **Auto-paste** - Transcribed text is copied to clipboard and automatically pasted if you're in a text field
- **Multiple models** - Choose from Tiny (~75MB) to Large V3 (~3GB) based on your accuracy/speed needs
- **Multi-language** - Supports English and Polish
- **Menu bar app** - Runs quietly in the background with visual recording indicator
- **Launch at login** - Optional auto-start when you log in

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15+ and Swift 5.9+ (for building)
- Microphone access
- Accessibility access (for auto-paste functionality)

## Building

### Quick Build

Run the included build script:

```bash
./build-app.sh
```

This will:
1. Build the release version using Swift Package Manager
2. Create the `Otso.app` bundle with proper Info.plist
3. Ad-hoc sign the app for local use

### Manual Build

If you prefer to build manually:

```bash
# Build release version
swift build -c release

# The executable will be at:
# .build/release/Otso
```

### Development Build

For development with debug symbols:

```bash
swift build
```

## Installation

After building, copy the app to your Applications folder:

```bash
cp -r Otso.app /Applications/
```

## Setup

1. **Open the app** - Launch Otso from Applications or Spotlight
2. **Grant Microphone access** - Click "Allow" when prompted, or go to:
   - System Settings → Privacy & Security → Microphone → Enable Otso
3. **Grant Accessibility access** - Required for auto-paste functionality:
   - System Settings → Privacy & Security → Accessibility → Add and enable Otso
4. **Optional: Enable Launch at Login** - Click the menu bar icon → "Launch at Login"

## Usage

### Recording

1. Press `⌘⇧O` (Command + Shift + O) from any application
2. The menu bar icon changes to a red microphone indicating recording
3. Speak your text
4. Press `⌘⇧O` again to stop recording
5. Wait briefly for transcription (icon shows processing state)
6. Text is copied to clipboard and auto-pasted if you're in a text field

### Menu Bar Options

Click the menu bar icon to access:

- **Start/Stop Recording** - Alternative to the hotkey
- **Model** - Select transcription model:
  | Model | Size | Best For |
  |-------|------|----------|
  | Tiny | ~75MB | Quick drafts, low resource usage |
  | Base | ~145MB | Balanced for casual use |
  | Small | ~465MB | Good accuracy (default) |
  | Medium | ~1.5GB | Better accuracy |
  | Large V3 | ~3GB | Best accuracy |
  | Large V3 Turbo | ~1.6GB | Fast + accurate |
- **Language** - Select input language (English or Polish)
- **Permissions** - Quick access to system permission settings
- **Launch at Login** - Toggle auto-start
- **Quit Otso** - Exit the application

## How It Works

1. When you press the hotkey, Otso starts capturing audio from your microphone
2. A short pre-roll buffer captures audio from just before you pressed the key
3. When you stop recording, the audio is processed by the selected Whisper model
4. The transcribed text is copied to your clipboard
5. If your cursor is in a text input field, the text is automatically pasted

## Models

On first use of a model, WhisperKit downloads it from Hugging Face. Models are cached locally for future use.

| Model | Disk Size | Memory Usage | Speed | Accuracy |
|-------|-----------|--------------|-------|----------|
| Tiny | ~75MB | Low | Fastest | Basic |
| Base | ~145MB | Low | Fast | Good |
| Small | ~465MB | Medium | Moderate | Better |
| Medium | ~1.5GB | High | Slower | Great |
| Large V3 | ~3GB | Very High | Slowest | Best |
| Large V3 Turbo | ~1.6GB | High | Fast | Excellent |

**Recommendation**: Start with "Small" for a good balance. Use "Large V3 Turbo" if you need higher accuracy with reasonable speed.

## Troubleshooting

### App doesn't respond to hotkey
- Ensure Accessibility access is granted in System Settings
- Try restarting the app after granting permissions

### No transcription output
- Check that Microphone access is granted
- Ensure the model has finished loading (status shows "Ready")
- Speak clearly and at a moderate pace

### Model takes long to load
- First load downloads the model from the internet
- Larger models take longer to initialize
- Try a smaller model for faster startup

### Auto-paste not working
- Accessibility access is required for this feature
- Some applications may block programmatic paste

## Project Structure

```
otso/
├── Sources/Otso/
│   ├── OtsoApp.swift          # App entry point
│   ├── AppDelegate.swift      # Menu bar and UI management
│   ├── AppViewModel.swift     # Core app logic and state
│   ├── Models/
│   │   ├── AppState.swift     # Recording state enum
│   │   ├── WhisperModel.swift # Available Whisper models
│   │   └── Language.swift     # Supported languages
│   └── Services/
│       ├── AudioCaptureService.swift  # Microphone recording
│       ├── WhisperKitService.swift    # Speech-to-text
│       ├── HotkeyService.swift        # Global keyboard shortcut
│       ├── ClipboardService.swift     # Copy/paste operations
│       └── SoundService.swift         # Audio feedback
├── Package.swift              # Swift package manifest
├── build-app.sh              # Build script
└── README.md                 # This file
```

## Dependencies

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) - On-device speech recognition using OpenAI's Whisper models
- [HotKey](https://github.com/soffes/HotKey) - Global keyboard shortcut handling

## Built With

This project was built with [Claude Code](https://claude.ai/code).

## License

MIT License - see [LICENSE](LICENSE) for details.
