# Project Blueprint

## Overview

This is a Flutter application designed to display real-time sensor data from a Supabase backend. The application provides a visually engaging and professional user interface, focusing on the most current temperature and humidity readings. It uses circular gauges for an intuitive and modern data representation.

## Style, Design, and Features (Current Implementation)

*   **Framework:** Flutter
*   **Design Language:** Material Design 3
*   **Real-time Data:** The app uses a **Supabase Realtime stream** to listen for database changes. Any new sensor reading inserted into the `sensor_data` table is instantly reflected in the UI without needing a manual refresh.
*   **Data Visualization:**
    *   **Circular Gauges:** The core of the UI. It uses the `syncfusion_flutter_gauges` package to display the latest temperature and humidity values.
    *   Each gauge is a `SfRadialGauge` featuring:
        *   A `RangePointer` to visually indicate the value on the circular scale.
        *   A `NeedlePointer` for a classic dial look.
        *   An `AnnotationWidget` to display the precise numerical value (e.g., `25.5°C`) in the center of the gauge, making it easy to read at a glance.
*   **UI/UX:**
    *   The layout is clean and focused, presenting the two gauges prominently.
    *   It displays the timestamp of the last received update.
    *   A `StreamBuilder` manages the data flow, showing a loading indicator while waiting for the first data point and a user-friendly error message if the connection fails.
*   **Backend:** Supabase (PostgreSQL database with Realtime enabled).
*   **State Management:** `StreamBuilder` is used for reactive state management based on the data stream.

## Plan for Current Changes (Completed)

**Objective:** Display real-time temperature and humidity from Supabase using professional circular slide gauges.

**Steps Taken:**

1.  **Added Dependency:** The `syncfusion_flutter_gauges` package was added to the project using `flutter pub add`.
2.  **Switched to Real-time:**
    *   The data fetching logic in `SensorScreen` was completely refactored.
    *   The `Future` based `fetchSensorData` method was replaced with a `Stream` that subscribes to Supabase Realtime updates for the `sensor_data` table.
3.  **Implemented `StreamBuilder`:**
    *   A `StreamBuilder` now wraps the main UI. It listens to the Supabase stream and automatically rebuilds the interface with the latest data whenever a new event is received.
    *   It handles different connection states: `waiting` (shows a `CircularProgressIndicator`), `hasError` (shows an error message), and `hasData` (shows the gauges).
4.  **Designed Gauge Widgets:**
    *   Created a reusable `_buildGauge` method to generate the `SfRadialGauge` for both temperature and humidity, reducing code duplication.
    *   Configured the `RadialAxis` for each gauge with appropriate ranges (e.g., 0-50 for temperature, 0-100 for humidity).
    *   Styled the pointers and annotations to create a polished and professional look.
5.  **Updated UI Layout:**
    *   The previous `ListView` was removed in favor of a layout that prominently displays the two gauges for the latest readings.
    *   The `FloatingActionButton` and `RefreshIndicator` were removed as they are no longer needed with a real-time stream.
6.  **Updated Blueprint:** This `blueprint.md` file was updated to reflect the new architecture and features.
