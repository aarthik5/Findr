# Findr — Campus Lost & Found App

## Project Overview
**Findr** is a specialized mobile application designed for university campuses to facilitate the recovery of lost items. It connects "Finders" (people who find lost items) with "Claimants" (owners looking for their items) through a secure, real-time platform.

---

## Technical Stack
- **Framework**: Flutter (Dart) — Cross-platform mobile development (iOS/Android).
- **Backend**: Firebase 
  - **Authentication**: Email/Password + Campus ID verification.
  - **Firestore**: NoSQL real-time database for items, claims, and chats.
  - **Cloud Storage**: Hosting for item images and user profile photos.
  - **Cloud Functions**: Node.js/JavaScript functions for secure OTP logic and handover verification.
  - **Cloud Messaging (FCM)**: Real-time push notifications.
- **Maps**: Google Maps Flutter for precise item location tagging/picking.
- **State Management**: Provider (ChangeNotifier) for clean, reactive UI updates.

---

## Core Features & Implementation

### 1. Secure Authentication
- **Campus Registration**: Built to restrict access to campus members.
- **Auth Service**: Centralized `AuthService` handles registration, login, and sign-out logic using `firebase_auth`.

### 2. Item Management
- **Posting Items**: Users can post "Found" items with details (category, description, image, location).
- **Location Tagging**: Integrated `google_maps_flutter` and `geolocator` to allow finders to mark the exact spot where an item was found.
- **Categorization**: Items are organized by categories (Electronics, Wallets, IDs, etc.) for easy searching.

### 3. Smart Claim System
- **Claim Request**: Owners can submit a claim for a found item including a description of why they believe it's theirs.
- **Approval Workflow**: Finders review claims and can either Approve or Reject them.
- **Fraud Prevention**: Users can report suspicious items or claims directly to the system.

### 4. Guided Handover (Security First)
*This is the most critical part of the Findr implementation.*
- **OTP Generation**: When a claim is approved, a Cloud Function (`generateOTP`) generates a cryptographically secure 6-digit code.
- **Verification Checklist**: To ensure the item reaches the correct owner, the Finder must verify:
    1. **OTP Code Match** (Entered by the finder, provided by the claimant).
    2. **Physical ID Card Verification**.
    3. **Name Match** (on ID vs. Claim).
    4. **Face Match** (person vs. ID photo).
- **Handover Confirmation**: The Cloud Function `confirmHandover` enforces that ALL 4 checks must pass before the item status is updated to `returned`.

### 5. Real-Time Communication
- **Chat System**: A full-featured chat service (`FirestoreService`) allowing finders and claimants to coordinate meetings.
- **Privacy Features**:
    - **Delete for Me**: Hides messages locally.
    - **Delete for Everyone**: Permanently removes messages from Firestore.
- **Unread Indicators**: Visual badges to notify users of new messages.

### 6. Push Notifications
- **Messaging Service**: Integrated `firebase_messaging` to send alerts for:
    - New Claim requests.
    - Claim approvals/rejections.
    - New Chat messages.
    - Handover status updates.

### 7. Trust & Safety
- **Rating System**: After a successful handover, users can rate each other (1-5 stars) with optional feedback.
- **Aggregate Scores**: Users have a profile rating that builds trust within the campus community.
- **Limited Attempts**: OTP verification allows only 3 attempts before locking the claim, preventing brute-force guesses.

---

## How it was Implemented (Architecture)

### Services Layer (`/lib/services`)
- **`FirestoreService`**: The "brain" of data operations. Handles complex queries, batch updates for chat deletions, and data streams for real-time UI.
- **`NotificationService`**: Manages FCM tokens and push notification listeners.
- **`StorageService`**: Handles compressed image uploads to Firebase Storage.

### Data Models (`/lib/models`)
Clean, strongly-typed Dart classes for every entity:
- `ItemModel`: ID, Title, Description, Image, GeoPoint, Category, FinderID, Status.
- `ClaimModel`: ClaimantID, ItemID, Status, OTP Hash, Verification Flags.
- `ChatModel`: Participants, Last Message, Unread Count.
- `UserModel`: Profile metrics (Rating, Total Returns).

### Backend Logic (`/functions/index.js`)
Server-side code (Node.js) used to keep the most sensitive logic away from the client:
- **`generateOTP`**: Secure generation and hashing.
- **`verifyOTP`**: Attempt tracking and lockout logic.
- **`confirmHandover`**: Atomic update of item and claim states.

---

## Branding History
Originally started as a generic template ("Lovable App"), then evolved through "Swift Connect", and finally matured into the custom-built **Findr** brand with a dedicated logo and campus-centric identity.

---
*Documentation generated on March 27, 2026.*
