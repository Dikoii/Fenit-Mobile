# Fenit - Chess Position Scanner

**Fenit** is a high-performance, iOS-native style chess scanner built with Flutter. It allows users to scan physical chessboards or diagrams, analyze the position, and get instant feedback on the best move.

## 🎨 Pro Graphite Aesthetic

The app is designed with a "Pro Graphite" philosophy, mimicking the premium feel of native iOS utility apps:
- **True Black** Dark Mode.
- **Glassmorphism** blur effects on control bars.
- **Haptic Feedback** for every interaction (heavy impact on capture).
- **Cupertino Transitions** (Slide-up modals, smooth navigation).
- **Native Camera Experience** (Crop-to-fill preview, reticle with corner brackets).

## ✨ Features

- **Dashboard**: A clean "Voice Memos" style home screen showing your recent scan history.
- **Smart Camera**: 
    - Full-screen scan mode.
    - Top-right Flash toggle (SafeArea respected).
    - iOS-style QR reticle.
- **Instant Analysis**: Simulates board analysis to produce a FEN string and "Best Move".
- **History**: Automatically saves every successful scan to local storage.
- **Review Board**: Interactive 2D chessboard to verify the scanned position.

## 🛠 Tech Stack

- **Framework**: Flutter (Dart)
- **State Management**: `setState` (kept simple for UI modularity)
- **Camera**: `camera` + `flutter_image_compress`
- **UI Components**: `cupertino_icons`, `flutter_chess_board`
- **Persistence**: `shared_preferences`
- **Networking**: `dio` (ready for backend integration)

## 🚀 Getting Started

### Prerequisites
- Flutter SDK installed.
- iOS Simulator or Physical iPhone (Recommended for Haptics/Camera).
- Android Emulator or Physical Device.

### Installation

1.  **Clone the repository**:
    ```bash
    git clone https://github.com/yourusername/fenit_mobile.git
    cd fenit_mobile
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Run the app**:
    ```bash
    flutter run
    ```

## 🔌 API Integration

Currently, the app acts in **"Mock Mode"** for demonstration purposes. To connect your real Python/AI backend:

1.  Open `lib/api_service.dart`.
2.  Update the `_baseUrl` variable:
    ```dart
    static final String _baseUrl = 'https://your-api.com/predict-fen';
    ```
3.  Uncomment the `_dio.post` call in `uploadAndAnalyze` and remove the mock delay.

## 📱 Screenshots

| Dashboard | Camera Scan | Analysis Result |
|:---------:|:-----------:|:---------------:|
| *(Add Screenshot)* | *(Add Screenshot)* | *(Add Screenshot)* |

---
*Built with ❤️ by Dicky Dharmasusanto*
