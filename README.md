# SwiftDrop — Real-Time Last-Mile Delivery Platform

A full-stack delivery application with Flutter (Android), Node.js backend, and MongoDB.

```
swiftdrop/
├── backend/                  Node.js REST API
│   ├── config/database.js    MongoDB connection
│   ├── src/
│   │   ├── server.js         Entry point (Express)
│   │   ├── models/           Mongoose schemas
│   │   │   ├── User.js
│   │   │   ├── Order.js      Status machine logic
│   │   │   ├── Driver.js
│   │   │   ├── Location.js   TTL-indexed real-time log
│   │   │   └── OrderHistory.js
│   │   ├── controllers/
│   │   │   ├── authController.js
│   │   │   ├── ordersController.js
│   │   │   └── driverController.js
│   │   ├── middleware/
│   │   │   ├── auth.js       JWT protect + restrictTo
│   │   │   └── errorHandler.js
│   │   ├── routes/
│   │   │   ├── auth.js
│   │   │   ├── orders.js
│   │   │   └── drivers.js
│   │   └── services/
│   │       └── mapsService.js  Google Maps Distance Matrix + geocoding
└── flutter_app/              Android-first Flutter app
    └── lib/
        ├── main.dart
        ├── models/models.dart
        ├── services/
        │   ├── api_service.dart      All API calls
        │   ├── auth_provider.dart    State management
        │   └── location_service.dart GPS + 5s broadcast
        ├── screens/
        │   ├── auth/                 Splash, Login, Register
        │   ├── customer/             Home, Track, Place Order, History, Profile
        │   └── driver/               Home (missions), History, Profile
        ├── widgets/
        │   ├── order_card.dart
        │   └── status_badge.dart
        └── utils/constants.dart      Theme, colors, config
```

---

## Prerequisites

- Node.js ≥ 18
- MongoDB ≥ 6 (local or Atlas)
- Flutter ≥ 3.13 with Android SDK
- Google Maps API key (with Maps SDK for Android + Distance Matrix API + Geocoding API enabled)

---

## Backend Setup

```bash
cd backend
npm install

# Copy and fill in your values
cp .env.example .env

# Required .env values:
# MONGODB_URI=mongodb://localhost:27017/swiftdrop
# JWT_SECRET=<strong-random-string>
# GOOGLE_MAPS_API_KEY=<your-key>

npm run dev      # development with nodemon
npm start        # production
```

### API Endpoints

| Method | Route | Auth | Role | Description |
|--------|-------|------|------|-------------|
| POST | /api/auth/register | - | - | Register customer or driver |
| POST | /api/auth/login | - | - | Login, returns JWT |
| GET | /api/auth/me | ✓ | any | Get current user |
| GET | /api/orders | ✓ | any | List orders (role-filtered) |
| POST | /api/orders | ✓ | customer | Create new order |
| GET | /api/orders/history | ✓ | any | Order history |
| GET | /api/orders/:id | ✓ | owner/driver | Order details |
| GET | /api/orders/:id/location | ✓ | owner | Latest driver location |
| PATCH | /api/orders/:id/status | ✓ | driver | Advance order status |
| GET | /api/drivers/profile | ✓ | driver | Driver's own profile |
| GET | /api/drivers/active-order | ✓ | driver | Current active order |
| PATCH | /api/drivers/location | ✓ | driver | Update GPS location |
| PATCH | /api/drivers/availability | ✓ | driver | Toggle online/offline |

---

## Flutter Setup

```bash
cd flutter_app

# 1. Add your Google Maps API key in:
#    android/app/src/main/AndroidManifest.xml  (meta-data value)
#    lib/utils/constants.dart                  (googleMapsApiKey)

# 2. Set your backend URL in:
#    lib/utils/constants.dart → AppConstants.baseUrl

# 3. Install dependencies
flutter pub get

# 4. Run on Android
flutter run
```

---

## Delivery Status Machine

```
pending ──► assigned ──► pickedUp ──► inTransit ──► delivered
  │              │            │             │              │
  │         Driver accepts  ETA calc     Calling        History
  │         (isActive &&   triggered    allowed         created
  │         isAvailable)   (Maps API)
  │
  └── Visible to all active, verified drivers
```

**Rules:**
- Status can only move **forward**, never backward
- Driver must have `isActive: true` and `isAvailable: true` to accept orders
- ETA is calculated via Google Maps Distance Matrix **at the moment of pickedUp**
- In-app calling is enabled **only** during `pickedUp` and `inTransit` states
- Location data is accessible **only** to the order's customer and assigned driver
- Driver location is pushed to MongoDB every **5 seconds** while an order is active

---

## MongoDB Collections

### USERS
```json
{ "_id", "name", "phone", "passwordHash", "role", "createdAt", "isActive" }
```

### ORDERS
```json
{
  "_id", "customerId", "driverId",
  "status": "pending|assigned|pickedUp|inTransit|delivered",
  "pickupAddress": { "street", "city", "state", "postalCode", "lat", "lng" },
  "dropoffAddress": { ... },
  "itemDescription", "receiverName", "receiverContact",
  "etaMinutes", "etaCalculatedAt", "deliveredAt",
  "statusHistory": [{ "status", "timestamp", "note" }],
  "createdAt", "updatedAt"
}
```

### DRIVERS
```json
{ "_id", "userId", "isActive", "isAvailable", "currentLocation": { "lat", "lng" }, "lastUpdatedAt", "completedMissions" }
```

### LOCATIONS (auto-deleted after 7 days via TTL index)
```json
{ "_id", "orderId", "driverId", "coordinates": { "lat", "lng" }, "recordedAt" }
```

### ORDER_HISTORY
```json
{ "_id", "orderId", "customerId", "driverId", "statusAtClose", "etaGiven", "actualDeliveryTime", "receiverName", "completedAt" }
```

---

## Security

- All endpoints protected by JWT middleware
- Passwords hashed with bcrypt (12 salt rounds)
- Location data: only order owner + assigned driver can access
- Drivers verified via `isActive` flag before order assignment
- Rate limiting: 100 req/15min per IP
- CORS and Helmet headers enabled

---

## Production Checklist

- [ ] Set strong `JWT_SECRET` (32+ random chars)
- [ ] Enable MongoDB authentication
- [ ] Replace Google Maps API key and restrict to your package name
- [ ] Set `NODE_ENV=production`
- [ ] Configure HTTPS (SSL cert)
- [ ] Set `ALLOWED_ORIGINS` to your domain
- [ ] Set up PM2 or Docker for process management
- [ ] Configure MongoDB Atlas or replica set for production DB
- [ ] Add push notifications for status changes (FCM)
- [ ] Integrate Google Places Autocomplete for address input
