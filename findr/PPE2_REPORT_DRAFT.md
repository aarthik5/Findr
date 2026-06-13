# FINDR : A MOBILE BASED LOST AND FOUND MANAGEMENT SYSTEM WITH OTP-BASED VERIFICATION

## Major Project
## Project Progress Evaluation - II Report

### Submitted by
**AARTHIK K**  
Mr. / Ms. ……………………………………………………………………  
(USN: **NNM24MC003**)  

### To
**Nitte (Deemed to be University)**  
(Estd. under Section 3, UGC Act 1956)  
(Placed under Category ‘A’ by MHRD, Govt. of India; Accredited as ‘A+’ Grade University by NAAC)  

In partial fulfilment of the requirements for the award of  
**MASTER OF COMPUTER APPLICATIONS**  

**DEPARTMENT OF MASTER OF COMPUTER APPLICATIONS**  
NMAM INSTITUTE OF TECHNOLOGY, NITTE  

**April 2026**

---

# FINDR : A MOBILE BASED LOST AND FOUND MANAGEMENT SYSTEM WITH OTP-BASED VERIFICATION

## Major Project
## Project Progress Evaluation - II Report

### Submitted by
**AARTHIK K**  
Mr. / Ms. ……………………………………………………………………  
(USN: **NNM24MC003**)  

### Under the Guidance of
**MR. SUDHEENDRA**  
Mr. / Ms. ……………………………………………………………………………………………  

### Co-Guidance
**DR. MAMATHA BALIPA**  
Mr. / Ms. ……………………………………………………………………………………………  

### To
**Nitte (Deemed to be University)**  
(Estd. under Section 3, UGC Act 1956)  
(Placed under Category ‘A’ by MHRD, Govt. of India; Accredited as ‘A+’ Grade University by NAAC)  

In partial fulfilment of the requirements for the award of  
**MASTER OF COMPUTER APPLICATIONS**  

**DEPARTMENT OF MASTER OF COMPUTER APPLICATIONS**  
NMAM INSTITUTE OF TECHNOLOGY, NITTE  

**April 2026**

---

# CERTIFICATE (Internal)

## Department of Master of Computer Applications

This is to certify that the Progress Evaluation - II of the Major Project Work titled  
“**Findr : A Mobile-Based Lost And Found Management System with OTP-Based Verification**”  
is a bonafide research work carried out by **MR. AARTHIK K**, **NNM24MC003** under the guidance of **MR. SUDHEENDRA** and co-guidance of **DR. MAMATHA BALIPA** in the Department of MCA, NMAM Institute of Technology, Nitte.

The same is being submitted to the Nitte (Deemed to be University) in partial fulfillment of the requirements for the award of Master of Computer Applications.


**DR. MAMATHA BALIPA**  
Professor and Head, Department of MCA  
NMAM Institute of Technology, Nitte  

**MR. SUDHEENDRA**  
Project Manager  
Softionik Solution (OPC) Private Limited, Mangalore  

**Head of the Institution**

### Major Project: Project Progress Evaluation - II

Name of the Examiners | Signature with Date
---|---
1. _______________________________ | ________________________________
2. _______________________________ | ________________________________

---

# CERTIFICATE (Industry / Organization)

*(On the Letter Head of Industry / Organization)*

This is to certify that the Progress Evaluation - II of the Major Project Work titled  
“**Findr : A Mobile-Based Lost And Found Management System with OTP-Based Verification**”  
is a bonafide research work carried out by **MR. AARTHIK K**, **NNM24MC003** under the guidance of **MR. SUDHEENDRA** and co-guidance of **DR. MAMATHA BALIPA** in our Institution / Industry.

The same is being submitted to the Nitte (Deemed to be University) in partial fulfillment of the requirements for the award of Master of Computer Applications.

Name & Signature of the Guide(s) | Name & Signature of the Head of Organization
---|---
_______________________________ | ________________________________
_______________________________ | ________________________________

---

# ACKNOWLEDGEMENT

It gives me great pleasure to express my sincere gratitude to everyone who supported and guided me in the successful completion of my major project titled “**Findr: A Mobile-Based Lost and Found Management System with OTP-Based Verification**”.

I would like to express my sincere thanks to **Dr. Niranjan N. Chiplunkar**, Principal of NMAMIT, Nitte, for providing me the opportunity to undertake this project as a part of my academic curriculum.

I also extend my appreciation to the **Placement and Internship Department** of NMAMIT, Nitte, for facilitating valuable opportunities and support during the course of this project.

My heartfelt gratitude goes to **Dr. Mamatha Balipa**, Professor and Head of the Department of MCA, NMAMIT, Nitte, for her constant encouragement, motivation, and support throughout the duration of this project.

I would like to express my sincere thanks to **Dr. Mamatha Balipa**, Professor and Head, Department of MCA, NMAMIT, Nitte, my internal project guide, for her continuous guidance, valuable suggestions, encouragement, and constant supervision which greatly helped me in completing this project successfully.

I am extremely grateful to **Softionik Solution (OPC) Private Limited**, Mangaluru for providing me the opportunity to work on this project and gain valuable industry exposure.

I would like to extend my sincere thanks to **Mr. Sudheendra**, Project Manager, for his valuable guidance, technical insights, and continuous support throughout the development of this project.

Finally, I extend my deepest gratitude to all the faculty members, friends, and well-wishers who contributed directly or indirectly to the successful completion of this project.

---

# ABSTRACT

The increasing number of lost items on college campuses, including identification cards, mobile phones, books, and personal belongings, creates significant inconvenience for students and administrative staff. Traditional lost-and-found systems rely on physical notice boards or manual registers maintained by security offices, which are inefficient, time-consuming, and lack proper verification mechanisms. These limitations result in delayed item recovery, potential misappropriation, and difficulty in connecting finders with rightful owners.

This project presents **Findr: A Mobile-Based Lost and Found Management System with OTP-Based Verification**, designed to digitize the complete campus lost-and-found workflow. The system enables users to post found (or lost) items with photographs, categorized descriptions, and precise location tagging using **Google Maps**. A key innovation is the **secure handover workflow** enforced through backend logic, where a claim approval triggers a server-side OTP generation and a guided physical identity verification checklist at the time of handover. To strengthen privacy, the application uses **Google ML Kit OCR** to detect sensitive text on item images (such as ID numbers) and prompts for blurring before uploading.

The solution is implemented using **Flutter (Dart)** for cross-platform development and **Firebase** services for authentication, real-time data storage (Cloud Firestore), media storage (Firebase Storage), push notifications (FCM), and server-side enforcement (Cloud Functions). A real-time in-app chat module allows owners and finders to coordinate without exchanging personal contact details. As of **PPE-II**, the project is in an advanced stage with the core functional modules implemented and integrated, representing approximately **90% completion**, with remaining work focused on final optimizations, polishing, and final evaluation readiness.

---

# LIST OF FIGURES

Figure No. | Title
---|---
Fig. 1.1 | High-level system architecture of Findr
Fig. 3.1 | Item posting workflow (image → OCR → blur → upload)
Fig. 3.2 | Claim → approval → OTP → guided handover workflow
Fig. 3.3 | Chat module (real-time messaging + deletion modes)

---

# LIST OF TABLES

Table No. | Title
---|---
Table 1 | Technology Stack
Table 2 | Major Modules and Completion Status (PPE-II)
Table 3 | Core Firestore Collections
Table 4 | Comparison of Existing System vs Proposed System

---

# NOMENCLATURE

Term / Abbreviation | Description
---|---
API | Application Programming Interface
UI | User Interface
GPS | Global Positioning System
OTP | One-Time Password
Firebase | Backend-as-a-Service platform (Auth, DB, Storage)
Cloud Firestore | Real-time NoSQL database used for storing items, claims, chats
Flutter | Cross-platform mobile framework
Dart | Programming language used with Flutter
SDK | Software Development Kit
FCM | Firebase Cloud Messaging used for push notifications
CRUD | Create, Read, Update, Delete
2FA | Two-Factor Authentication
NoSQL | Non-relational database model

---

# TABLE OF CONTENTS

- CHAPTER 1: INTRODUCTION
  - 1.1 Background
  - 1.2 Problem Statement
  - 1.3 Objectives of the Project
  - 1.4 Proposed Solution
  - 1.5 Scope of the Project
- CHAPTER 2: LITERATURE REVIEW
  - 2.1 Introduction
  - 2.2 Traditional Campus Lost-and-Found Systems
  - 2.3 Existing Digital Lost-and-Found Applications
  - 2.4 Mobile Application Frameworks for Item Management
  - 2.5 Identity Verification in Mobile Systems
  - 2.6 Image-Based Item Reporting and Sensitive Data Protection
  - 2.7 Research Gap
  - 2.8 Motivation for Proposed System
- CHAPTER 3: WORK DONE (PPE-II)
  - 3.1 Development Environment Setup
  - 3.2 UI Design and Theme Configuration
  - 3.3 Authentication, Guest Mode, and Profile
  - 3.4 Item Posting, Categories, Search, and Maps
  - 3.5 Sensitive Data Protection (OCR + Blur)
  - 3.6 Claims, Approval, and OTP-Based Handover
  - 3.7 Real-Time Chat and Message Deletion
  - 3.8 Push Notifications (FCM)
  - 3.9 Cloud Functions and Server-Side Enforcement
  - 3.10 Security Rules and Data Integrity
  - 3.11 Testing and Observations
  - 3.12 Technology Stack and Data Model
  - 3.13 Major Modules and Completion Status (PPE-II)
  - 3.14 Remaining Work Plan (Timeline)
- CHAPTER 4: CONCLUSION
- CHAPTER 5: REFERENCE / BIBLIOGRAPHY

---

# CHAPTER 1

## INTRODUCTION

### 1.1 Background

In the modern campus ecosystem, students and faculty members routinely lose personal belongings such as identity cards, mobile devices, keys, stationery, and other valuables within institutional premises. While smartphone usage continues to grow, campus lost-and-found processes still rely heavily on informal and manual methods such as notice boards, security office registers, and messaging groups. Such methods lack searchability, verification, and accountability, resulting in delays and disputes.

### 1.2 Problem Statement

Existing campus lost-and-found mechanisms are unstructured and do not provide a centralized searchable database, verified handover workflows, or a trustworthy audit trail. The absence of systematic verification during item handover can lead to fraudulent claims or misappropriation. There is a need for a campus-focused, secure, mobile-first platform that can support item reporting, discovery, verified claiming, and transparent tracking.

### 1.3 Objectives of the Project

The main objective of this project is to design and develop a mobile application that digitizes and streamlines the process of reporting, searching, and recovering lost items on a college campus with secure verification and transparent tracking. The specific objectives include:

- To provide a centralized mobile platform for students to report and search for lost and found items on campus.
- To implement a dual-verification handover system combining OTP authentication and physical Student ID card verification.
- To enable image-based item reporting with automatic sensitive information blurring using ML Kit.
- To facilitate real-time in-app chat between the finder and the owner for coordinating item recovery.
- To deliver notifications for key events (claims, chat messages, status changes) using FCM.

### 1.4 Proposed Solution

Findr is implemented as a Flutter-based campus lost-and-found application backed by Firebase. Users can post items with images, categories, and map-based location tagging. Claims follow a structured flow with server-side OTP generation and a guided handover checklist. Sensitive information is protected through on-device OCR detection and blurring prompts before uploading.

Figure 1.1: High-level system architecture of Findr (Insert architecture diagram here)

### 1.5 Scope of the Project

The system focuses on campus use cases where users are students/faculty members. It supports item posting, discovery, claiming, messaging, notifications, and verified handover completion tracking. It is designed to be secure and privacy-aware while remaining simple enough for daily student use.

---

# CHAPTER 2

## LITERATURE REVIEW

### 2.1 Introduction

Lost-and-found management has been explored through both institutional processes and digital applications. Existing solutions often focus on public-scale organizations (airports, transit, hotels) and may not fit campus requirements such as student identity verification and peer-to-peer coordination. This chapter summarizes the key areas relevant to Findr.

### 2.2 Traditional Campus Lost-and-Found Systems

Traditional approaches rely on registers and notice boards, offering limited discoverability, no real-time updates, and weak verification.

### 2.3 Existing Digital Lost-and-Found Applications

Digital solutions provide searchable listings and photo-based reporting but commonly lack strong campus identity verification, in-app communication, and privacy controls for sensitive documents.

### 2.4 Mobile Application Frameworks for Item Management

Flutter enables cross-platform development with consistent UI. Firebase provides scalable backend services suitable for real-time feeds and messaging.

### 2.5 Identity Verification in Mobile Systems

OTP-based verification is widely adopted for confirming identity. Physical ID verification is commonly used in institutional handovers; integrating it as an in-app checklist improves accountability.

### 2.6 Image-Based Item Reporting and Sensitive Data Protection

Images can expose ID numbers and personal details. On-device OCR (e.g., ML Kit) can detect sensitive text and enable privacy protection before upload.

### 2.7 Research Gap

- Most platforms are not campus-tailored.
- Many lack an integrated dual-verification handover model.
- Real-time in-app chat and event notifications are often missing.
- Sensitive data exposure in item images is not adequately addressed.

### 2.8 Motivation for Proposed System

Findr addresses these limitations by combining campus-first UX, verified claiming and handover, privacy controls, real-time chat, and notifications into a single mobile platform.

---

# CHAPTER 3

## WORK DONE (PPE-II)

This chapter documents the work completed up to PPE-II, showing that the majority of core modules are implemented, integrated, and tested.

### 3.1 Development Environment Setup

The Flutter project was structured using feature-based folders to keep UI, models, and services modular. Firebase services were configured for Authentication, Firestore, Storage, Cloud Functions, and FCM.

Table 1 summarizes the technical stack used.

Table 1: Technology Stack

Layer | Technology | Purpose
---|---|---
Frontend | Flutter (Dart) | Cross-platform app development
Backend (Auth) | Firebase Authentication | User login and identity management
Backend (DB) | Cloud Firestore | Real-time NoSQL database for items, claims, chat
Backend (Storage) | Firebase Storage | Image and media storage
Backend (Logic) | Cloud Functions (Node.js) | Secure server-side OTP and workflow enforcement
Notifications | Firebase Cloud Messaging (FCM) | Push notifications for events
Maps | Google Maps API | Location tagging and map visualization
AI/ML | Google ML Kit (Text Recognition) | OCR for sensitive data detection
State Management | Provider | Reactive UI state updates

### 3.2 UI Design and Theme Configuration

A consistent Material-based UI was implemented across authentication, home feed, item detail, item posting, profile, and chat screens. Reusable widgets were created for item cards and common UI elements.

### 3.3 Authentication, Guest Mode, and Profile

- Email/password authentication implemented using Firebase Authentication.
- Guest mode implemented for low-friction browsing.
- Profile module supports displaying and updating basic user details and activity.

### 3.4 Item Posting, Categories, Search, and Maps

- Found-item posting flow supports images, categories, descriptions, and timestamps.
- Google Maps integration supports location selection (pin drop) and display.
- Basic browsing and discovery flows are implemented for quick item search.

Figure 3.1: Item posting workflow (Insert diagram/screenshot here)

Figure 3.2: Claim → approval → OTP → guided handover workflow (Insert diagram here)

### 3.5 Sensitive Data Protection (OCR + Blur)

- On-device text recognition is used to detect sensitive text in images.
- Users are prompted to blur/redact sensitive regions before upload.
- This reduces the risk of exposing ID numbers or personal details in public item listings.

### 3.6 Claims, Approval, and OTP-Based Handover

- Claim creation and approval flows are implemented.
- OTP generation is enforced through backend logic.
- Lockout policy for incorrect OTP attempts is implemented to prevent brute-force attempts.
- Guided physical verification checklist (OTP correctness + ID/name/face checks) is included to strengthen handover security.

### 3.7 Real-Time Chat and Message Deletion

- Real-time chat between finder and claimant is implemented using Firestore listeners.
- Message deletion options are supported (delete for me / delete for everyone) using backend-safe update patterns.
- Unread indicators/badges are implemented to improve responsiveness.

Figure 3.3: Chat module (Insert screenshot here)

### 3.8 Push Notifications (FCM)

Push notifications are implemented to inform users about:

- New claims and claim status changes.
- New chat messages.
- Handover workflow events.

### 3.9 Cloud Functions and Server-Side Enforcement

Cloud Functions are used to protect critical operations such as OTP generation and handover confirmation, ensuring integrity and preventing client-side tampering.

### 3.10 Security Rules and Data Integrity

Firestore and Storage security rules are configured to restrict access based on authentication state and ownership, supporting privacy and data integrity.

Table 3 summarizes the primary Firestore collections used.

Table 3: Core Firestore Collections

Collection | Purpose (high level)
---|---
users | User profiles, reputation metrics, tokens (as applicable)
items | Lost/found item posts, metadata, status
claims | Claim requests, approval/rejection state, handover state
chats / conversations | Chat metadata and participants
messages | Chat messages linked to conversations/items
notifications (optional) | Tracking notification state (if stored)

### 3.11 Testing and Observations

Functional testing confirms:

- Authentication flows work reliably.
- Item posting persists data in Firestore and media in Storage.
- Maps, chat, and notification flows function as expected.
- OTP/handover workflows complete with server-side enforcement.

### 3.12 Technology Stack and Data Model

In addition to the stack summarized in Table 1, the data model is organized to support traceability across the entire workflow (post → claim → chat → handover). This structure ensures that security-sensitive transitions (such as OTP generation and handover completion) can be enforced with server-side logic and auditable state changes.

Table 4 highlights improvements of the proposed system compared to traditional approaches.

Table 4: Comparison of Existing System vs Proposed System

Feature | Existing System | Proposed System (Findr)
---|---|---
Item Reporting | Physical notice boards / manual registers | Mobile app with photo upload and location tagging
Verification | Trust-based / verbal checks | Multi-layer verification: OTP + guided physical ID verification
Accessibility | Office hours only | 24/7 access
Communication | Sharing phone numbers / intermediaries | In-app messaging without sharing personal contact info
Location Information | Generic descriptions | Map-based location selection and visualization
Privacy Protection | Sensitive ID details visible publicly | OCR-assisted sensitive data detection and blurring prompt
Search & Filter | Manual scanning | Digital browsing and keyword/category search
Notifications | None | Push notifications for claims, chats, and workflow updates
Record Keeping | Paper registers | Cloud-based storage with audit-friendly state

### 3.13 Major Modules and Completion Status (PPE-II)

Table 2 summarizes completion status:

Module | Status
---|---
Authentication + Guest Mode | Completed
Profile Management | Completed
Item Posting + Categories | Completed
Location Tagging (Maps) | Completed
Sensitive Data OCR + Blur | Completed
Claim Workflow | Completed
OTP + Guided Handover | Completed
Real-time Chat | Completed
Message Deletion (Me/Everyone) | Completed
Unread Badges | Completed
Push Notifications (FCM) | Completed
Cloud Functions enforcement | Completed
Security Rules | Completed
Performance Optimization | In Progress
Post-handover Rating/Feedback polish | In Progress

Overall completion (approx.) | **90%**

### 3.14 Remaining Work Plan (Timeline)

The following plan covers the remaining 10% work to reach final-evaluation readiness:

Week / Dates | Planned work
---|---
Week 1 | Performance optimization (list rendering, image loading, Firestore query tuning), fix high-priority bugs
Week 2 | Post-handover feedback/rating workflow refinement and UI polish; edge-case handling (network failures, retries)
Week 3 | Final regression testing (multi-device), documentation finalization, and demo rehearsal for evaluation

---

# CHAPTER 4

## CONCLUSION

By PPE-II, Findr has progressed from a functional prototype to an advanced, integrated campus-ready application. The system now supports secure authentication (including guest browsing), end-to-end item posting with privacy protection, map-based location tagging, structured claim handling, OTP-based verified handover, real-time chat, and push notifications.

The remaining work is primarily focused on the final 10%: performance optimizations for low-end devices, additional UI/UX polishing, and refining the post-handover feedback/rating workflow. With these final tasks completed, the project will be ready for final evaluation and deployment-oriented demonstrations.

---

# CHAPTER 5

## REFERENCE / BIBLIOGRAPHY

### Text Books
1. Marco L. Nappi and Daniel G. Waddington, *Mobile Application Development with Flutter*, Springer, 2021.
2. Frank Zammetti, *Practical Flutter: Improve your Mobile Development with Google's Latest Open-Source SDK*, Apress, 2019.
3. Laurence Moroney, *The Definitive Guide to Firebase: Build Android Apps on Google's Mobile Platform*, Apress, 2017.

### Research / Articles
4. Bidoki, N. H., and Moradi, M., “A Mobile-Based Lost and Found System Using QR Codes and Cloud Storage,” *International Journal of Computer Applications*, Vol. 182, No. 15, 2018, pp. 12–17.

### Technical Documentation
5. Flutter Documentation, Google LLC, https://docs.flutter.dev
6. Firebase Documentation, Google LLC, https://firebase.google.com/docs
7. Cloud Firestore Documentation, Google LLC, https://firebase.google.com/docs/firestore
8. Firebase Cloud Functions Documentation, Google LLC, https://firebase.google.com/docs/functions
9. Firebase Cloud Messaging Documentation, Google LLC, https://firebase.google.com/docs/cloud-messaging
10. Firebase Storage Documentation, Google LLC, https://firebase.google.com/docs/storage
11. Google ML Kit Documentation, Google LLC, https://developers.google.com/ml-kit
12. Google Maps Platform Documentation, Google LLC, https://developers.google.com/maps
13. Material Design Guidelines, Google LLC, https://m3.material.io
