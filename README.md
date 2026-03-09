# Reclaim

<p align="center">
  <img src="assets/logo.png" width="140" alt="Reclaim Logo">
</p>

<p align="center">
Interrupt unconscious scrolling. Reclaim your time.
</p>

---

## Overview

**Reclaim** is an Android application designed to interrupt mindless phone usage and bring awareness back to how you spend your time.

Most phone usage isn't intentional.  
It happens through small, unconscious actions — opening apps, scrolling for a few seconds, unlocking the phone repeatedly.

These moments feel small individually but accumulate into hours.

Reclaim detects this **behavioral drift** and introduces a moment of choice.

---

## Core Idea

When the app detects that you are drifting into unconscious usage, it interrupts with a simple prompt:

> You've been here for a while.

Instead of continuing the scroll automatically, you are given three options:

• Choose a small meaningful task  
• Snooze the interruption  
• Continue intentionally

The goal is **awareness, not restriction.**

---

## Philosophy

Reclaim intentionally avoids typical productivity mechanics.

No streaks.  
No points.  
No rewards.  
No analytics pressure.

Just:

- Awareness
- Intentional choice
- Reflection

---

## Features (V1)

- Mindless usage detection
- Full-screen interruption overlay
- Personal task list
- Random task suggestion
- Intentional usage mode
- Snooze system
- Post-task reflection
- Fully local data storage

No accounts.  
No cloud sync.  
No tracking.

---

## How It Works

Reclaim monitors phone usage patterns and looks for early signs of unconscious behavior:

- Extended time spent in distracting apps
- Multiple short unlock sessions within a short time window

When these patterns are detected, a **full-screen interruption** appears with randomly selected tasks from your personal task list.

After choosing a task, Reclaim later asks:

**Did you do it?**

If not, it simply reflects the moment back to you.

---

## Tech Stack

- **Flutter**
- Android **UsageStatsManager**
- Android **Overlay System**
- **SharedPreferences** for local storage

---

## Project Structure
lib/ │ ├── core/ ├── models/ ├── services/ ├── screens/ ├── widgets/ │ └── main.dart

---

## Permissions Used

Reclaim requires several Android permissions to detect usage patterns:

- Usage Access (`PACKAGE_USAGE_STATS`)
- Overlay Permission (`SYSTEM_ALERT_WINDOW`)
- Foreground Service
- Notification Permission

These are required to enable the interruption system.

---

## Status

Early development.

This project is currently focused on building the core **behavior interruption engine**.

---

## Contributing

This project is experimental and evolving.

Ideas, improvements, and feedback are welcome.

---

## License

MIT License
