# Project Findr: A-Z Comprehensive Report

This report provides a complete overview of the **Findr** project, documenting its evolution, technical architecture, and core features from inception to the current state.

---

## 🚀 1. Project Overview
**Findr** is a specialized mobile application designed for university campuses. Its primary mission is to solve the "lost and found" problem by connecting finders and owners in a secure, transparent, and efficient manner.

- **Primary Goal**: Facilitate the safe return of lost items within a trusted community.
- **Target Audience**: University students, faculty, and staff.
- **Core Value Proposition**: Security-first handover process and real-time campus-wide coordination.

---

## 🛠 2. Technical Stack
The application is built on modern, scalable technologies:

| Layer | Technology |
| :--- | :--- |
| **Frontend** | **Flutter (Dart)** - Cross-platform (iOS/Android/macOS) |
| **Backend** | **Firebase** (Auth, Firestore, Storage, Hosting) |
| **Logic** | **Firebase Cloud Functions (Node.js)** - Secure server-side processing |
| **AI/ML** | **Google ML Kit** - On-device Text Recognition (OCR) |
| **Maps** | **Google Maps API** - Precise location tagging |
| **State Management** | **Provider** - Reactive UI updates |

---

## ✨ 3. Core Feature Set

### 🔑 Secure Authentication
- **Campus Integration**: Tailored for institutional use with email/password authentication.
- **Privacy Controls**: "Join as Guest" mode for low-friction browsing.
- **Profile Management**: Instant updates for user metrics, profile photos, and trust scores.

### 📦 Item Management & Discovery
- **Post a Found Item**: Rich item descriptions, high-resolution photo uploads, and category organization.
- **Location Tagging**: Interactive map picker allows finders to drop a pin exactly where an item was found.
- **Smart Filtering**: Browse items by category (Electronics, IDs, Wallets, etc.) or search for specific keywords.

### 💬 Real-Time Communication
- **Modern Chat Interface**: Instant messaging between finders and claimants to coordinate handovers.
- **Privacy Features**: 
  - **Delete for Me**: Clears local chat history.
  - **Delete for Everyone**: Removes messages from the backend (atomic batch operations).
- **Unread Badges**: Real-time notifications of new messages on the navigation bar.

### 🔔 Smart Notifications
- **FCM Integration**: Real-time push notifications for all critical events.
- **Triggers**:
  - New item posts (topic-based).
  - Claim approvals/rejections.
  - New chat messages.
  - Handover status changes.

---

## 🛡 4. Advanced Security & Privacy
Security is the backbone of Findr. Unlike generic lost-and-found boards, Findr implements rigorous verification.

### 🔍 Sensitive Data Protection
Implemented to protect user privacy during the posting process:
- **ML Kit OCR**: The app automatically scans uploaded images for sensitive text (ID numbers, phone numbers, credit card details).
- **Auto-Blur**: Finders are prompted to blur sensitive information before the image is uploaded to public servers.

### 🔐 Multi-Step Guided Handover
A robust verification workflow enforced by Cloud Functions:
1. **Secure OTP**: A cryptographically secure 6-digit code is generated upon claim approval.
2. **Lockout Policy**: Maximum 3 failed OTP attempts before a claim is locked to prevent brute-forcing.
3. **Physical Verification**: The finder must confirm four checks in-app:
   - ✅ **OTP Correct**
   - ✅ **ID Card Matches Claim**
   - ✅ **Name Verification**
   - ✅ **Face-to-ID Verification**

---

## 🏗 5. System Architecture

### 📂 Directory Structure (`lib/`)
- `screens/`: UI implementation organized by feature (Auth, Chat, Items, Home).
- `services/`: Specialized logic handlers:
  - `FirestoreService`: Handles all database operations.
  - `SensitiveDataService`: Manages ML Kit OCR and image processing.
  - `NotificationService`: Handles FCM tokens and messaging logic.
- `models/`: Strongly-typed Dart classes for Items, Claims, Chats, and Users.

### ☁️ Backend Logic (`functions/`)
Sensitive logic is kept off the client to ensure integrity:
- `generateOTP`: Server-side random number generation.
- `confirmHandover`: Atomic updates to multiple collections to finalize a return.
- `FCM Triggers`: Automatically sends notifications when data changes in Firestore.

---

## 🎨 6. Branding & UX Evolution
The project underwent a significant identity transformation:
1. **Inception**: "Lovable App" (Generic Template).
2. **Phase 2**: "Swift Connect" (Early branding focused on connection).
3. **Current State**: **Findr** (Custom-built campus identity).
- **Polish**: High-performance splash screens, glassmorphic UI elements, and curated color palettes designed to feel premium and trustworthy.

---

## 📈 7. Project Status: Current State
As of April 17, 2026, the project is in a feature-complete state for core functionality:
- [x] **Full Auth & Profile System**
- [x] **ML-Powered OCR & Privacy Blurring**
- [x] **Real-time Chat with Deletion Options**
- [x] **Google Maps Picker & Display**
- [x] **Cloud Function-Enforced Handover (OTP/Admin)**
- [x] **Cross-platform Push Notifications**

### Current Work
- Finalizing performance optimizations for low-end devices.
- Refining the user feedback/rating system post-handover.

---
**Report compiled by Antigravity AI.**
