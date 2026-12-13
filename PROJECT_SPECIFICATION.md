# Eatsquad — Food Ordering & Restaurant Management Platform

> **Document Type:** Software Development Proposal & Project Specification  
> **Prepared By:** Strategy360 – Digital Marketing Agency  
> **Date:** December 2026 (Confidential Business Proposal)  
> **Source Document:** `Strategy360_Eatsquad_30000_Final_Proposal.pdf` (13 Pages)  
> **Platform Scope:** Customer Android App · Main Admin Web Portal · Branch Admin Web Portal · Centralized Backend & Database

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Platform Ecosystem & Architecture](#2-platform-ecosystem--architecture)
3. [Customer Android Application — Features & Flows](#3-customer-android-application--features--flows)
4. [Main Admin Web Portal — Features & Controls](#4-main-admin-web-portal--features--controls)
5. [Restaurant Branch Web Portal — Features & Controls](#5-restaurant-branch-web-portal--features--controls)
6. [End-to-End Order Workflow & Status Lifecycle](#6-end-to-end-order-workflow--status-lifecycle)
7. [UI Concepts & Screen Breakdown (From Proposal Mockups)](#7-ui-concepts--screen-breakdown-from-proposal-mockups)
8. [Technology Stack & Security Architecture](#8-technology-stack--security-architecture)
9. [Development Roadmap & Deliverables](#9-development-roadmap--deliverables)
10. [Scope Boundaries & Operational Constraints](#10-scope-boundaries--operational-constraints)
11. [Commercial Proposal & Terms](#11-commercial-proposal--terms)
12. [Pre-Development Engineering Summary (Derived Reference)](#12-pre-development-engineering-summary-derived-reference)

---

## 1. Project Overview

**Tagline:** *Building Eatsquad's digital ordering ecosystem — A focused starter solution for local food ordering and restaurant branch operations.*

Eatsquad connects customers with local restaurants through a convenient Android ordering experience. A centralized administration portal oversees all branches, while individual branch logins let restaurant teams manage their own orders, menus, and daily operations.

### Core Pillars

| # | Pillar | Description |
| :- | :--- | :--- |
| **01** | **Simplified ordering** | Discover restaurants, explore menus, and place cash-on-delivery orders. |
| **02** | **Centralized oversight** | Manage branches, menus, customers, and orders from one main admin portal. |
| **03** | **Branch-level control** | Each restaurant branch manages its own catalog, orders, and cash records. |
| **04** | **Growth-ready foundation** | A shared backend supports future feature additions as the business grows. |

> [!IMPORTANT]
> **Initial Launch Focus:**
> - **Tiruppur-first configuration** with basic city management.
> - **One restaurant branch per order** (cart/order items belong to a single branch).
> - **Manual delivery coordination:** Branch staff coordinate deliveries manually outside the app.
> - **Cash on Delivery (COD) only:** Customers pay cash upon delivery.

---

## 2. Platform Ecosystem & Architecture

**One platform. Three connected experiences.**  
The solution consists of **one Android application** (Customer) and **one shared web application** serving **two role-based administrative interfaces** (Main Admin and Branch Admin), backed by centralized APIs and a serverless PostgreSQL database.

```mermaid
flowchart TD
    subgraph Clients["Client Applications (Three User Roles)"]
        Customer["Customer (Android App): Browse and place orders"]
        MainAdmin["Main Admin (Web Portal): Manage all branches"]
        BranchAdmin["Branch Admin (Web Portal): Manage own branch"]
    end

    Backend["Centralized Backend & Secure APIs (Auth / Orders / Branch Permissions)"]
    Storage["Neon PostgreSQL + Image Storage (Shared data with controlled access)"]

    Customer --> Backend
    MainAdmin --> Backend
    BranchAdmin --> Backend
    Backend --> Storage
```

### Role Responsibilities & Access Control

| Role | Interface | Access & Responsibility |
| :--- | :--- | :--- |
| **Customer** | Android Application | Discover food, browse branch menus, place COD orders, and view order status. |
| **Main Admin** | Shared Web Portal | Control platform-wide business data, cities, branches, menus, customers, settings, and operations across all branches. |
| **Branch Admin** | Shared Web Portal | Access **only** the assigned restaurant branch, its menu catalog, incoming orders, cash collection records, and branch reports. |

> [!NOTE]
> **Role-Based Access & Isolation:** Main and branch administrators share a single web application. The backend strictly enforces role permissions and branch-level data isolation so a Branch Admin can never read or mutate another branch's records.

---

## 3. Customer Android Application — Features & Flows

*A branded Android application delivering account access, restaurant discovery, food browsing, transparent pricing, and basic order-status updates.*

### 3.1 Account & Authentication
- [ ] **Splash screen & onboarding** experience
- [ ] **Email signup & verification** (email verification flow for new accounts)
- [ ] **Email & password login**
- [ ] **Continue with Google** (Google Sign-In for customers)
- [ ] **Forgot & reset password** recovery workflow
- [ ] **Persistent login session** across app restarts
- [ ] **Edit profile & logout**
- [ ] **Account deletion** capability (required for user control & Google Play compliance)

### 3.2 Home & Food Discovery
- [ ] **City selection** (Tiruppur-first launch with multi-city data model support)
- [ ] **Homepage promotional banners** (managed dynamically from Main Admin settings)
- [ ] **Restaurant branch listings & details** (filtered by selected city and branch service/open availability)
- [ ] **Food categories & search** (search across restaurants or food items; filter by category)
- [ ] **Veg and non-veg filters** (dietary classification filtering)
- [ ] **Food images & descriptions**
- [ ] **Food pricing** (standard menu pricing in INR `₹`)
- [ ] **Food availability status** (prevent ordering out-of-stock / unavailable items)

### 3.3 Cart & Checkout
- [ ] **Add / remove food items** (enforcing single restaurant branch per cart/order)
- [ ] **Increase or decrease item quantities**
- [ ] **Cart subtotal & total bill summary** (transparent breakdown of item subtotal + delivery fee = total)
- [ ] **City-based delivery charge calculation** (configured by Main Admin; minimum order amount validation)
- [ ] **Add and manage delivery addresses** (saved customer addresses)
- [ ] **Customer contact & delivery instructions** at checkout
- [ ] **Cash-on-delivery (COD) checkout**
- [ ] **Order placement & confirmation** screen

### 3.4 Order Management
- [ ] **Current order details & status updates** (in-app lifecycle progress view)
- [ ] **Order history & past order details**
- [ ] **Order cancellation before confirmation** (customers can cancel while the order is still in `Placed` state prior to branch confirmation)

### 3.5 Support & Information
- [ ] **Customer support contact & WhatsApp link** (direct tap-to-contact / WhatsApp redirect)
- [ ] **About Eatsquad** information page
- [ ] **Privacy policy & terms** view (content configurable from Main Admin)

---

## 4. Main Admin Web Portal — Features & Controls

*Centralized business control over cities, restaurant branches, food catalogs, customer accounts, orders, cash records, and global platform settings.*

### 4.1 Authentication & Business Dashboard
- [ ] **Secure login, password recovery, and reset**
- [ ] **Profile management and logout**
- [ ] **Protected dashboard** (authenticated `MAIN_ADMIN` role guard)
- [ ] **Customer, branch, and order statistics** (KPI summary cards + recent orders list)
- [ ] **Overall and branch-wise sales overview**

### 4.2 City & Branch Management
- [ ] **Add, edit, and deactivate cities**
- [ ] **Add, edit, and deactivate restaurant branches** (assigned to cities)
- [ ] **Branch profiles, images, addresses, and contacts**
- [ ] **Create individual branch login accounts** (Main-admin-provisioned/approved credentials for Branch Admins)
- [ ] **Activate / deactivate branch accounts**
- [ ] **Branch service availability** control

### 4.3 Food & Menu Management
- [ ] **Food category management** (add, edit, organize categories)
- [ ] **Add, edit, and remove food items**
- [ ] **Food images and descriptions**
- [ ] **Branch-wise menu management** (manage catalog items per branch)
- [ ] **Food pricing and availability** toggles
- [ ] **Veg / non-veg classification**

### 4.4 Customer Management
- [ ] **Registered customer listing**
- [ ] **Customer profiles and order history** inspection
- [ ] **Customer account activation and deactivation**

### 4.5 Platform-Wide Order Management
- [ ] **Incoming order alerts within the portal** (in-portal notification/alert on new orders)
- [ ] **View all branch orders and customer details**
- [ ] **Filter orders by branch, date, and status**
- [ ] **Accept, reject, or cancel orders**
- [ ] **Update order status** across the lifecycle
- [ ] **View complete order history**
- [ ] **One-click WhatsApp order sharing** (generate pre-formatted order summary deep link for manual delivery coordination via WhatsApp)

### 4.6 Payment & Reporting
- [ ] **Cash-on-delivery (COD) records** across branches
- [ ] **Payment collection status** tracking (pending vs. collected)
- [ ] **Daily and monthly sales reports**
- [ ] **Branch-wise sales overview**

### 4.7 Application Settings
- [ ] **Homepage banner management** (upload/manage promotional banners shown in the customer app)
- [ ] **Delivery charge configuration** (city-based delivery fee rules)
- [ ] **Minimum order amount** configuration
- [ ] **Customer support information** (phone, WhatsApp contact, support details)
- [ ] **Privacy policy and terms** content management

---

## 5. Restaurant Branch Web Portal — Features & Controls

*Dedicated branch-level portal enabling each restaurant team to manage its own daily operations, catalog, incoming orders, and COD collections in strict isolation.*

### 5.1 Account & Branch Dashboard
- [ ] **Individual branch login** (credentials created/approved by Main Admin)
- [ ] **Forgot and reset password**
- [ ] **Main-admin-approved account enforcement** (deactivated accounts cannot access the portal)
- [ ] **Profile management and logout**
- [ ] **Branch order metrics:** Today's, new, pending, and completed orders
- [ ] **Sales & cancellation metrics:** Cancelled orders and daily/monthly branch sales
- [ ] **Branch opening and closing status** toggle (live open/closed availability for customers)

### 5.2 Branch Menu Management
- [ ] **Manage own food items and categories**
- [ ] **Manage food prices, images, and descriptions**
- [ ] **Update food availability** (instant stock/availability toggle for items)

### 5.3 Branch Order Management
- [ ] **Incoming order alerts within the portal**
- [ ] **View own branch orders and customer details** (delivery address, contact, instructions, items)
- [ ] **Accept or reject incoming orders**
- [ ] **Update food preparation status** (`Preparing`, `Ready for delivery`)
- [ ] **Update out-for-delivery and delivered status** (`Out for delivery`, `Delivered`)
- [ ] **Record cancelled orders**
- [ ] **One-click WhatsApp order sharing** (share order/address details with delivery staff via WhatsApp)

### 5.4 Payments & Branch Reports
- [ ] **Cash-on-delivery amount** display per order
- [ ] **Cash collection confirmation** (mark COD cash collected upon delivery completion)
- [ ] **Branch order history and sales reports** (daily/monthly summaries scoped to the branch)

---

## 6. End-to-End Order Workflow & Status Lifecycle

### 6.1 Operational Seven-Step Order Flow

| Step | Stage | Action & System Behavior |
| :- | :--- | :--- |
| **01** | **Customer places an order** | Customer selects a city, restaurant branch, food items, and delivery address, and chooses Cash on Delivery. |
| **02** | **Order is recorded** | Server validates pricing/minimum order and saves the order; it immediately appears in the respective **Branch Portal** and **Main Admin Portal** (with incoming portal alert). |
| **03** | **Branch confirms the order** | Branch administrator reviews and **accepts** (`Confirmed`) or **rejects** (`Rejected`) the incoming order. *(Customer may cancel only prior to confirmation.)* |
| **04** | **Restaurant prepares food** | Branch staff update food preparation (`Preparing`) and readiness (`Ready for delivery`) status. |
| **05** | **Branch coordinates delivery** | Delivery is arranged **manually outside the application** (assisted by one-click WhatsApp order sharing). |
| **06** | **Food is delivered** | Branch updates order status (`Out for delivery` → `Delivered`); customer sees the status updates inside the Android app. |
| **07** | **Cash collection is recorded** | Branch confirms COD payment collection and order completion. |

### 6.2 Order Status State Machine

```mermaid
stateDiagram-v2
    [*] --> Placed: Customer submits COD order
    Placed --> Cancelled: Customer cancels before confirmation
    Placed --> Rejected: Branch / Main Admin rejects order
    Placed --> Confirmed: Branch / Main Admin accepts order
    Confirmed --> Preparing: Kitchen starts preparation
    Confirmed --> Cancelled: Admin / Branch cancels order
    Preparing --> ReadyForDelivery: Food packed & ready
    ReadyForDelivery --> OutForDelivery: Handed to manual delivery staff
    OutForDelivery --> Delivered: Delivered to customer (+ COD collected)
    Delivered --> [*]
    Rejected --> [*]
    Cancelled --> [*]
```

> [!NOTE]
> **Exact Proposal Lifecycle Definition:**  
> `Placed → Confirmed → Preparing → Ready for delivery → Out for delivery → Delivered`  
> - **Rejected** and **Cancelled** orders are handled as separate terminal states.  
> - *(UI Note: Newly `Placed` orders are badged as `New` in the illustrative admin order tables.)*  
> - **No Live GPS:** Status updates reflect manual stage transitions updated by the branch/admin — they are **not** live GPS tracking or live ETA.

---

## 7. UI Concepts & Screen Breakdown (From Proposal Mockups)

Although marked *Illustrative UI Concepts* in the proposal, the mockups establish clear navigation structures, screen layouts, naming conventions, and brand aesthetics:

### 7.1 Visual & Formatting Conventions Observed
- **Brand Palette:** High-contrast dark charcoal headers/sidebars paired with vibrant amber/yellow primary buttons and active navigation highlights, over clean light-gray/white content cards.
- **Currency:** Indian Rupees (`₹`), integer/standard display (e.g., `₹249`, `₹8,616`).
- **Human-Readable Order ID Format:** `ES-XXXX` (e.g., `ES-1040`, `ES-1041`, `ES-1042`, `ES-1043`).

### 7.2 Customer Android App Screens (Pages 1, 4, 5)

| Screen | Key UI Elements Shown in Concept |
| :--- | :--- |
| **Sign In (`Welcome back`)** | Subtitle *"Sign in to order food"*, `Email address` input, `Password` input, `Forgot password?` link, primary `Sign in` button, `Continue with Google` button, `Create account` link. |
| **Home / Discovery** | Top bar with `EATSQUAD` branding, city header (`Deliver to Tiruppur`), search input (`Search restaurants or food`), promotional banner card (`Local favourites`), and `Explore restaurants` list (e.g., *Spice Kitchen*, *City Cafe*, *South Indian Meals*). |
| **Branch Menu** | Restaurant title (*Spice Kitchen*), category subtitle (`Biryani • Meals • Starters`), item rows showing item title + price (`Chicken Biryani ₹249`, `Veg Meals ₹129`, `Parotta ₹35`), and bottom primary CTA `View cart`. |
| **Cart (`Your cart`)** | Itemized rows with quantity (`Chicken Biryani × 1`, `Parotta × 2`), bill summary (`Subtotal ₹319`, `Delivery ₹40`, `Total ₹359`), and bottom `Checkout` CTA. |
| **Checkout (`Checkout`)** | `Delivery address` selector/input, `Delivery instructions` input, `Payment method` card fixed to `Cash on delivery`, `Total: ₹359` summary, and `Place order` CTA. |
| **Order Status (`Order #ES-1042`)** | Vertical step checklist (`Order confirmed`, `Preparing food`, `Out for delivery`, `Delivered`) with visual progress dots, plus bottom `Contact support` CTA. |

### 7.3 Web Portal Navigation & Dashboards (Pages 1, 6, 7, 8)

| Portal Role | Sidebar Navigation Items | Top Summary Cards Shown | Table Columns Shown |
| :--- | :--- | :--- | :--- |
| **Main Admin** (`EATSQUAD / MAIN ADMIN`) | `Dashboard`, `Orders`, `Branches`, `Menu`, `Customers`, `Reports` *(+ Settings)* | `Orders` (e.g., `124`), `Branches` (e.g., `12`), `Customers` (e.g., `86`) | `Recent orders`: Order ID (`ES-1040`), Status (`New`, `Preparing`, `Delivered`, `Confirmed`), Action (`View`) |
| **Branch Admin** (`EATSQUAD / BRANCH`) | `Dashboard`, `Orders`, `Menu`, `Reports`, `Settings` | `Orders` (e.g., `24`), `Pending` (e.g., `8`), `Sales` (e.g., `₹8,616`) | `Recent orders` (branch-scoped): Order ID, Status, Action (`View`) |

---

## 8. Technology Stack & Security Architecture

### 8.1 Selected & Proposed Stack

| Layer | Technology | Status in Proposal | Role in Platform |
| :--- | :--- | :--- | :--- |
| **Mobile App** | **Flutter** | Selected | Customer Android application |
| **Web & Backend APIs** | **Next.js** | Selected | Shared web portal (Main Admin + Branch Admin) & backend REST/Route Handler APIs |
| **Database** | **Neon** | Selected | Centralized serverless PostgreSQL database |
| **Hosting** | **Vercel** | Selected | Web portal & backend API hosting |
| **Customer OAuth** | **Google** | Selected | Customer Google Sign-In |
| **Web Authentication** | **Auth.js** | Proposed | Web portal session/authentication management |
| **Database ORM** | **Prisma** | Proposed | Type-safe database schema, migrations, and queries |
| **Image Storage** | **Cloudinary** | Proposed | Separate cloud storage for banners, branch photos, and food item images |

> [!NOTE]
> **Implementation Approach:**  
> Neon is the selected database. Authentication, image storage, and secure API access are implemented as modular concerns. Final supporting libraries (marked *Proposed*) may vary during implementation without changing the agreed functionality.

### 8.2 Data, Integration & Security Requirements

- **Data & Integration:**
  - Centralized Neon PostgreSQL database serving all three roles
  - Separate cloud image storage (keeping binary assets out of PostgreSQL)
  - Shared, consistent order data across Customer, Branch Admin, and Main Admin views
  - In-app order status synchronization (customer app reflects portal updates; portals alert on new incoming orders)
  - **Server-side price and order validation** (never trust client-calculated item prices, delivery fees, totals, or branch availability)
- **Access & Security:**
  - Dedicated authentication flows for Customers and Administrators
  - Google Sign-In integration for the Android customer app
  - Secure token-based mobile API authentication for Flutter-to-Next.js API requests
  - Strict **role-based permissions (`MAIN_ADMIN` vs. `BRANCH_ADMIN` vs. `CUSTOMER`)** and **branch data isolation** enforced on every API route/query
  - Input validation and structured error handling across forms and API endpoints

---

## 9. Development Roadmap & Deliverables

**Estimated Development Period:** **30–45 days**, subject to scope approval and timely client feedback.

### 9.1 Phased Schedule

| Phase | Milestone | Allocated Duration |
| :- | :--- | :--- |
| **01** | **Requirement finalization & UI/UX** | 5 days |
| **02** | **Backend & admin development** | 10 days |
| **03** | **Android application development** | 15 days |
| **04** | **Integration & testing** | 10 days |
| **05** | **Deployment & handover** | 5 days |

*(Note: Phases may overlap in execution within the 30–45 day total window; Google Play review time is separate.)*

### 9.2 Project Deliverables

| Category | Included Deliverables |
| :--- | :--- |
| **Software & Infrastructure** | • Customer Android application (Flutter)<br>• Main Admin and Branch Admin web interfaces (Next.js)<br>• Custom Eatsquad UI and branding<br>• Centralized backend APIs and Neon database setup<br>• Complete custom project source code |
| **Launch & Support** | • End-to-end functional testing<br>• Google Play Store submission assistance<br>• Admin portal production deployment<br>• Basic admin training<br>• 30 days of complimentary bug-fix support post-handover |

> [!IMPORTANT]
> **Timeline Conditions:** Work starts after advance payment, requirement approval, and receipt of required client assets (menus, restaurant details, branding, images, legal policies) and third-party account access. Google Play Store review duration is controlled by Google and is separate from the development timeline.

---

## 10. Scope Boundaries & Operational Constraints

### 10.1 Starter Package vs. Future Expansion

| Included in Starter Package (In Scope) | Not Included / Future Expansion (Out of Scope) |
| :--- | :--- |
| Customer **Android** app | iOS app and delivery partner apps |
| Basic manual order status updates | Live GPS tracking / live ETA |
| Manual delivery coordination by branch staff | Automatic delivery partner assignment |
| **Cash on Delivery (COD)** only | Razorpay or other online payment gateways |
| Main Admin + Branch Admin logins | Additional granular/advanced staff permission roles |
| **One-click WhatsApp order sharing** (deep link) | Automated WhatsApp Business API notifications |
| **In-app** order status updates & portal alerts | Background push notifications (FCM) |
| Basic daily & monthly sales reports | Advanced analytics & BI dashboards |
| Contact-based support (phone / WhatsApp link) | In-app real-time live chat |
| Standard menu item pricing | Promo coupons, discounts, ratings, and reviews |

### 10.2 Operational Scope & Client Responsibilities
1. **Geography & Cart Rule:** Tiruppur-first configuration with basic city management; strictly **one restaurant branch per order**.
2. **Delivery Fees & Connectivity:** City-based delivery charges; active internet connectivity required across client apps.
3. **Delivery Execution:** Branch staff arrange deliveries manually outside the platform.
4. **Client-Supplied Content:** Client supplies restaurant details, menus, food/branch images, branding assets, and legal policy text (Privacy Policy, Terms & Conditions, About content).
5. **Third-Party Expenses (Client-Payable):** Domain registration, cloud hosting (Vercel if exceeding free tier), Neon PostgreSQL, image storage (Cloudinary), Google Play Developer registration fee, authentication/transactional email service (for signup verification & password resets), and any other required third-party services are payable directly by the client where applicable.

---

## 11. Commercial Proposal & Terms

### 11.1 Project Investment
- **One-Time Development Fee:** **₹30,000** *(Covers Customer Android App + Main Admin + Branch Admin + Centralized Backend)*
- **Monthly Agency Charges:** **₹0** *(No monthly maintenance or compulsory renewal charges from Strategy360)*

### 11.2 Payment Milestone Schedule

| Milestone | Percentage | Amount (INR) |
| :--- | :-: | --: |
| **Project Confirmation** (Advance) | 50% | ₹15,000 |
| **Development Demonstration** | 30% | ₹9,000 |
| **Final Delivery** | 20% | ₹6,000 |
| **Total Investment** | **100%** | **₹30,000** |

### 11.3 Commercial Terms
- No monthly maintenance or compulsory renewal charges from Strategy360.
- Complete custom project source code handover after full payment, subject to third-party software licenses.
- Maximum **two UI revision rounds**.
- **30 days of complimentary bug-fix support** starting from handover (new features excluded).
- Future enhancements and out-of-scope changes are quoted separately.
- Third-party service expenses and applicable taxes are excluded from the ₹30,000 development fee.
- Google Play Store submission assistance is included; final app approval is subject to Google's review process.

---

## 12. Pre-Development Engineering Summary (Derived Reference)

> [!TIP]
> *This section synthesizes the proposal requirements above into an actionable technical checklist for kicking off Phase 01 & Phase 02.*

### 12.1 Core Domain Entities Implied by Specification
1. **`User` / Auth Accounts:**
   - Roles: `CUSTOMER`, `MAIN_ADMIN`, `BRANCH_ADMIN`
   - Supports email/password (with email verification & password reset tokens), Google OAuth (`CUSTOMER`), `isActive` status (for customer/branch account activation & deactivation), and soft/hard account deletion (`CUSTOMER`).
2. **`City`:**
   - Name (seeded with `Tiruppur`), `deliveryCharge`, `isActive`.
3. **`Branch` (Restaurant Branch):**
   - Belongs to `City`; stores name, description/profile, image URL, address, contact phone/WhatsApp, `isServiceActive` (Main Admin toggle), `isOpen` (Branch Admin live open/closed toggle), linked `BRANCH_ADMIN` account(s).
4. **`Category` & `MenuItem` (Food Catalog):**
   - Branch-scoped (or global categories + branch-scoped items): name, description, image URL, price (`₹`), `isVeg` (`VEG` / `NON_VEG`), `isAvailable`, `isActive`.
5. **`CustomerAddress`:**
   - Belongs to Customer `User`; linked to `City`, full address lines, landmark, contact phone, default flag.
6. **`Order` & `OrderItem`:**
   - Human-readable order code (`ES-1040` sequence), links to `Customer`, `Branch`, `City`, delivery address snapshot, customer phone & delivery instructions.
   - Pricing snapshot: `subtotal`, `deliveryCharge`, `totalAmount`.
   - `status`: `PLACED` | `CONFIRMED` | `PREPARING` | `READY_FOR_DELIVERY` | `OUT_FOR_DELIVERY` | `DELIVERED` | `REJECTED` | `CANCELLED` (plus timestamps/audit trail for status changes and cancellation/rejection reason).
   - COD tracking: `paymentMethod = COD`, `paymentStatus`: `PENDING` | `COLLECTED`, `collectedAt`.
7. **`Banner` & `PlatformSetting`:**
   - Promotional homepage banners (image URL, title/link, sort order, `isActive`).
   - Singleton/key-value settings: `minimumOrderAmount`, default/city delivery charge fallback, support phone, support WhatsApp number, `aboutContent`, `privacyPolicyContent`, `termsContent`.

### 12.2 Critical Backend Business Invariants to Enforce
- **Single-Branch Cart & Order Rule:** Reject any order payload containing `MenuItem` IDs belonging to different branches or a branch outside the selected delivery city.
- **Server-Side Price Calculation:** Re-fetch active `MenuItem` prices and `City` delivery charges from Neon DB at checkout; verify `subtotal >= minimumOrderAmount`, verify branch `isServiceActive && isOpen`, and verify every item `isAvailable`.
- **Cancellation Guard:** Customers can cancel **only** when `order.status === 'PLACED'`. Once `CONFIRMED` (or beyond), only Branch Admin or Main Admin can cancel.
- **Strict Tenant Isolation Middleware:** Every `/api/branch/*` or branch-scoped Server Action/Route Handler must derive `branchId` from the authenticated `BRANCH_ADMIN` session token—never from client-supplied query/body parameters.
- **Incoming Order Alerts & Sync:** Implement lightweight polling or Server-Sent Events (SSE) in the Next.js portal (for incoming order sound/toast alerts) and active order polling/refresh in the Flutter order detail screen.
